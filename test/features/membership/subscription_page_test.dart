import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
  config: testAppConfig(apple: apple),
  repository: repository,
  gateway: gateway,
  isIOS: true,
  supported: supported,
);

void main() {
  testWidgets('iOS renders CMS plans and hides products the store lacks', (
    tester,
  ) async {
    final repository = FakeMembershipRepository();
    final gateway = FakePurchasesGateway();
    final service = _service(repository: repository, gateway: gateway);

    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();

    expect(service.isAvailable, isTrue, reason: 'appl_ key must initialize');
    expect(find.text('Mensal'), findsOneWidget);
    expect(find.text('Anual'), findsOneWidget);
    expect(find.text('Semanal'), findsNothing);
    expect(find.text('Assinar'), findsOneWidget);
    expect(find.text('Insights com IA'), findsOneWidget);
    expect(find.text('Assinaturas indisponíveis'), findsNothing);
  });

  testWidgets('a Play key on iOS disables purchases without hiding plans', (
    tester,
  ) async {
    final service = _service(
      repository: FakeMembershipRepository(),
      gateway: FakePurchasesGateway(),
      apple: 'goog_wrong_store_key',
    );

    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();

    expect(service.isAvailable, isFalse);
    expect(find.text('Assinaturas indisponíveis'), findsOneWidget);
    expect(find.text('Mensal'), findsOneWidget);
  });

  testWidgets('an active backend entitlement shows the subscribed state', (
    tester,
  ) async {
    final repository = FakeMembershipRepository()
      ..backend = (premium: true, planKey: 'premium_yearly');
    final service = _service(
      repository: repository,
      gateway: FakePurchasesGateway(),
    );

    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();

    expect(find.text('Premium ativo'), findsOneWidget);
    expect(find.textContaining('premium_yearly'), findsOneWidget);
    expect(find.text('Assinar'), findsNothing);
  });

  testWidgets('tapping Assinar purchases the recommended store product', (
    tester,
  ) async {
    final repository = FakeMembershipRepository();
    final gateway = FakePurchasesGateway();
    final service = _service(repository: repository, gateway: gateway);

    await tester.pumpWidget(_app(SubscriptionPage(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assinar'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(gateway.purchaseCalls, 1);
    expect(gateway.purchasedProducts, <String>['byndhealth_yearly']);
    // load() performs an initial plan-less sync, the purchase declares the tier.
    expect(repository.syncedPlanKeys.last, 'premium_yearly');
  });
}
