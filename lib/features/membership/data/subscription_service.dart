import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/auth/auth_session.dart';
import 'membership_repository.dart';
import 'models/paywall.dart';
import 'purchases_gateway.dart';

bool get _defaultIsIOS => !kIsWeb && Platform.isIOS;
bool get _defaultSupported => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

typedef PurchaseSession = ({String userId, String accessToken});

/// 后端权益发生「无 → 有」变化时递增。订阅页以外的页面（如 Mapa）
/// 只在进入时读一次 `/mapa/overview`，靠这个通知在购买成功后立即刷新，
/// 不必等用户退出 App 重进。
final ValueNotifier<int> membershipRevision = ValueNotifier<int>(0);

/// 每完成一次「未取消」的购买或恢复购买就递增。
///
/// 商店扣款成功后，RevenueCat 侧偶尔晚几秒才把权益标成生效，购买后紧接着的
/// 那次后端同步可能仍判为 Free。订阅页以外的页面（如 Mapa）用它判断
/// 「刚才确实发起过付费」，再决定要不要补核对几次，而不是把「仍锁定」当成
/// 用户没买。
int membershipPurchaseRevision = 0;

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
    PurchaseSession? Function()? sessionProvider,
  }) : config = config ?? AppConfig.current,
       _repositoryOverride = repository,
       gateway = gateway ?? RevenueCatPurchasesGateway(),
       _isIOS = isIOS ?? _defaultIsIOS,
       _supported = supported ?? _defaultSupported,
       _sessionProvider = sessionProvider ?? _currentSession;

  static PurchaseSession? _boundSession;
  static void bindAccount(String userId, String accessToken) {
    _boundSession = (userId: userId, accessToken: accessToken);
  }

  static PurchaseSession? _currentSession() {
    final session = _boundSession;
    return session?.accessToken == AuthSession.instance.accessToken
        ? session
        : null;
  }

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
  static bool _lastKnownPremium = false;
  final PurchaseSession? Function() _sessionProvider;
  Future<void> _operations = Future.value();

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _operations.then((_) => action());
    _operations = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<PurchaseSession?> _prepareCustomer() async {
    await initialize();
    final session = _sessionProvider();
    if (!isAvailable ||
        session == null ||
        session.userId.isEmpty ||
        session.accessToken.isEmpty) {
      return null;
    }
    if (_identifiedUserId != session.userId) {
      _identifiedUserId = null;
      try {
        await gateway.identify(session.userId);
      } catch (_) {
        return null;
      }
      _identifiedUserId = session.userId;
    }
    return _sessionProvider() == session ? session : null;
  }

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
  bool get hasAccount => _sessionProvider() != null;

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
  Future<void> identify(String userId) => _serialize(() async {
    if (_sessionProvider()?.userId != userId.trim()) return;
    if (await _prepareCustomer() != null) await syncBackend();
  });

  Future<void> signOut() => _serialize(() async {
    _identifiedUserId = null;
    _lastKnownPremium = false;
    if (!isAvailable) return;
    try {
      await gateway.reset();
    } catch (_) {
      // Logout must not be blocked by a store SDK failure.
    }
  });

  Future<PaywallData> fetchPaywall() => repository.fetchPaywall();

  Future<Map<String, String>> prices() async {
    await initialize();
    try {
      return await gateway.prices();
    } catch (_) {
      return {};
    }
  }

  /// Null means "backend could not be reached" — callers must NOT treat that
  /// as "not subscribed", otherwise a network blip hides a paid entitlement.
  Future<({bool premium, String? planKey})?> syncBackend({
    String? planKey,
    PurchaseSession? expectedSession,
  }) async {
    final session = expectedSession ?? _sessionProvider();
    if (session == null || _sessionProvider() != session) return null;
    try {
      final result = await repository.syncRevenueCat(
        planKey: planKey,
        expectedAccessToken: session.accessToken,
      );
      if (_sessionProvider() != session) return null;
      if (result.premium != _lastKnownPremium) {
        _lastKnownPremium = result.premium;
        membershipRevision.value++;
      }
      return result;
    } catch (_) {
      return null;
    }
  }

  Future<EntitlementSnapshot> entitlement() => _serialize(() async {
    final session = await _prepareCustomer();
    if (session == null) return const EntitlementSnapshot(active: false);
    try {
      final result = await gateway.entitlement(entitlementId);
      return _sessionProvider() == session
          ? result
          : const EntitlementSnapshot(active: false);
    } catch (_) {
      return const EntitlementSnapshot(active: false);
    }
  });

  Future<PurchaseOutcome> purchase(PaywallPlan plan) {
    final session = _sessionProvider();
    return _serialize(
      () => session != null && _sessionProvider() == session
          ? _purchase(plan)
          : Future.value(const PurchaseOutcome.failed('Account changed.')),
    );
  }

  Future<PurchaseOutcome> _purchase(PaywallPlan plan) async {
    await initialize();
    if (!isAvailable) {
      return const PurchaseOutcome.failed('Purchases are not available.');
    }
    final session = await _prepareCustomer();
    if (session == null) {
      return const PurchaseOutcome.failed('Sign in to subscribe.');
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
    if (_sessionProvider() != session) {
      return const PurchaseOutcome.failed('Account changed.');
    }
    if (outcome.cancelled) return outcome;
    membershipPurchaseRevision++;

    // Always nudge the backend after a charge, even when the SDK reported a
    // failure: StoreKit can succeed while RevenueCat's cache is still stale.
    final backend = await syncBackend(
      planKey: planKey,
      expectedSession: session,
    );
    if (_sessionProvider() != session) {
      return const PurchaseOutcome.failed('Account changed.');
    }
    if (backend?.premium == true && backend?.planKey == planKey) {
      return outcome.success
          ? outcome
          : PurchaseOutcome.success(productId: productId);
    }
    if (outcome.success) return const PurchaseOutcome.pending();
    return outcome;
  }

  Future<PurchaseOutcome> restore() {
    final requestedSession = _sessionProvider();
    return _serialize(() async {
      if (requestedSession == null || _sessionProvider() != requestedSession) {
        return const PurchaseOutcome.failed("Account changed.");
      }
      await initialize();
      if (!isAvailable) {
        return const PurchaseOutcome.failed('Purchases are not available.');
      }
      final session = await _prepareCustomer();
      if (session == null) {
        return const PurchaseOutcome.failed('Sign in to restore.');
      }
      final outcome = await gateway.restore(entitlementId);
      if (_sessionProvider() != session) {
        return const PurchaseOutcome.failed('Account changed.');
      }
      if (!outcome.cancelled) {
        membershipPurchaseRevision++;
        final backend = await syncBackend(expectedSession: session);
        if (_sessionProvider() != session) {
          return const PurchaseOutcome.failed('Account changed.');
        }
        if (backend?.premium == true) {
          return outcome.success ? outcome : const PurchaseOutcome.success();
        }
        if (outcome.success) return const PurchaseOutcome.pending();
      }
      return outcome;
    });
  }
}
