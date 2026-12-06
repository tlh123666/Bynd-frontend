import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/home/application/home_controller.dart';
import 'package:new_jcvital/features/home/data/demo_home_repository.dart';
import 'package:new_jcvital/features/home/domain/home_models.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_content.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_customize_sheet.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_diary_section.dart';
import 'package:new_jcvital/features/sleep/presentation/pages/sleep_page.dart';
import 'package:new_jcvital/features/home/presentation/pages/home_diary_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:new_jcvital/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/auth_fakes.dart';
import 'package:new_jcvital/core/auth/auth_session.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_account_guard.dart';
import 'home_controller_test.dart'
    show MemoryHomePreferences, MemoryHomeAccessStorage;

Future<HomeController> mount(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = HomeController(
    repository: DemoHomeRepository(),
    preferences: MemoryHomePreferences(),
  );
  addTearDown(controller.dispose);
  await controller.initialize();
  await tester.pumpWidget(
    // 同真实应用一样，将 Atlas 放在导航器外以供后续路由使用。
    AtlasScope(
      repository: AtlasRepository(
        ApiClient(
          baseUrl: Uri.parse('https://api.example.test'),
          tokenProvider: () async => null,
          client: MockClient(
            (_) async => http.Response('{"code":0,"data":null}', 200),
          ),
        ),
      ),
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: HomeContent(
            controller: controller,
            onMenu: () {},
            onProfile: () {},
            onDevice: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('the home summary expands in place and pushes the CTA down', (
    tester,
  ) async {
    await mount(tester);
    final button = find.text('Por que e o que fazer');
    final collapsed = tester.getTopLeft(button).dy;
    await tester.tap(find.text('Mostrar mais'));
    await tester.pumpAndSettle();
    expect(find.text('Mostrar menos'), findsOneWidget);
    expect(tester.getTopLeft(button).dy, greaterThan(collapsed));
    await tester.tap(find.text('Mostrar menos'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(button).dy, closeTo(collapsed, 1));
    expect(tester.takeException(), isNull);
  });
  testWidgets('open content cannot retain another account\'s private data', (
    tester,
  ) async {
    final session = AuthSession(storage: MemoryHomeAccessStorage());
    await session.setAccessToken('account-a');
    final controller = HomeController(
      repository: DemoHomeRepository(),
      preferences: MemoryHomePreferences(),
      session: session,
    );
    await controller.initialize();
    addTearDown(() {
      controller.dispose();
      session.dispose();
      AuthTokenStore.instance.clear();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: HomeAccountGuard(
          controller: controller,
          child: const Text('private-history'),
        ),
      ),
    );
    expect(find.text('private-history'), findsOneWidget);
    await session.signOut();
    await tester.pumpAndSettle();
    expect(find.text('private-history'), findsNothing);
  });
  testWidgets('dragging the handle changes the saved Home order', (
    tester,
  ) async {
    final controller = await mount(tester);
    await Scrollable.ensureVisible(
      tester.element(find.byTooltip('Personalizar a Home')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Personalizar a Home'));
    await tester.pumpAndSettle();
    final handle = find.byType(ReorderableDragStartListener).first;
    final start = tester.getCenter(handle);
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(0, 10));
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.moveTo(start + const Offset(0, 95));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();
    expect(controller.signals.first, HomeSignal.steps);
    expect(controller.signals.indexOf(HomeSignal.sleep), greaterThan(0));
  });
  testWidgets(
    'anonymous application opens login at 320px without overflowing',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthHarness();
      addTearDown(auth.dispose);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(ByndApp(authController: auth.auth));
      await tester.pumpAndSettle();
      expect(find.text('Continuar com e-mail'), findsOneWidget);
    },
  );
  testWidgets('Home shows six swipeable signals and customization persists', (
    tester,
  ) async {
    final controller = await mount(tester);
    expect(find.text('Seu corpo pede um dia leve hoje.'), findsOneWidget);
    expect(controller.signals, hasLength(6));
    expect(find.text('1/25'), findsNothing);
    final carousel = find.byKey(const PageStorageKey('home-signals-carousel'));
    await tester.ensureVisible(carousel);
    await tester.pumpAndSettle();
    await tester.drag(carousel, const Offset(-680, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-signal-vo2')), findsOneWidget);
    await Scrollable.ensureVisible(
      tester.element(find.byTooltip('Personalizar a Home')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Personalizar a Home'));
    await tester.pumpAndSettle();
    final sheet = find.byType(HomeCustomizeSheet);
    final checkboxes = find.descendant(
      of: sheet,
      matching: find.byType(Checkbox),
    );
    await tester.tap(checkboxes.first);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Salvar'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
    final distance = find.descendant(
      of: sheet,
      matching: find.text('Distância'),
    );
    await tester.ensureVisible(distance);
    await tester.tap(distance);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();
    expect(controller.signals.length, 6);
    expect(controller.signals.contains(HomeSignal.sleep), false);
    expect(controller.signals.last, HomeSignal.distance);
    await controller.reload();
    await tester.pumpAndSettle();
    expect(controller.signals.last, HomeSignal.distance);
    expect(tester.takeException(), isNull);
  });
  testWidgets('signal card opens history and closes back to the same Home', (
    tester,
  ) async {
    await mount(tester);
    final card = find.byKey(const ValueKey('home-signal-sleep'));
    await Scrollable.ensureVisible(tester.element(card), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pump();
    // This test verifies routing; sleep rendering is covered with controlled
    // repositories in sleep_page_test. Do not wait for an asset-backed spinner.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SleepPage), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(SleepPage), findsNothing);
    expect(find.byType(HomeContent), findsOneWidget);
  });
  testWidgets(
    'Home diary entry opens the diary feature with its selected date',
    (tester) async {
      final controller = await mount(tester);
      // The visible Home link keeps the selected day when navigating.
      final link = find.descendant(
        of: find.byType(HomeDiarySection),
        matching: find.widgetWithText(TextButton, 'Ver todos ›'),
      );
      await Scrollable.ensureVisible(tester.element(link), alignment: .45);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HomeDiaryPage), findsOneWidget);
      expect(
        tester.widget<HomeDiaryPage>(find.byType(HomeDiaryPage)).controller,
        controller,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'compact screen and large text remain scrollable without overflow',
    (tester) async {
      await mount(tester, size: const Size(320, 600), scale: 1.5);
      await tester.ensureVisible(find.widgetWithText(AppButton, 'Abrir site'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeContent), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
