import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/membership/data/subscription_service.dart';
import 'package:new_jcvital/features/membership/data/purchases_gateway.dart';
import 'package:new_jcvital/features/membership/data/models/paywall.dart';
import 'subscription_fakes.dart';
import 'package:new_jcvital/features/membership/application/subscription_controller.dart';

class ControlledGateway extends FakePurchasesGateway {
  bool failIdentity = false;
  Completer<PurchaseOutcome>? checkout;
  final entered = Completer<void>();
  @override
  Future<void> identify(String id) async {
    if (failIdentity) throw StateError('identity unavailable');
    await super.identify(id);
  }

  @override
  Future<PurchaseOutcome> purchase(
    String productId,
    String entitlementId,
  ) async {
    await super.purchase(productId, entitlementId);
    if (!entered.isCompleted) entered.complete();
    return checkout?.future ?? purchaseResult;
  }
}

void main() {
  final plan = PaywallPlan.fromJson({
    'key': 'premium_yearly',
    'billingPeriod': 'yearly',
  });
  late PurchaseSession? session;
  late ControlledGateway gateway;
  late FakeMembershipRepository repository;
  late SubscriptionService service;
  setUp(() {
    session = (userId: 'account-a', accessToken: 'token-a');
    gateway = ControlledGateway();
    repository = FakeMembershipRepository();
    service = SubscriptionService(
      config: testAppConfig(),
      repository: repository,
      gateway: gateway,
      isIOS: true,
      supported: true,
      sessionProvider: () => session,
    );
  });
  test('anonymous users cannot purchase', () async {
    session = null;
    await service.initialize();
    expect((await service.purchase(plan)).success, isFalse);
    expect(gateway.purchaseCalls, 0);
  });
  test('missing store prices disable the purchase button', () async {
    gateway.storePrices = {};
    final controller = SubscriptionController(service: service);
    await controller.load();
    expect(controller.canPurchase, isFalse);
    await controller.buySelected();
    expect(gateway.purchaseCalls, 0);
  });
  test(
    'pending checkout blocks repeat purchases until backend activation',
    () async {
      final controller = SubscriptionController(service: service);
      await controller.load();
      expect((await controller.buySelected()).pending, isTrue);
      expect(controller.canPurchase, isFalse);
      await controller.buySelected();
      expect(gateway.purchaseCalls, 1);
      repository.backend = (premium: true, planKey: 'premium_yearly');
      await controller.load();
      expect(controller.premium, isTrue);
      expect(controller.purchasePending, isFalse);
    },
  );
  test(
    'identity failure prevents checkout and retries on next attempt',
    () async {
      gateway.failIdentity = true;
      await service.initialize();
      await service.purchase(plan);
      expect(gateway.purchaseCalls, 0);
      gateway.failIdentity = false;
      await service.purchase(plan);
      expect(gateway.identifiedUsers, ['account-a']);
      expect(gateway.purchaseCalls, 1);
    },
  );
  test(
    'switching accounts during checkout cannot sync or activate the new account',
    () async {
      gateway.checkout = Completer<PurchaseOutcome>();
      await service.initialize();
      final purchase = service.purchase(plan);
      await gateway.entered.future;
      session = (userId: 'account-b', accessToken: 'token-b');
      final identify = service.identify('account-b');
      expect(gateway.identifiedUsers, ['account-a']);
      gateway.checkout!.complete(const PurchaseOutcome.success());
      expect((await purchase).success, isFalse);
      expect(repository.syncedPlanKeys, isEmpty);
      await identify;
      expect(gateway.identifiedUsers, ['account-a', 'account-b']);
    },
  );
  test('a successful store charge waits for backend activation', () async {
    await service.initialize();
    expect((await service.purchase(plan)).pending, isTrue);
  });
  test(
    'restore awaits the backend instead of reporting premature activation',
    () async {
      await service.initialize();
      expect((await service.restore()).pending, isTrue);
      repository.backend = (premium: true, planKey: 'premium_yearly');
      expect((await service.restore()).success, isTrue);
    },
  );
}
