import 'package:new_jcvital/core/config/app_config.dart';
import 'package:new_jcvital/features/membership/data/membership_repository.dart';
import 'package:new_jcvital/features/membership/data/models/paywall.dart';
import 'package:new_jcvital/features/membership/data/purchases_gateway.dart';
import 'package:new_jcvital/features/membership/data/subscription_service.dart';

PurchaseSession? testPurchaseSession() =>
    (userId: 'test-user', accessToken: 'test-token');

AppConfig testAppConfig({
  String apple = 'appl_test_public_key',
  String google = 'goog_test_public_key',
}) => AppConfig.resolve(
  values: <String, String>{
    'REVENUECAT_GOOGLE_API_KEY': google,
    'REVENUECAT_APPLE_API_KEY': apple,
    'REVENUECAT_ENTITLEMENT_ID': 'premium',
  },
);

Map<String, dynamic> samplePaywallJson() => <String, dynamic>{
  'membership': <String, dynamic>{'tier': 'free', 'premium': false},
  'freeBenefits': <dynamic>[],
  'premiumBenefits': <dynamic>[
    <String, dynamic>{
      'key': 'ai',
      'tier': 'premium',
      'title': 'Insights com IA',
      'description': 'Resumos diários do seu corpo',
      'icon': 'spark',
      'sortOrder': 1,
    },
  ],
  'plans': <dynamic>[
    <String, dynamic>{
      'key': 'premium_monthly',
      'tier': 'premium',
      'billingPeriod': 'monthly',
      'title': 'Mensal',
      'currency': 'BRL',
      'priceAmount': 50.0,
      'sortOrder': 1,
    },
    <String, dynamic>{
      'key': 'premium_yearly',
      'tier': 'premium',
      'billingPeriod': 'yearly',
      'title': 'Anual',
      'currency': 'BRL',
      'priceAmount': 358.8,
      'isRecommended': true,
      'sortOrder': 2,
    },
    // A weekly CMS plan has no App Store / Play product and must be hidden.
    <String, dynamic>{
      'key': 'premium_weekly',
      'tier': 'premium',
      'billingPeriod': 'weekly',
      'title': 'Semanal',
      'currency': 'BRL',
      'priceAmount': 14.9,
      'sortOrder': 3,
    },
  ],
};

class FakeMembershipRepository implements MembershipRepository {
  PaywallData paywall = PaywallData.fromJson(samplePaywallJson());
  ({bool premium, String? planKey}) backend = (premium: false, planKey: null);
  bool failSync = false;
  final List<String?> syncedPlanKeys = <String?>[];

  @override
  Future<PaywallData> fetchPaywall() async => paywall;

  @override
  Future<({bool premium, String? planKey})> syncRevenueCat({
    String? planKey,
    String? expectedAccessToken,
  }) async {
    syncedPlanKeys.add(planKey);
    if (failSync) throw StateError('offline');
    return backend;
  }
}

class FakePurchasesGateway implements PurchasesGateway {
  Map<String, String> storePrices = {
    'byndhealth_monthly': r'R$ 49,90',
    'byndhealth_yearly': r'R$ 358,80',
  };
  @override
  Future<Map<String, String>> prices() async => configured ? storePrices : {};
  int configureCalls = 0;
  int configureFailures = 0;
  bool configured = false;
  bool activeEntitlement = false;
  PurchaseOutcome purchaseResult = const PurchaseOutcome.success();
  PurchaseOutcome restoreResult = const PurchaseOutcome.success();
  int purchaseCalls = 0;
  int restoreCalls = 0;
  final List<String> purchasedProducts = <String>[];
  final List<String> identifiedUsers = <String>[];

  @override
  Future<void> configure(String apiKey, {required bool debugLogs}) async {
    configureCalls++;
    if (configureFailures > 0) {
      configureFailures--;
      throw StateError('Store temporarily unavailable');
    }
    configured = true;
  }

  @override
  Future<void> identify(String userId) async {
    identifiedUsers.add(userId);
  }

  @override
  Future<void> reset() async {}

  @override
  Future<EntitlementSnapshot> entitlement(String entitlementId) async =>
      EntitlementSnapshot(active: activeEntitlement);

  @override
  Future<PurchaseOutcome> purchase(
    String productId,
    String entitlementId,
  ) async {
    purchaseCalls++;
    purchasedProducts.add(productId);
    return purchaseResult;
  }

  @override
  Future<PurchaseOutcome> restore(String entitlementId) async {
    restoreCalls++;
    return restoreResult;
  }
}
