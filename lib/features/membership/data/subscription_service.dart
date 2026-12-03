import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import 'membership_repository.dart';
import 'models/paywall.dart';
import 'purchases_gateway.dart';

bool get _defaultIsIOS => !kIsWeb && Platform.isIOS;
bool get _defaultSupported => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

/// Glue between the backend membership API and the store SDK.
///
/// The backend (`user_subscriptions`) is the authority for entitlements; the
/// store SDK only drives the purchase sheet and its local cache. Every
/// purchase/restore/login nudges `POST /membership/revenuecat/sync` so the
/// backend re-reads the RevenueCat subscriber instead of waiting for a webhook.
class SubscriptionService {
  SubscriptionService({
    AppConfig? config,
    MembershipRepository? repository,
    PurchasesGateway? gateway,
    bool? isIOS,
    bool? supported,
  }) : config = config ?? AppConfig.current,
       _repositoryOverride = repository,
       gateway = gateway ?? RevenueCatPurchasesGateway(),
       _isIOS = isIOS ?? _defaultIsIOS,
       _supported = supported ?? _defaultSupported;

  /// App-wide instance used by bootstrap and the authenticated shell.
  /// Tests should build their own instance with an injected fake gateway.
  static final SubscriptionService instance = SubscriptionService();

  final AppConfig config;
  final PurchasesGateway gateway;
  final bool _isIOS;
  final bool _supported;
  MembershipRepository? _repositoryOverride;
  bool _initialized = false;
  Future<void>? _initializing;
  String? _identifiedUserId;

  MembershipRepository get repository =>
      _repositoryOverride ??= MembershipRuntime.create(config: config);

  String get entitlementId {
    final configured = config.revenueCatEntitlementId.trim();
    return configured.isEmpty ? 'premium' : configured;
  }

  /// iOS public SDK keys start with `appl_`, Android ones with `goog_`.
  /// Returning an empty string for a wrong/missing key keeps purchases
  /// disabled instead of handing a Google key to StoreKit (or vice versa).
  static String apiKeyForPlatform({
    required bool isIOS,
    required AppConfig config,
  }) {
    final key =
        (isIOS ? config.revenueCatAppleApiKey : config.revenueCatGoogleApiKey)
            .trim();
    return key.startsWith(isIOS ? 'appl_' : 'goog_') ? key : '';
  }

  /// Backend plan key derived from the CMS plan. Store products cannot always
  /// tell which marketing tier was bought, so the client declares it on sync.
  static String? normalizedPlanKey({
    required String key,
    required String billingPeriod,
  }) {
    final haystack = '${key.toLowerCase()} ${billingPeriod.toLowerCase()}';
    if (haystack.contains('year') ||
        haystack.contains('annual') ||
        haystack.contains('anual')) {
      return 'premium_yearly';
    }
    if (haystack.contains('six') ||
        haystack.contains('semi') ||
        haystack.contains('semestral') ||
        haystack.contains('6month') ||
        haystack.contains('6 month') ||
        haystack.contains('6-month')) {
      return 'premium_6month';
    }
    if (haystack.contains('month') || haystack.contains('mensal')) {
      return 'premium_monthly';
    }
    return null;
  }

  /// Maps a CMS plan to the store product id. Apple and Play use the same
  /// identifiers (byndhealth_monthly / byndhealth_6month / byndhealth_yearly).
  static String? productIdForPlan({
    required String key,
    required String billingPeriod,
  }) {
    final planKey = normalizedPlanKey(key: key, billingPeriod: billingPeriod);
    return switch (planKey) {
      'premium_yearly' => 'byndhealth_yearly',
      'premium_6month' => 'byndhealth_6month',
      'premium_monthly' => 'byndhealth_monthly',
      _ => null,
    };
  }

  bool get isSupportedPlatform => _supported;
  bool get isAvailable => _initialized;

  Future<void> initialize() => _initializing ??= _initialize().whenComplete(() {
    _initializing = null;
  });

  Future<void> _initialize() async {
    if (_initialized || !_supported) return;
    final key = apiKeyForPlatform(isIOS: _isIOS, config: config);
    if (key.isEmpty) return;
    try {
      await gateway.configure(key, debugLogs: kDebugMode);
      _initialized = true;
    } catch (_) {
      // Missing/invalid store configuration disables purchases, never the app.
    }
  }

  /// Binds the RevenueCat customer to the backend account id. The backend
  /// grants promotional entitlements keyed by this exact id, so an anonymous
  /// RC customer would never see those grants.
  Future<void> identify(String userId) async {
    await initialize();
    final normalized = userId.trim();
    if (!isAvailable || normalized.isEmpty) return;
    if (normalized == _identifiedUserId) return;
    try {
      await gateway.identify(normalized);
      _identifiedUserId = normalized;
    } catch (_) {
      return;
    }
    unawaited(syncBackend());
  }

  Future<void> signOut() async {
    _identifiedUserId = null;
    if (!isAvailable) return;
    try {
      await gateway.reset();
    } catch (_) {
      // Logout must not be blocked by a store SDK failure.
    }
  }

  Future<PaywallData> fetchPaywall() => repository.fetchPaywall();

  /// Null means "backend could not be reached" — callers must NOT treat that
  /// as "not subscribed", otherwise a network blip hides a paid entitlement.
  Future<({bool premium, String? planKey})?> syncBackend({
    String? planKey,
  }) async {
    try {
      return await repository.syncRevenueCat(planKey: planKey);
    } catch (_) {
      return null;
    }
  }

  Future<EntitlementSnapshot> entitlement() async {
    if (!isAvailable) return const EntitlementSnapshot(active: false);
    try {
      return await gateway.entitlement(entitlementId);
    } catch (_) {
      return const EntitlementSnapshot(active: false);
    }
  }

  Future<PurchaseOutcome> purchase(PaywallPlan plan) async {
    if (!isAvailable) {
      return const PurchaseOutcome.failed('Purchases are not available.');
    }
    final productId = productIdForPlan(
      key: plan.key,
      billingPeriod: plan.billingPeriod,
    );
    if (productId == null) {
      return const PurchaseOutcome.failed(
        'Plan is not available in this store.',
      );
    }
    final planKey = normalizedPlanKey(
      key: plan.key,
      billingPeriod: plan.billingPeriod,
    );
    final outcome = await gateway.purchase(productId, entitlementId);
    if (outcome.cancelled) return outcome;

    // Always nudge the backend after a charge, even when the SDK reported a
    // failure: StoreKit can succeed while RevenueCat's cache is still stale.
    final backend = await syncBackend(planKey: planKey);
    if (outcome.success) return outcome;
    if (backend?.premium == true && backend?.planKey == planKey) {
      return PurchaseOutcome.success(productId: productId);
    }
    return outcome;
  }

  Future<PurchaseOutcome> restore() async {
    if (!isAvailable) {
      return const PurchaseOutcome.failed('Purchases are not available.');
    }
    final outcome = await gateway.restore(entitlementId);
    if (!outcome.cancelled) {
      unawaited(syncBackend());
    }
    return outcome;
  }
}
