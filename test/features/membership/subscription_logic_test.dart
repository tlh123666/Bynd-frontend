import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/membership/application/subscription_controller.dart';
import 'package:new_jcvital/features/membership/data/models/paywall.dart';
import 'package:new_jcvital/features/membership/data/purchases_gateway.dart';
import 'package:new_jcvital/features/membership/data/subscription_service.dart';

import 'subscription_fakes.dart';

void main() {
  group('store key selection', () {
    test(
      'simultaneous startup and paywall initialization configure once',
      () async {
        final gateway = FakePurchasesGateway();
        final service = SubscriptionService(
          config: testAppConfig(),
          repository: FakeMembershipRepository(),
          gateway: gateway,
          isIOS: false,
          supported: true,
        );
        await Future.wait([
          service.initialize(),
          service.initialize(),
          service.initialize(),
        ]);
        expect(gateway.configureCalls, 1);
        expect(service.isAvailable, isTrue);
      },
    );

    test('purchase retries a temporary initialization failure', () async {
      final gateway = FakePurchasesGateway()..configureFailures = 1;
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(),
        repository: FakeMembershipRepository()
          ..backend = (premium: true, planKey: 'premium_monthly'),
        gateway: gateway,
        isIOS: false,
        supported: true,
      );
      await service.initialize();
      expect(service.isAvailable, isFalse);
      final outcome = await service.purchase(
        const PaywallPlan(key: 'premium_monthly', billingPeriod: 'monthly'),
      );
      expect(outcome.success, isTrue);
      expect(gateway.configureCalls, 2);
      expect(gateway.purchasedProducts, ['byndhealth_monthly']);
    });
    test('iOS accepts appl_ and Android accepts goog_', () {
      final config = testAppConfig();
      expect(
        SubscriptionService.apiKeyForPlatform(isIOS: true, config: config),
        'appl_test_public_key',
      );
      expect(
        SubscriptionService.apiKeyForPlatform(isIOS: false, config: config),
        'goog_test_public_key',
      );
    });

    test('a key from the wrong store is rejected on both platforms', () {
      final config = testAppConfig(
        apple: 'goog_wrong_store',
        google: 'appl_wrong_store',
      );
      expect(
        SubscriptionService.apiKeyForPlatform(isIOS: true, config: config),
        isEmpty,
      );
      expect(
        SubscriptionService.apiKeyForPlatform(isIOS: false, config: config),
        isEmpty,
      );
    });

    test(
      'iOS initializes with an appl_ key (regression for goog_ check)',
      () async {
        final gateway = FakePurchasesGateway();
        final service = SubscriptionService(
          sessionProvider: testPurchaseSession,
          config: testAppConfig(),
          repository: FakeMembershipRepository(),
          gateway: gateway,
          isIOS: true,
          supported: true,
        );
        await service.initialize();
        expect(service.isAvailable, isTrue);
        expect(gateway.configured, isTrue);
      },
    );

    test('iOS stays disabled when the Apple key is missing', () async {
      final gateway = FakePurchasesGateway();
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(apple: ''),
        repository: FakeMembershipRepository(),
        gateway: gateway,
        isIOS: true,
        supported: true,
      );
      await service.initialize();
      expect(service.isAvailable, isFalse);
      expect(gateway.configured, isFalse);
    });
  });

  group('plan mapping', () {
    test('maps CMS plans to the three store products', () {
      expect(
        SubscriptionService.productIdForPlan(
          key: 'premium_yearly',
          billingPeriod: 'yearly',
        ),
        'byndhealth_yearly',
      );
      expect(
        SubscriptionService.productIdForPlan(
          key: 'premium_6month',
          billingPeriod: '6month',
        ),
        'byndhealth_6month',
      );
      expect(
        SubscriptionService.productIdForPlan(
          key: 'premium_monthly',
          billingPeriod: 'monthly',
        ),
        'byndhealth_monthly',
      );
    });

    test('weekly and unknown periods have no product', () {
      expect(
        SubscriptionService.productIdForPlan(
          key: 'premium_weekly',
          billingPeriod: 'weekly',
        ),
        isNull,
      );
      expect(
        SubscriptionService.productIdForPlan(
          key: 'mystery',
          billingPeriod: 'fortnight',
        ),
        isNull,
      );
    });

    test('declares backend plan keys with the premium_ prefix', () {
      expect(
        SubscriptionService.normalizedPlanKey(
          key: 'annual',
          billingPeriod: 'P1Y',
        ),
        'premium_yearly',
      );
      expect(
        SubscriptionService.normalizedPlanKey(
          key: 'plano',
          billingPeriod: 'semestral',
        ),
        'premium_6month',
      );
    });
  });

  group('paywall DTO', () {
    test('parses CMS payload leniently', () {
      final data = PaywallData.fromJson(samplePaywallJson());
      expect(data.plans, hasLength(3));
      expect(data.purchasablePlans, hasLength(3));
      expect(data.premiumBenefits.single.title, 'Insights com IA');
      expect(data.membership.isPremium, isFalse);
    });

    test('an empty payload does not throw', () {
      final data = PaywallData.fromJson(<String, dynamic>{});
      expect(data.plans, isEmpty);
      expect(data.premiumBenefits, isEmpty);
      expect(data.membership.isPremium, isFalse);
    });
  });

  group('purchase flow', () {
    final yearly = PaywallPlan.fromJson(<String, dynamic>{
      'key': 'premium_yearly',
      'billingPeriod': 'yearly',
      'title': 'Anual',
      'priceAmount': 358.8,
    });

    test(
      'an existing different plan cannot turn a pending upgrade into success',
      () async {
        final repository = FakeMembershipRepository()
          ..backend = (premium: true, planKey: 'premium_monthly');
        final gateway = FakePurchasesGateway()
          ..purchaseResult = const PurchaseOutcome.pending();
        final service = SubscriptionService(
          sessionProvider: testPurchaseSession,
          config: testAppConfig(),
          repository: repository,
          gateway: gateway,
          isIOS: true,
          supported: true,
        );
        await service.initialize();
        expect((await service.purchase(yearly)).pending, isTrue);
      },
    );

    test('notifies Mapa when backend entitlement flips to premium', () async {
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(),
        repository: FakeMembershipRepository()
          ..backend = (premium: true, planKey: 'premium_monthly'),
        gateway: FakePurchasesGateway(),
        isIOS: true,
        supported: true,
      );
      await service.signOut(); // reset the shared last-known entitlement
      final before = membershipRevision.value;
      final result = await service.syncBackend();
      expect(result?.premium, isTrue);
      expect(membershipRevision.value, before + 1);
    });

    test('syncs the backend with the declared plan after a charge', () async {
      final repository = FakeMembershipRepository()
        ..backend = (premium: true, planKey: 'premium_yearly');
      final gateway = FakePurchasesGateway();
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(),
        repository: repository,
        gateway: gateway,
        isIOS: true,
        supported: true,
      );
      await service.initialize();
      final outcome = await service.purchase(yearly);
      expect(outcome.success, isTrue);
      expect(gateway.purchasedProducts, <String>['byndhealth_yearly']);
      expect(repository.syncedPlanKeys, <String?>['premium_yearly']);
    });

    test('a stale SDK cache is rescued by the backend verdict', () async {
      final repository = FakeMembershipRepository()
        ..backend = (premium: true, planKey: 'premium_yearly');
      final gateway = FakePurchasesGateway()
        ..purchaseResult = const PurchaseOutcome.failed('stale customerInfo');
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(),
        repository: repository,
        gateway: gateway,
        isIOS: true,
        supported: true,
      );
      await service.initialize();
      final outcome = await service.purchase(yearly);
      expect(outcome.success, isTrue);
      expect(repository.syncedPlanKeys, hasLength(1));
    });

    test('a cancelled purchase does not sync the backend', () async {
      final repository = FakeMembershipRepository();
      final gateway = FakePurchasesGateway()
        ..purchaseResult = const PurchaseOutcome.cancelled();
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(),
        repository: repository,
        gateway: gateway,
        isIOS: true,
        supported: true,
      );
      await service.initialize();
      final before = membershipPurchaseRevision;
      final outcome = await service.purchase(yearly);
      expect(outcome.cancelled, isTrue);
      expect(repository.syncedPlanKeys, isEmpty);
      expect(membershipPurchaseRevision, before);
    });

    test('a charge that is still pending still counts as a purchase attempt',
        () async {
      final gateway = FakePurchasesGateway()
        ..purchaseResult = const PurchaseOutcome.pending();
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(),
        repository: FakeMembershipRepository(),
        gateway: gateway,
        isIOS: true,
        supported: true,
      );
      await service.initialize();
      final before = membershipPurchaseRevision;
      final outcome = await service.purchase(yearly);
      expect(outcome.pending, isTrue);
      expect(membershipPurchaseRevision, before + 1);
    });
  });

  group('controller state', () {
    test(
      'leaving the page during load does not notify a disposed controller',
      () async {
        final repository = _DelayedRepository();
        final service = SubscriptionService(
          sessionProvider: testPurchaseSession,
          config: testAppConfig(),
          repository: repository,
          gateway: FakePurchasesGateway(),
          isIOS: true,
          supported: true,
        );
        final controller = SubscriptionController(service: service);
        final loading = controller.load();
        controller.dispose();
        repository.result.complete(repository.paywall);
        await expectLater(loading, completes);
      },
    );
    test('backend outage falls back to the local entitlement', () async {
      final repository = FakeMembershipRepository()..failSync = true;
      final gateway = FakePurchasesGateway()..activeEntitlement = true;
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: testAppConfig(),
        repository: repository,
        gateway: gateway,
        isIOS: true,
        supported: true,
      );
      final controller = SubscriptionController(service: service);
      await controller.load();
      expect(controller.state, SubscriptionViewState.ready);
      expect(controller.premium, isTrue);
      // Weekly has no store product, so only two cards are offered.
      expect(controller.plans, hasLength(2));
    });

    test(
      'an explicit backend free verdict wins over a stale local cache',
      () async {
        final repository = FakeMembershipRepository()
          ..backend = (premium: false, planKey: null);
        final gateway = FakePurchasesGateway()..activeEntitlement = true;
        final service = SubscriptionService(
          sessionProvider: testPurchaseSession,
          config: testAppConfig(),
          repository: repository,
          gateway: gateway,
          isIOS: true,
          supported: true,
        );
        final controller = SubscriptionController(service: service);
        await controller.load();
        expect(controller.premium, isFalse);
      },
    );
  });
}

class _DelayedRepository extends FakeMembershipRepository {
  final result = Completer<PaywallData>();
  @override
  Future<PaywallData> fetchPaywall() => result.future;
}
