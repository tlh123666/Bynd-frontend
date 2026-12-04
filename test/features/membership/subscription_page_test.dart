import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/core/config/app_config.dart';
import 'package:new_jcvital/core/config/app_config_loader.dart';
import 'package:new_jcvital/features/membership/data/subscription_service.dart';
import 'package:new_jcvital/features/membership/presentation/pages/subscription_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

import 'subscription_fakes.dart';

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: const <Locale>[Locale('pt', 'BR')],
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: home,
);

SubscriptionService _service({
  required FakeMembershipRepository repository,
  required FakePurchasesGateway gateway,
  String apple = 'appl_test_public_key',
  bool supported = true,
}) => SubscriptionService(
  sessionProvider: testPurchaseSession,
  config: testAppConfig(apple: apple),
  repository: repository,
  gateway: gateway,
  isIOS: true,
  supported: supported,
);

/// 三层付费墙内容比测试默认 800x600 视口长，统一用真机比例的视口，
/// 否则下方 CTA 在屏幕外，tap() 会打空。
void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(471, 990);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// 三层付费墙：宣传页 → 功能详情 → 套餐选择。
Future<void> _goToDetails(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('subscription-intro-next')));
  await tester.pumpAndSettle();
}

Future<void> _goToPlans(WidgetTester tester) async {
  await _goToDetails(tester);
  await tester.tap(find.byKey(const ValueKey('subscription-details-next')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'missing store prices explain the disabled button and retry recovers checkout',
    (tester) async {
      _useTallViewport(tester);
      final gateway = FakePurchasesGateway()..storePrices = {};
      final service = _service(
        repository: FakeMembershipRepository(),
        gateway: gateway,
      );
      await tester.pumpWidget(_app(SubscriptionPage(service: service)));
      await tester.pumpAndSettle();
      await _goToPlans(tester);
      expect(
        find.text(
          'Não foi possível carregar este plano na loja. Tente novamente.',
        ),
        findsOneWidget,
      );
      expect(gateway.purchaseCalls, 0);
      gateway.storePrices = {'byndhealth_yearly': r'R$ 358,80'};
      await tester.ensureVisible(find.text('Tentar novamente'));
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      expect(find.text('Assinaturas indisponíveis'), findsNothing);
      await tester.ensureVisible(find.text('Assinar'));
      await tester.tap(find.text('Assinar'));
      await tester.pumpAndSettle();
      expect(gateway.purchasedProducts, ['byndhealth_yearly']);
    },
  );

  testWidgets(
    'plain flutter run loads bundled store config and enables Android purchase',
    (tester) async {
      _useTallViewport(tester);
      final previous = AppConfig.current;
      addTearDown(() => AppConfig.configure(previous));
      final config = await AppConfigLoader.load();
      expect(config.revenueCatGoogleApiKey, startsWith('goog_'));
      expect(config.revenueCatAppleApiKey, startsWith('appl_'));
      final gateway = FakePurchasesGateway();
      final service = SubscriptionService(
        sessionProvider: testPurchaseSession,
        config: config,
        repository: FakeMembershipRepository(),
        gateway: gateway,
        isIOS: false,
        supported: true,
      );
      await tester.pumpWidget(_app(SubscriptionPage(service: service)));
      await tester.pumpAndSettle();
      await _goToPlans(tester);
      expect(find.text('Assinaturas indisponíveis'), findsNothing);
      await tester.ensureVisible(find.text('Assinar'));
      await tester.tap(find.text('Assinar'));
      await tester.pumpAndSettle();
      expect(gateway.purchaseCalls, 1);
    },
  );

  testWidgets('retry enables purchase after store initialization fails once', (
    tester,
  ) async {
    _useTallViewport(tester);
    final gateway = FakePurchasesGateway()..configureFailures = 3;
    final service = _service(
      repository: FakeMembershipRepository(),
      gateway: gateway,
    );
    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();
    await _goToPlans(tester);
    expect(find.text('Assinaturas indisponíveis'), findsOneWidget);
    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Mensal'), findsOneWidget);
    expect(find.text('Anual'), findsOneWidget);
    expect(find.text(r'R$ 49,90'), findsOneWidget);
    expect(find.text(r'R$ 50.00'), findsNothing);
    expect(find.text('Termos de uso'), findsOneWidget);
    expect(find.text('Semanal'), findsNothing);
    expect(find.text('Assinar'), findsOneWidget);
    expect(find.text('Assinaturas indisponíveis'), findsNothing);
    await tester.ensureVisible(find.text('Assinar'));
    await tester.tap(find.text('Assinar'));
    await tester.pumpAndSettle();
    expect(gateway.configureCalls, 4);
    expect(gateway.purchaseCalls, 1);
  });
  testWidgets(
    'intro -> details -> plans renders CMS plans without a weekly plan',
    (tester) async {
      _useTallViewport(tester);
      final repository = FakeMembershipRepository();
      final gateway = FakePurchasesGateway();
      final service = _service(repository: repository, gateway: gateway);

      await tester.pumpWidget(_app(SubscriptionPage(service: service)));
      await tester.pumpAndSettle();

      // 第 1 层：宣传页没有价格和购买按钮。
      expect(service.isAvailable, isTrue, reason: 'appl_ key must initialize');
      expect(
        find.text('Entenda o porquê, não só o que aconteceu.'),
        findsOneWidget,
      );
      expect(find.text('Mensal'), findsNothing);
      expect(find.text('Assinar'), findsNothing);

      // 第 2 层：功能详情写清免费边界与真实支付渠道。
      await _goToDetails(tester);
      expect(find.text('Insights com IA'), findsOneWidget);
      expect(find.text('O que continua grátis'), findsOneWidget);
      expect(
        find.textContaining('Pix, boleto e parcelamento em 12x'),
        findsOneWidget,
      );
      expect(
        find.text('Sem contagem regressiva e sem preço por tempo limitado.'),
        findsOneWidget,
      );

      // 第 3 层：套餐选择。
      await tester.tap(find.byKey(const ValueKey('subscription-details-next')));
      await tester.pumpAndSettle();
      expect(find.text('Mensal'), findsOneWidget);
      expect(find.text('Anual'), findsOneWidget);
      expect(find.text('Semanal'), findsNothing);
      expect(find.text('Assinar'), findsOneWidget);
      expect(find.text('Assinaturas indisponíveis'), findsNothing);
    },
  );

  testWidgets('a Play key on iOS disables purchases without hiding plans', (
    tester,
  ) async {
    _useTallViewport(tester);
    final service = _service(
      repository: FakeMembershipRepository(),
      gateway: FakePurchasesGateway(),
      apple: 'goog_wrong_store_key',
    );

    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();
    await _goToPlans(tester);

    expect(service.isAvailable, isFalse);
    expect(find.text('Assinaturas indisponíveis'), findsOneWidget);
    expect(find.text('Mensal'), findsOneWidget);
  });

  testWidgets('an active backend entitlement shows the subscribed state', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repository = FakeMembershipRepository()
      ..backend = (premium: true, planKey: 'premium_yearly');
    final service = _service(
      repository: repository,
      gateway: FakePurchasesGateway(),
    );

    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();
    await _goToPlans(tester);

    expect(find.text('Premium ativo'), findsOneWidget);
    expect(find.textContaining('premium_yearly'), findsOneWidget);
    expect(find.text('Assinar'), findsNothing);
  });

  testWidgets('tapping Assinar purchases the recommended store product', (
    tester,
  ) async {
    _useTallViewport(tester);
    final repository = FakeMembershipRepository();
    final gateway = FakePurchasesGateway();
    final service = _service(repository: repository, gateway: gateway);

    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();
    await _goToPlans(tester);
    await tester.tap(find.text('Assinar'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(gateway.purchaseCalls, 1);
    expect(gateway.purchasedProducts, <String>['byndhealth_yearly']);
    // load() performs an initial plan-less sync, the purchase declares the tier.
    expect(repository.syncedPlanKeys.last, 'premium_yearly');
  });

  testWidgets(
    'header back walks the three layers instead of leaving the page',
    (tester) async {
      _useTallViewport(tester);
      final service = _service(
        repository: FakeMembershipRepository(),
        gateway: FakePurchasesGateway(),
      );
      await tester.pumpWidget(_app(SubscriptionPage(service: service)));
      await tester.pumpAndSettle();
      await _goToPlans(tester);

      await tester.tap(find.byKey(const ValueKey('subscription-back')));
      await tester.pumpAndSettle();
      expect(find.text('O que continua grátis'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('subscription-back')));
      await tester.pumpAndSettle();
      expect(
        find.text('Entenda o porquê, não só o que aconteceu.'),
        findsOneWidget,
      );
    },
  );
}
