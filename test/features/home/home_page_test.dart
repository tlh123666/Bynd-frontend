import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_scope.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/home/application/home_controller.dart';
import 'package:new_jcvital/features/home/data/demo_home_repository.dart';
import 'package:new_jcvital/features/home/data/remote_home_repository.dart';
import 'package:new_jcvital/features/home/domain/home_models.dart';
import 'package:new_jcvital/features/home/home_page.dart';
import 'package:new_jcvital/features/home/presentation/pages/health_panel_page.dart';
import 'package:new_jcvital/features/home/presentation/widgets/health_panel_card.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_content.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_customize_sheet.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_diary_section.dart';
import 'package:new_jcvital/features/sleep/presentation/pages/sleep_page.dart';
import 'package:new_jcvital/features/wellness/presentation/rhythm_page.dart';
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

  testWidgets(
    'health panel updates its scores by date and opens rhythm details on a narrow display',
    (tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final remote = RemoteHomeRepository(
        ApiClient(
          baseUrl: Uri.parse('https://example.test/api/v1'),
          tokenProvider: () async => 'test-token',
          client: MockClient((request) async {
            final path = request.url.path;
            final date = request.url.queryParameters['date'];
            if (path.endsWith('/sleep/experience')) {
              return response({
                'summary': {
                  'hasData': true,
                  'sleepScore': date == '2026-12-07' ? 82 : 72,
                },
              });
            }
            if (path.endsWith('/vitality/recovery/experience')) {
              return response({
                'date': date,
                'score': date == '2026-12-07' ? 57 : 51,
              });
            }
            if (path.endsWith('/rhythm/experience')) {
              return response({
                'date': date,
                'shiftMinutes': date == '2026-12-07' ? 29 : -20,
              });
            }
            if (path.endsWith('/vitality/energy/experience')) {
              return response({'date': date, 'score': 68});
            }
            if (path.endsWith('/metabolism/experience')) {
              return response({
                'day': {'date': date},
              });
            }
            return response({});
          }),
        ),
      );
      final controller = HomeController(
        repository: remote,
        preferences: MemoryHomePreferences(),
        clock: () => DateTime(2026, 12, 7, 12),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('pt', 'BR'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: HealthPanelPage(
              controller: controller,
              active: true,
              onRefresh: controller.reload,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      HealthPanelCard card(String id) =>
          tester.widget(find.byKey(ValueKey(id)));
      expect(card('health-recovery').value, '57');
      expect(card('health-sleep-score').value, '82');
      expect(card('health-rhythm').value, '+29');
      await tester.tap(find.text('Ontem'));
      await tester.pumpAndSettle();
      expect(card('health-recovery').value, '51');
      expect(card('health-sleep-score').value, '72');
      expect(card('health-rhythm').value, '−20');
      await tester.tap(find.byKey(const ValueKey('health-rhythm')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<RhythmPage>(find.byType(RhythmPage)).date,
        DateTime(2026, 12, 6),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('open Home refreshes signals and heart alerts', (tester) async {
    SharedPreferences.setMockInitialValues({'home.feed.tips.v1.user-a': true});
    final auth = AuthHarness()..store.value = loginTokens();
    addTearDown(auth.dispose);
    await auth.auth.restore();
    final counts = <String, int>{};
    int? steps;
    Map<String, int>? restingHeartRateDeviation;
    final client = ApiClient(
      baseUrl: Uri.parse('https://example.test/api/v1'),
      tokenProvider: () async => auth.session.accessToken,
      client: MockClient((request) async {
        final path = request.url.path;
        counts.update(path, (count) => count + 1, ifAbsent: () => 1);
        if (path.endsWith('daily-summary')) {
          return response({'steps': ?steps});
        }
        if (path.endsWith('/heart-rate/experience')) {
          return response({
            'summary': {'restingHeartRate': 58},
            'alerts': {'restingHeartRateDeviation': ?restingHeartRateDeviation},
          });
        }
        if (path.endsWith('/profile')) return response({'id': 'user-a'});
        return response({});
      }),
    );
    final controller = HomeController(
      repository: RemoteHomeRepository(client, timezone: () => 'UTC'),
      preferences: MemoryHomePreferences(),
      session: auth.session,
      clock: () => DateTime(2026, 12, 7, 12),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      AuthScope(
        controller: auth.auth,
        child: AtlasScope(
          repository: AtlasRepository(client),
          child: MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('pt', 'BR'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HomePage(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final carousel = find.byKey(const PageStorageKey('home-signals-carousel'));
    await tester.ensureVisible(carousel);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('home-signal-steps'));
    expect(tester.widget<AppSignalCard>(card).value, '—');
    final directions = counts['/api/v1/me/health-data/today-direction'];
    final summaries = counts['/api/v1/me/health-data/daily-summary']!;
    steps = 4281;
    // The alert can change while today's measured heart rate stays unchanged.
    restingHeartRateDeviation = {
      'currentBpm': 58,
      'baselineLowerBpm': 51,
      'baselineUpperBpm': 56,
      'deviationBpm': 2,
      'consecutiveNights': 5,
    };
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(tester.widget<AppSignalCard>(card).value, '4.281');
    expect(find.text('51–56'), findsOneWidget);
    expect(find.text('+2 bpm acima'), findsOneWidget);
    expect(find.text('5 noites seguidas'), findsOneWidget);
    expect(counts['/api/v1/me/health-data/daily-summary'], summaries + 1);
    expect(counts['/api/v1/me/health-data/today-direction'], directions);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    steps = 4321;
    restingHeartRateDeviation = {
      'currentBpm': 58,
      'baselineLowerBpm': 61,
      'baselineUpperBpm': 66,
      'deviationBpm': -3,
      'consecutiveNights': 1,
    };
    await tester.pump(const Duration(minutes: 1));
    expect(counts['/api/v1/me/health-data/daily-summary'], summaries + 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(tester.widget<AppSignalCard>(card).value, '4.321');
    final below = find.text('−3 bpm abaixo');
    expect(below, findsOneWidget);
    expect(find.text('+2 bpm acima'), findsNothing);
    await Scrollable.ensureVisible(tester.element(below), alignment: .45);
    await tester.pumpAndSettle();
    await tester.tap(below);
    await tester.pumpAndSettle();
    expect(find.text('Sua faixa usual · 61–66 bpm'), findsOneWidget);
    Navigator.of(
      tester.element(find.text('Sua faixa usual · 61–66 bpm')),
    ).pop();
    await tester.pumpAndSettle();

    restingHeartRateDeviation = null;
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(below, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
  });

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
