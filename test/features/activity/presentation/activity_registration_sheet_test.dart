import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/design_system/components/app_frosted_modal_sheet.dart';
import 'package:new_jcvital/design_system/design_system.dart' show AppButton;
import 'package:new_jcvital/features/activity/presentation/widgets/activity_registration_sheet.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/data/activity_workout_upload_service.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_effort_scale.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import '../activity_type_directory_test_support.dart';
import '../exercise_catalog_test_support.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installExerciseCatalogTestItems();
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(() {
    removeActivityTypeDirectoryTestLoader();
    resetExerciseCatalogTestItems();
  });
  testWidgets('pending workout overlap clears when changing day', (
    tester,
  ) async {
    final now = DateTime.now();
    final begin = DateTime(now.year, now.month, now.day - 1, 7, 20);
    await LocalActivitySessionStore(null).save({
      'activityId': 'corrida',
      'source': 'manual',
      'startedAt': begin.toUtc().toIso8601String(),
      'endedAt': begin
          .add(const Duration(minutes: 10))
          .toUtc()
          .toIso8601String(),
      'durationMilliseconds': 600000,
    });
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ActivityRegistrationSheet.show(context, initialDay: 1),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final warning = find.text('Já existe outra atividade nesse horário.');
    expect(warning, findsOneWidget);
    await tester.tap(find.text('Hoje'));
    await tester.pumpAndSettle();
    expect(warning, findsNothing);
    await tester.tap(find.text('Ontem'));
    await tester.pumpAndSettle();
    expect(warning, findsOneWidget);
  });

  testWidgets('persists a manual activity and opens its saved detail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ActivityRegistrationSheet.show(context, initialDay: 1),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(AppFrostedModalSheet), findsOneWidget);
    expect(find.text('Registrar atividade'), findsOneWidget);
    // 未登录或接口不可用时用本地同公式兜底：6 × 45 = 270，档位按 effort=6 取 moderate。
    expect(find.text('270'), findsOneWidget);
    expect(find.text('Distância'), findsOneWidget);
    expect(find.text('MODERADA'), findsOneWidget);
    expect(find.text('CARGA ESTIMADA'), findsOneWidget);
    final save = find.widgetWithText(AppButton, 'Salvar');
    expect(tester.widget<AppButton>(save).onPressed, isNull);
    await tester.ensureVisible(find.text('Duração'));
    await tester.tap(find.text('Duração'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Concluído'));
    await tester.pumpAndSettle();
    expect(tester.widget<AppButton>(save).onPressed, isNull);
    await tester.scrollUntilVisible(
      find.byKey(const Key('registration-effort')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    final scale = find.byKey(const Key('registration-effort'));
    await tester.tapAt(tester.getTopLeft(scale) + const Offset(10, 40));
    await tester.pumpAndSettle();
    expect(tester.widget<ActivityEffortScale>(scale).value, 1);
    expect(tester.widget<AppButton>(save).onPressed, isNotNull);
    final scaleBounds = tester.getRect(scale);
    await tester.tapAt(
      Offset(scaleBounds.left + scaleBounds.width * .45, scaleBounds.center.dy),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<ActivityEffortScale>(scale).value, 5);
    final levelLabel = find.text('MODERADA');
    await tester.scrollUntilVisible(
      levelLabel,
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    const moderateBlue = Color(0xff9cc4ff);
    expect(tester.widget<Text>(levelLabel).style?.color, moderateBlue);
    final bars = tester.widgetList<Container>(
      find.descendant(of: scale, matching: find.byType(Container)),
    );
    expect(
      bars
          .map((bar) => bar.decoration)
          .whereType<BoxDecoration>()
          .where((decoration) => decoration.color == moderateBlue),
      hasLength(5),
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ActivitySavedSessionSheet), findsOneWidget);
    expect(find.byType(AppFrostedModalSheet), findsOneWidget);
    expect(find.text('Corrida'), findsOneWidget);
    final record = (await LocalActivitySessionStore(null).load()).single;
    expect(record['activityId'], 'corrida');
    expect(record['source'], 'manual');
    expect(record.containsKey('distanceMeters'), isFalse);
    expect(record['durationMilliseconds'], 45 * 60000);
    expect(record['effort'], 5);
    expect(find.text('225'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
    expect(find.text('Registrar atividade'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('manual distance uploads without attaching a GPS route', () async {
    const userId = 'manual-workout-fixture';
    AuthTokenStore.instance.setAccessToken('fixture-token');
    addTearDown(AuthTokenStore.instance.clear);
    final store = LocalActivitySessionStore(userId);
    final startedAt = DateTime.utc(2026, 12, 5, 10);
    final session = await store.save({
      'activityId': 'corrida',
      'source': 'manual',
      'startedAt': startedAt.toIso8601String(),
      'endedAt': startedAt.add(const Duration(minutes: 45)).toIso8601String(),
      'durationMilliseconds': 45 * 60000,
      'effort': 6,
      'distanceMeters': 5000,
      'distanceSource': 'manual',
    });
    final uploads = <Map<String, dynamic>>[];
    final client = ApiClient(
      baseUrl: Uri.parse('https://unit.example/api/v1'),
      tokenProvider: () async => AuthTokenStore.instance.accessToken,
      client: MockClient((request) async {
        uploads.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(
          '{"code":200,"data":{"id":"workout-fixture"}}',
          200,
        );
      }),
    );
    addTearDown(client.close);
    await ActivityWorkoutUploadService(client: client).syncOne(userId, session);
    expect(uploads.single['distanceMeters'], 5000);
    expect(uploads.single['source'], 'manual');
    expect(uploads.single['distanceSource'], 'manual');
    expect(uploads.single['routePoints'], isEmpty);
    expect((await store.load()).single['syncStatus'], 'uploaded');
  });

  test('queued workout keeps its account when the token changes', () async {
    const userId = 'queued-workout-owner';
    AuthTokenStore.instance.setAccessToken('token-a');
    addTearDown(AuthTokenStore.instance.clear);
    final store = LocalActivitySessionStore(userId);
    final draft = <String, Object?>{
      'activityId': 'corrida',
      'source': 'manual',
      'startedAt': '2026-12-05T10:00:00Z',
      'endedAt': '2026-12-05T10:45:00Z',
      'durationMilliseconds': 2700000,
    };
    final first = await store.save(draft);
    final second = await store.save(draft);
    final started = Completer<void>();
    final response = Completer<http.Response>();
    final sends = <String?>[];
    final client = ApiClient(
      baseUrl: Uri.parse('https://unit.example/api/v1'),
      tokenProvider: () async => AuthTokenStore.instance.accessToken,
      client: MockClient((request) async {
        sends.add(request.headers['authorization']);
        if (!started.isCompleted) started.complete();
        return response.future;
      }),
    );
    addTearDown(client.close);
    final service = ActivityWorkoutUploadService(client: client);
    final firstUpload = service.syncOne(userId, first);
    await started.future;
    final queued = service.syncOne(userId, second);
    AuthTokenStore.instance.setAccessToken('token-b');
    response.complete(
      http.Response('{"code":200,"data":{"id":"workout-a"}}', 200),
    );
    await Future.wait([firstUpload, queued]);
    expect(sends, ['Bearer token-a']);
    expect((await store.load()).first['syncStatus'], 'pending');
  });

  testWidgets('strength registration saves a selected exercise and its sets', (
    tester,
  ) async {
    const screen = Size(390, 844);
    const systemPadding = FakeViewPadding(top: 24, bottom: 20);
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = systemPadding;
    tester.view.viewPadding = systemPadding;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ActivityRegistrationSheet.show(context, initialDay: 1),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final save = find.widgetWithText(AppButton, 'Salvar');
    final saveBounds = tester.getRect(save);
    expect(
      saveBounds.bottom,
      lessThanOrEqualTo(screen.height - systemPadding.bottom),
    );
    await tester.tap(find.text('Corrida'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Musculação');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Musculação').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duração'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Concluído'));
    await tester.pumpAndSettle();
    final effort = find.byKey(const Key('registration-effort'));
    await tester.scrollUntilVisible(
      effort,
      185,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(effort);
    await tester.tap(effort);
    final add = find.text('Adicionar exercícios');
    await tester.scrollUntilVisible(
      add,
      170,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), 'supino inclinado');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino inclinado com barra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    final exerciseOptions = find.bySemanticsLabel(
      'Opções de Supino inclinado com barra',
    );
    await tester.ensureVisible(exerciseOptions);
    await tester.tap(exerciseOptions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicar'));
    await tester.pumpAndSettle();
    expect(tester.getRect(save), saveBounds);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final record = (await LocalActivitySessionStore(null).load()).single;
    expect(record['activityId'], 'musculacao');
    expect(record['completedSets'], 2);
    expect(record['workout']['exercises'], hasLength(1));
    expect(record['workout']['exercises'][0]['id'], 'supino-incl-barra');
    expect(
      (record['workout']['exercises'][0]['sets'] as List).every(
        (set) => set['completed'] == true,
      ),
      isTrue,
    );
    expect(find.byType(ActivitySavedSessionSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('窄屏可选择运动并取消时间滚轮', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ActivityRegistrationSheet.show(context, initialDay: 1),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Corrida'));
    await tester.pumpAndSettle();
    expect(find.text('MODALIDADE'), findsWidgets);
    await tester.tap(find.text('Caminhada').first);
    await tester.pumpAndSettle();
    expect(find.text('Caminhada'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Começou às'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Começou às'));
    await tester.pumpAndSettle();
    expect(find.byType(AppFrostedModalSheet), findsNWidgets(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('07:15'), findsOneWidget);
    await tester.ensureVisible(find.text('Distância'));
    await tester.tap(find.text('Distância'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Concluído'));
    await tester.pumpAndSettle();
    expect(find.text('0,5 km'), findsOneWidget);
    await tester.ensureVisible(find.text('Duração'));
    await tester.tap(find.text('Duração'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Concluído'));
    await tester.pumpAndSettle();
    final effort = find.byKey(const Key('registration-effort'));
    await tester.scrollUntilVisible(
      effort,
      230,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(effort);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Caminhada'), findsOneWidget);
    final record = (await LocalActivitySessionStore(null).load()).single;
    expect(record['activityId'], 'caminhada');
    expect(record['distanceMeters'], 500);
    expect(record['distanceSource'], 'manual');
    expect(find.byType(ActivitySavedSessionSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('点击登记面板外部关闭且不保存草稿', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActivityRegistrationSheet.show(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityRegistrationSheet), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityRegistrationSheet), findsNothing);
    expect(await LocalActivitySessionStore(null).load(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('嵌套导航下登记日期显示在面板上方并可返回', (tester) async {
    tester.view.physicalSize = const Size(424, 901);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final nestedNavigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          key: nestedNavigator,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => ActivityRegistrationSheet.show(context),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      ),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outro dia'));
    await tester.pumpAndSettle();
    final calendar = find.byKey(const ValueKey('day-calendar-background'));
    expect(calendar, findsOneWidget);
    expect(
      Navigator.of(tester.element(calendar)),
      nestedNavigator.currentState,
    );
    await tester.tap(find.byKey(const ValueKey('day-calendar-date-0')));
    await tester.pumpAndSettle();
    expect(calendar, findsNothing);
    expect(find.byType(ActivityRegistrationSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
