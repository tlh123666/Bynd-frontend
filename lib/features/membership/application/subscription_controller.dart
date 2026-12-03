import 'package:flutter/foundation.dart';

import '../data/models/paywall.dart';
import '../data/purchases_gateway.dart';
import '../data/subscription_service.dart';

enum SubscriptionViewState { loading, ready, error }

/// View state for the subscription page. The backend is the entitlement
/// authority; the store SDK snapshot is only a fallback when the backend
/// cannot be reached.
class SubscriptionController extends ChangeNotifier {
  SubscriptionController({required this.service});

  final SubscriptionService service;

  SubscriptionViewState state = SubscriptionViewState.loading;
  PaywallData? paywall;
  bool premium = false;
  String? planKey;
  EntitlementSnapshot entitlement = const EntitlementSnapshot(active: false);
  int selectedIndex = 0;
  bool busy = false;
  bool purchasePending = false;
  Map<String, String> storePrices = {};
  String? priceFor(PaywallPlan plan) =>
      storePrices[SubscriptionService.productIdForPlan(
        key: plan.key,
        billingPeriod: plan.billingPeriod,
      )];
  String? errorMessage;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Plans that have a matching store product. A weekly plan from the CMS
  /// would otherwise render a card that can never be purchased.
  List<PaywallPlan> get plans => <PaywallPlan>[
    for (final plan in paywall?.purchasablePlans ?? const <PaywallPlan>[])
      if (SubscriptionService.productIdForPlan(
            key: plan.key,
            billingPeriod: plan.billingPeriod,
          ) !=
          null)
        plan,
  ];

  bool get canPurchase =>
      service.isAvailable &&
      service.hasAccount &&
      !purchasePending &&
      plans.isNotEmpty &&
      selectedIndex >= 0 &&
      selectedIndex < plans.length &&
      priceFor(plans[selectedIndex]) != null;

  Future<void> load() async {
    if (busy || _disposed) return;
    state = SubscriptionViewState.loading;
    errorMessage = null;
    notifyListeners();

    await service.initialize();
    try {
      paywall = await service.fetchPaywall();
    } catch (error) {
      errorMessage = '$error';
      state = SubscriptionViewState.error;
      notifyListeners();
      return;
    }

    final backend = await service.syncBackend();
    storePrices = await service.prices();
    entitlement = await service.entitlement();
    if (backend != null) {
      premium = backend.premium;
      planKey = backend.planKey ?? paywall?.membership.planKey;
    } else {
      // A failed backend call means "unknown", never "not subscribed".
      premium = entitlement.active || (paywall?.membership.isPremium ?? false);
      planKey = paywall?.membership.planKey;
    }
    final recommended = plans.indexWhere((plan) => plan.isRecommended);
    selectedIndex = recommended >= 0 ? recommended : 0;
    state = SubscriptionViewState.ready;
    if (premium) purchasePending = false;
    notifyListeners();
  }

  void select(int index) {
    if (busy || index < 0 || index >= plans.length) return;
    selectedIndex = index;
    notifyListeners();
  }

  Future<PurchaseOutcome> buySelected() async {
    if (busy || !canPurchase || _disposed) {
      return const PurchaseOutcome.failed('No plan selected.');
    }
    final plan = plans[selectedIndex];
    busy = true;
    notifyListeners();
    try {
      final outcome = await service.purchase(plan);
      purchasePending = outcome.pending;
      if (outcome.success) {
        _markActive(outcome, plan);
      }
      return outcome;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<PurchaseOutcome> restorePurchases() async {
    if (busy || _disposed) return const PurchaseOutcome.failed('Busy');
    busy = true;
    notifyListeners();
    try {
      final outcome = await service.restore();
      purchasePending = outcome.pending;
      if (outcome.success) {
        _markActive(outcome, null);
      }
      return outcome;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void _markActive(PurchaseOutcome outcome, PaywallPlan? plan) {
    premium = true;
    if (plan != null) {
      planKey =
          SubscriptionService.normalizedPlanKey(
            key: plan.key,
            billingPeriod: plan.billingPeriod,
          ) ??
          plan.title;
    }
    entitlement = EntitlementSnapshot(
      active: true,
      productId: outcome.productId,
      expiresAt: outcome.expiresAt,
      managementUrl: outcome.managementUrl,
    );
  }
}
