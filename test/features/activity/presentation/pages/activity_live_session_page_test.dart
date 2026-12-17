import 'dart:convert';
import 'package:new_jcvital/features/activity/data/local_workout_store.dart';
import 'package:new_jcvital/features/activity/presentation/models/workout_draft_exercise.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import '../../fixtures/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_live_session_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_effort_scale.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_end_session_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/design_system/design_system.dart';

import '../../exercise_catalog_test_support.dart';

void main() {
  setUp(() {
    installExerciseCatalogTestItems();
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpUntilText(WidgetTester tester, String value) async {
    final finder = find.text(value);
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> flushPendingWork(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'planned strength stops at completion and resumes only after adding an exercise',
    (tester) async {
      final location = ActivityLocationController();
      addTearDown(location.dispose);
      await tester.runAsync(ExerciseCatalogItem.load);
      final exercises = await ExerciseCatalogItem.load();
      final exercise = exercises.firstWhere((item) => item.id == 'supino');
      final plan = LocalWorkoutPlan(
        name: 'Plan',
        exercises: [
          WorkoutDraftExercise.withSets(exercise, [
            WorkoutDraftSet(amount: 8, weight: 30),
          ]),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ActivityLiveSessionPage(
            location: location,
            recordRoute: false,
            activityName: 'Musculação',
            workout: plan,
            activity: ActivityTypeCatalog.findById('musculacao'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 2700));
      await tester.pump(const Duration(milliseconds: 750));
      await tester.tap(find.bySemanticsLabel('Séries').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluir série'));
      await tester.pumpAndSettle();
      ActivityLiveDashboard dashboard() => tester.widget<ActivityLiveDashboard>(
        find.byType(ActivityLiveDashboard),
      );
      expect(dashboard().running, isFalse);
      expect(dashboard().pausedAtCompletion, isTrue);
      expect(find.text('Plan · 1 exercício · 1 série'), findsOneWidget);
      await tester.tap(find.text('Adicionar exercício'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supino inclinado com barra'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar (1)'));
      await tester.pumpAndSettle();
      expect(dashboard().running, isTrue);
      expect(dashboard().pausedAtCompletion, isFalse);
      expect(dashboard().initialCompletedSets, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('倒计时结束后进入本地会话，结束前需要确认', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Corrida',
          activity: ActivityTypeCatalog.findById('corrida'),
        ),
      ),
    );
    expect(find.text('3'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Vai!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text('Sessão local · não salva'), findsOneWidget);
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(find.text('Continuar'), findsOneWidget);
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Encerrar o treino?'), findsOneWidget);
    expect(find.text('Salvar treino'), findsOneWidget);
    final saveButton = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Salvar treino'),
    );
    expect(saveButton.onPressed, isNotNull);
    final scale = find.byType(ActivityEffortScale);
    final rect = tester.getRect(scale);
    await tester.tapAt(Offset(rect.left + rect.width * .75, rect.center.dy));
    await tester.pump();
    expect(find.text('8'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sessão local · não salva'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('保存训练后持久化真实时长与主观努力并显示本地保存结果', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActivityLiveSessionPage(
                    location: location,
                    recordRoute: false,
                    activityName: 'Corrida',
                    activity: ActivityTypeCatalog.findById('corrida'),
                  ),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    await tester.pump(const Duration(milliseconds: 750));
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(ActivityEffortScale));
    await tester.tapAt(Offset(rect.left + rect.width * .75, rect.center.dy));
    await tester.pump();
    await tester.ensureVisible(find.text('Salvar treino'));
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();
    await flushPendingWork(tester);
    await pumpUntilText(tester, 'Treino salvo neste dispositivo');
    expect(find.text('Treino salvo neste dispositivo'), findsOneWidget);
    // 结果弹层展示期间，底层会话必须已经停止计时和记录。
    expect(find.text('Continuar', skipOffstage: false), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().singleWhere(
      (key) => key.startsWith('activity.sessions.v1.'),
    );
    final saved = (jsonDecode(prefs.getString(key)!) as List).single as Map;
    expect(saved['activityName'], 'Corrida');
    expect(saved['effort'], 8);
    expect(saved['durationMilliseconds'], isA<int>());
    expect(saved.containsKey('calories'), isFalse);
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final type in ActivityTypeCatalog.all) {
    final id = type.id;
    testWidgets(
      'restore, confirm and persist $id without counting paused time',
      (tester) async {
        final location = ActivityLocationController();
        addTearDown(location.dispose);
        final manual = id == 'natacao' || id == 'esteira';
        final progress = <String, dynamic>{
          if (manual) 'distanceMeters': 250,
          if (id == 'natacao') ...{
            'kind': 'pool',
            'laps': 10,
            'poolLengthMeters': 25,
          },
          if (id == 'futebol') ...{
            'kind': 'match',
            'stageSplits': [
              {'stage': 1, 'elapsedSeconds': 30},
            ],
          },
        };
        final start = DateTime.now().toUtc().subtract(
          const Duration(minutes: 2),
        );
        final end = start.add(const Duration(seconds: 60));
        await tester.pumpWidget(
          MaterialApp(
            home: ActivityLiveSessionPage(
              location: location,
              recordRoute: false,
              activityName: id,
              activity: type,
              initialSession: {
                'sessionId': 'restore-$id',
                'startedAt': start.toIso8601String(),
                'updatedAt': end.toIso8601String(),
                'elapsedMilliseconds': 60000,
                'activityProgress': progress,
                'segments': [
                  {
                    'index': 0,
                    'startAt': start.toIso8601String(),
                    'endAt': end.toIso8601String(),
                    'startReason': 'start',
                    'endReason': 'pause',
                  },
                ],
              },
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Encerrar'));
        await tester.pumpAndSettle();
        if (manual) expect(find.textContaining('250 m'), findsOneWidget);
        expect(
          find.byType(ActivityEffortScale),
          type.isTraining ? findsOneWidget : findsNothing,
        );
        if (type.isTraining) expect(find.text('MODERADO'), findsOneWidget);
        final save = find.text(type.isTraining ? 'Salvar treino' : 'Salvar');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        await flushPendingWork(tester);
        final prefs = await SharedPreferences.getInstance();
        final key = prefs.getKeys().singleWhere(
          (key) => key.startsWith('activity.sessions.v1.'),
        );
        final saved = (jsonDecode(prefs.getString(key)!) as List).single as Map;
        expect(saved['activityId'], id);
        expect(saved['durationMilliseconds'], 60000);
        if (progress.isNotEmpty) expect(saved['activityProgress'], progress);
        if (manual) {
          expect(saved['distanceMeters'], 250);
          expect(saved['distanceSource'], 'manual');
        }
        expect(saved['isTraining'], type.isTraining);
        expect(saved['effort'], type.isTraining ? 6 : null);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('完成恢复的 GPS 会话时保留路线精度、海拔和速度', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: true,
          activityName: 'Corrida',
          activity: ActivityTypeCatalog.findById('corrida'),
          initialSession: {
            'sessionId': 'recover-gps-session',
            'activityName': 'Corrida',
            'startedAt': '2026-12-07T08:00:00Z',
            'updatedAt': '2026-12-07T08:01:00Z',
            'elapsedMilliseconds': 60000,
            'completedSets': 0,
            'distanceMeters': 120,
            'segments': [
              {
                'index': 0,
                'startAt': '2026-12-07T08:00:00Z',
                'endAt': '2026-12-07T08:01:00Z',
                'startReason': 'start',
                'endReason': 'interruption',
              },
            ],
            'routeSegments': [
              [
                {
                  'latitude': -23.55,
                  'longitude': -46.63,
                  'timestamp': '2026-12-07T08:00:30Z',
                  'accuracyMeters': 4.5,
                  'altitudeMeters': 760.2,
                  'speedMetersPerSecond': 2.4,
                },
              ],
            ],
          },
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(ActivityEffortScale));
    await tester.tapAt(Offset(rect.left + rect.width * .75, rect.center.dy));
    await tester.pump();
    await tester.ensureVisible(find.text('Salvar treino'));
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();
    await flushPendingWork(tester);

    expect(find.text('Treino salvo neste dispositivo'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().singleWhere(
      (key) => key.startsWith('activity.sessions.v1.'),
    );
    final saved = (jsonDecode(prefs.getString(key)!) as List).single as Map;
    final routeSegments = (saved['routeSegments'] as List).cast<List>();
    final routePoint = routeSegments.single.single as Map;
    expect(routePoint['accuracyMeters'], 4.5);
    expect(routePoint['altitudeMeters'], 760.2);
    expect(routePoint['speedMetersPerSecond'], 2.4);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('恢复会话时保留心率样本和来源设备并写入已完成记录', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Corrida',
          activity: ActivityTypeCatalog.findById('corrida'),
          initialSession: {
            'sessionId': 'recover-heart-session',
            'activityName': 'Corrida',
            'startedAt': '2026-12-07T08:00:00Z',
            'updatedAt': '2026-12-07T08:10:00Z',
            'elapsedMilliseconds': 600000,
            'completedSets': 0,
            'segments': [
              {
                'index': 0,
                'startAt': '2026-12-07T08:00:00Z',
                'endAt': '2026-12-07T08:10:00Z',
                'startReason': 'start',
                'endReason': 'interruption',
              },
            ],
            'heartRateSamples': [
              {'measuredAt': '2026-12-07T08:05:00Z', 'bpm': 141},
              {'measuredAt': 'invalid', 'bpm': 500},
            ],
            'heartRateDeviceSerial': 'BYND-RECOVER-1',
          },
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Salvar treino'));
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();
    await flushPendingWork(tester);

    expect(find.text('Treino salvo neste dispositivo'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().singleWhere(
      (key) => key.startsWith('activity.sessions.v1.'),
    );
    final saved = (jsonDecode(prefs.getString(key)!) as List).single as Map;
    expect(saved['heartRateDeviceSerial'], 'BYND-RECOVER-1');
    expect(saved['heartRateSamples'], [
      {'measuredAt': '2026-12-07T08:05:00.000Z', 'bpm': 141},
    ]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('恢复类活动可保存并且不要求主观努力评分', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final end = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
    final start = end.subtract(const Duration(minutes: 2));
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Sauna',
          activity: ActivityTypeCatalog.findById('sauna'),
          initialSession: {
            'sessionId': 'sauna-session',
            'startedAt': start.toIso8601String(),
            'elapsedMilliseconds': 120000,
            'segments': [
              {
                'index': 0,
                'startAt': start.toIso8601String(),
                'endAt': end.toIso8601String(),
                'startReason': 'start',
                'endReason': 'pause',
              },
            ],
          },
        ),
      ),
    );
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Encerrar a sessão?'), findsOneWidget);
    expect(find.text('Tempo'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(ActivityEndSessionSheet),
        matching: find.text('—'),
      ),
      findsNothing,
    );
    expect(find.byType(ActivityEffortScale), findsNothing);
    expect(find.text('Descartar'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    await flushPendingWork(tester);
    await pumpUntilText(tester, 'Registro salvo.');
    expect(find.text('Registro salvo.'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final saved =
        (jsonDecode(prefs.getString('activity.sessions.v1.Z3Vlc3Q6')!) as List)
                .single
            as Map;
    expect(saved['activityId'], 'sauna');
    expect(saved['isTraining'], isFalse);
    expect(saved['clientRequestId'], 'sauna-session');
    expect(saved['durationMilliseconds'], 120000);
    expect(saved['effort'], isNull);
    expect(saved.containsKey('effort'), isFalse);
    expect(saved.containsKey('workout'), isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Sauna 第三页展示真实或不可用状态的心率统计面板', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final start = DateTime.now().toUtc().subtract(const Duration(seconds: 4));
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Sauna',
          activity: ActivityTypeCatalog.findById('sauna'),
          initialSession: {
            'sessionId': 'sauna-live-panel',
            'startedAt': start.toIso8601String(),
            'elapsedMilliseconds': 4000,
            'segments': [],
          },
        ),
      ),
    );
    await tester.pump();
    final pageView = find.byType(PageView).first;
    await tester.drag(pageView, const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.drag(pageView, const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('— bpm'), findsOneWidget);
    expect(find.text('Carga'), findsOneWidget);
    expect(find.text('Calorias'), findsOneWidget);
    expect(find.text('Sessão local · não salva'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('会话保存失败后恢复计时，重试保留恢复后的有效时段', (tester) async {
    SharedPreferences.setMockInitialValues({
      'activity.sessions.v1.Z3Vlc3Q6': '{invalid',
    });
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Corrida',
          activity: ActivityTypeCatalog.findById('corrida'),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    await tester.pump(const Duration(milliseconds: 750));
    await flushPendingWork(tester);
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Salvar treino'));
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível salvar. Tente novamente.'),
      findsOneWidget,
    );
    expect(find.text('Pausar', skipOffstage: false), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    const key = 'activity.sessions.v1.Z3Vlc3Q6';
    await prefs.setString(key, '[]');
    await flushPendingWork(tester);
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();
    await flushPendingWork(tester);
    await pumpUntilText(tester, 'Treino salvo neste dispositivo');
    expect(find.text('Treino salvo neste dispositivo'), findsOneWidget);
    final saved = (jsonDecode(prefs.getString(key)!) as List).single as Map;
    final segments = (saved['segments'] as List).cast<Map>();
    expect(segments, hasLength(2));
    expect(segments.first['endReason'], 'interruption');
    expect(segments.last['startReason'], 'recovery_resume');
    expect(segments.last['endReason'], 'finish');
    final activeMilliseconds = segments.fold<int>(0, (sum, segment) {
      final start = DateTime.parse(segment['startAt'] as String);
      final end = DateTime.parse(segment['endAt'] as String);
      return sum + end.millisecondsSinceEpoch - start.millisecondsSinceEpoch;
    });
    expect(saved['durationMilliseconds'], activeMilliseconds);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('完成的训练组和动作随会话保存', (tester) async {
    await tester.runAsync(ExerciseCatalogItem.load);
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    await tester.pump(const Duration(milliseconds: 750));
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar exercício'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto com barra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('live-current-set')));
    await tester.pumpAndSettle();
    tester
        .widget<AppNumberWheel>(find.byType(AppNumberWheel).first)
        .onChanged(12);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.check).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir série'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Frequência cardíaca').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();
    await flushPendingWork(tester);
    await pumpUntilText(tester, 'Treino salvo neste dispositivo');
    expect(
      find.text('Não foi possível salvar. Tente novamente.'),
      findsNothing,
    );
    expect(find.text('Treino salvo neste dispositivo'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().singleWhere(
      (key) => key.startsWith('activity.sessions.v1.'),
    );
    final saved = (jsonDecode(prefs.getString(key)!) as List).single as Map;
    expect(saved['completedSets'], 1);
    expect(
      ((saved['workout'] as Map)['exercises'] as List).single['id'],
      'supino',
    );
    final exercise =
        ((saved['workout'] as Map)['exercises'] as List).single as Map;
    expect((exercise['sets'] as List).first['amount'], 12);
    expect(find.text('Treino salvo neste dispositivo'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('结束弹层丢弃会话后返回上级页面', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActivityLiveSessionPage(
                    location: location,
                    recordRoute: false,
                    activityName: 'Corrida',
                    activity: ActivityTypeCatalog.findById('corrida'),
                  ),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 750));
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Descartar'));
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    await flushPendingWork(tester);
    expect(find.text('Abrir'), findsOneWidget);
    expect(find.byType(ActivityLiveSessionPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('保存失败时保留弹层并允许重试', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityEndSessionSheet(
            onSave: (effort) async {
              calls++;
              throw StateError('disk failure');
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Salvar treino'));
    await tester.pump();
    expect(
      find.text('Não foi possível salvar. Tente novamente.'),
      findsOneWidget,
    );
    expect(find.text('Encerrar o treino?'), findsOneWidget);
    await tester.tap(find.text('Salvar treino'));
    await tester.pump();
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('定位未就绪时倒计时结束正常计时，不生成虚假轨迹', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: true,
          activityName: 'Corrida',
          activity: ActivityTypeCatalog.findById('corrida'),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    expect(find.text('Vai!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('live-heart-dial')), findsOneWidget);
    expect(find.text('Sessão local · não salva'), findsNothing);
    expect(location.route, isEmpty);
    expect(location.distanceMeters, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('切到后台时会话继续计时，回前台无需恢复', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Corrida',
          activity: ActivityTypeCatalog.findById('corrida'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 750));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('Pausado em segundo plano · toque em Continuar'),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
