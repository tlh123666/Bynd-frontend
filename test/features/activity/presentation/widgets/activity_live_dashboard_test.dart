import 'package:new_jcvital/features/activity/data/training_goal.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_workout_heart_rate_sample.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_session_metrics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/components/app_number_wheel.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/workout_set_picker_sheet.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../application/activity_location_controller_test.dart'
    show FakeLocationSource, point;
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/data/local_workout_store.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/models/workout_draft_exercise.dart';
import '../../fixtures/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';

import '../../exercise_catalog_test_support.dart';

void main() {
  setUp(installExerciseCatalogTestItems);
  testWidgets('account zones use exact lower bounds and stop at pauses', (
    tester,
  ) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final now = DateTime.utc(2026, 1, 1, 1);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Run',
          activity: ActivityTypeCatalog.all.first,
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 40),
          running: true,
          pausedInBackground: false,
          clock: () => now,
          maxHeartRate: 190,
          zoneMinimums: const [0, 103, 124, 146, 165],
          periodEnds: [now.subtract(const Duration(seconds: 19))],
          heartRateSamples: [
            ActivityWorkoutHeartRateSample(
              measuredAt: now.subtract(const Duration(seconds: 21)),
              bpm: 101,
            ),
            ActivityWorkoutHeartRateSample(
              measuredAt: now.subtract(const Duration(seconds: 3)),
              bpm: 146,
            ),
          ],
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.pump();
    expect(find.text('ZONA 4'), findsOneWidget);
    expect(find.text('0:02'), findsOneWidget);
    expect(find.text('0:03'), findsOneWidget);
    expect(find.text('0:00'), findsNWidgets(3));
  });

  testWidgets('all 140 sports use the same live dial and load trace', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(384, 710);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    expect(ActivityTypeCatalog.all.map((a) => a.id).toSet(), hasLength(140));
    for (final activity in ActivityTypeCatalog.all) {
      final now = tester.binding.clock.now();
      await tester.pumpWidget(
        MaterialApp(
          home: ActivityLiveDashboard(
            key: ValueKey(activity.id),
            activityName: activity.id,
            activity: activity,
            location: location,
            recordRoute: activity.hasRouteToggle,
            elapsed: const Duration(seconds: 7),
            running: true,
            pausedInBackground: false,
            clock: () => now,
            maxHeartRate: 186,
            heartRateSamples: [
              ActivityWorkoutHeartRateSample(
                measuredAt: now.subtract(const Duration(seconds: 6)),
                bpm: 74,
              ),
              ActivityWorkoutHeartRateSample(
                measuredAt: now.subtract(const Duration(seconds: 1)),
                bpm: 75,
              ),
            ],
            onFinish: () {},
            onPause: () {},
          ),
        ),
      );
      await tester.pump();
      expect(find.text('ZONA 0'), findsOneWidget, reason: activity.id);
      expect(find.text('0:06'), findsOneWidget, reason: activity.id);
      expect(find.text('0:00'), findsNWidgets(5), reason: activity.id);
      expect(find.text('Sessão local · não salva'), findsNothing);
      expect(find.byKey(const ValueKey('live-heart-dial')), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('Calorias')).dy,
        lessThan(tester.getTopLeft(find.text('Pausar')).dy),
        reason: activity.id,
      );
      await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('heart-chart-trace')),
        findsOneWidget,
        reason: activity.id,
      );
      expect(tester.takeException(), isNull, reason: activity.id);
    }
    await tester.pumpWidget(const SizedBox());
  });

  for (final id in ['corrida', 'ciclismo']) {
    testWidgets('$id live heart, load and map share samples', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final location = ActivityLocationController();
      addTearDown(location.dispose);
      final now = tester.binding.clock.now();
      await tester.pumpWidget(
        MaterialApp(
          home: ActivityLiveDashboard(
            activityName: id,
            activity: ActivityTypeCatalog.findById(id),
            location: location,
            recordRoute: true,
            elapsed: const Duration(seconds: 10),
            running: true,
            pausedInBackground: false,
            initialActivityProgress: const {'targetLoad': 24},
            plan: const TrainingGoal(
              suggested: 24,
              current: 28,
              low: 35,
              high: 55,
              recovery: 80,
            ),
            clock: tester.binding.clock.now,
            maxHeartRate: 186,
            heartRateSamples: [
              ActivityWorkoutHeartRateSample(
                measuredAt: now.subtract(const Duration(seconds: 6)),
                bpm: 75,
              ),
              ActivityWorkoutHeartRateSample(
                measuredAt: now.subtract(const Duration(seconds: 1)),
                bpm: 100,
              ),
            ],
            onFinish: () {},
            onPause: () {},
          ),
        ),
      );
      expect(find.text('ZONA 1'), findsOneWidget);
      expect(find.byKey(const ValueKey('live-heart-dial')), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('heart-chart-trace')), findsOneWidget);
      expect(find.textContaining('de 24'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Mapa').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Zona 1'), findsWidgets);
      await tester.pump(const Duration(seconds: 12));
      await tester.tap(find.bySemanticsLabel('Frequência cardíaca').last);
      await tester.pumpAndSettle();
      expect(find.text('ZONA 1'), findsNothing);
      expect(find.byKey(const ValueKey('live-heart-dial')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final (id, tab, button, splitKey) in [
    ('natacao', 'Piscina', 'Registrar volta', 'lapSplits'),
    ('triatlo', 'Etapa', 'Concluir etapa e avançar', 'stageSplits'),
  ]) {
    testWidgets(
      '$id records only positive active splits and preserves target',
      (tester) async {
        tester.view.physicalSize = const Size(375, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final location = ActivityLocationController();
        addTearDown(location.dispose);
        var changes = 0;
        Map<String, Object?> progress = {};
        Future<void> render(int seconds, bool running) async {
          await tester.pumpWidget(
            MaterialApp(
              home: ActivityLiveDashboard(
                activityName: id,
                activity: ActivityTypeCatalog.findById(id),
                location: location,
                recordRoute: false,
                elapsed: Duration(seconds: seconds),
                running: running,
                pausedInBackground: false,
                onFinish: () {},
                onPause: () {},
                initialActivityProgress: const {'targetLoad': 33},
                onActivityProgressChanged: (value) {
                  changes++;
                  progress = value;
                },
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await render(30, true);
        await tester.tap(find.bySemanticsLabel(tab).last);
        await tester.pumpAndSettle();
        Future<void> mark() async {
          await tester.ensureVisible(find.text(button));
          await tester.pumpAndSettle();
          await tester.tap(find.text(button));
          await tester.pumpAndSettle();
        }

        await mark();
        await mark();
        expect(changes, 1);
        await render(50, false);
        await mark();
        expect(changes, 1);
        await render(50, true);
        await mark();
        expect(changes, 2);
        expect(progress['targetLoad'], 33);
        expect(
          ((progress[splitKey] as List).last as Map)['durationSeconds'],
          20,
        );
        if (id == 'natacao') expect(progress['distanceMeters'], 50);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  Future<List<ExerciseCatalogItem>> loadExerciseCatalog(
    WidgetTester tester,
  ) async {
    await tester.runAsync(ExerciseCatalogItem.load);
    return ExerciseCatalogItem.load();
  }

  testWidgets('共享页面展示缺失数据，拳击使用标记清楚的回合演示', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Boxe fitness',
          activity: ActivityTypeCatalog.findById('box-fitness'),
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 12),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    expect(find.text('Frequência cardíaca indisponível'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
    await tester.pumpAndSettle();
    expect(find.text('Carga da atividade indisponível'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Rounds').last);
    await tester.pumpAndSettle();
    expect(find.text('Round 1'), findsOneWidget);
    expect(
      find.text('Demonstração · os tempos são ilustrativos'),
      findsOneWidget,
    );
    expect(find.text('Encerrar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('力量计划在第三屏显示并仅按用户操作记录组数', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final catalog = await loadExerciseCatalog(tester);
    final first = catalog.firstWhere(
      (item) => item.unit == 'reps' && !item.bodyweight,
    );
    final second = catalog.firstWhere(
      (item) => item.id != first.id && item.unit == 'reps',
    );
    final plan = LocalWorkoutPlan(
      name: 'Local',
      exercises: [
        WorkoutDraftExercise.withSets(first, [
          WorkoutDraftSet(amount: 8, weight: 30),
        ]),
        WorkoutDraftExercise.withSets(second, [
          WorkoutDraftSet(amount: 12, weight: 0),
        ]),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          workout: plan,
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 8),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    expect(find.text(first.name), findsOneWidget);
    expect(find.text('0/2'), findsOneWidget);
    expect(find.textContaining('1 × 12'), findsOneWidget);
    expect(find.text('Sessão local · não salva'), findsNothing);
    await tester.tap(find.text('Ver exercícios'));
    await tester.pumpAndSettle();
    expect(find.text(second.name), findsWidgets);
    Navigator.of(tester.element(find.text(second.name).last)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir série'));
    await tester.pump();
    expect(find.text(second.name), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('240 kg'), findsOneWidget);
    expect(plan.exercises.first.sets.single.amount, 8);
    expect(find.text('01:30'), findsOneWidget);
    expect(find.text('Concluir série'), findsNothing);
    await tester.tap(find.text('+15 s'));
    await tester.pump();
    expect(find.text('01:45'), findsOneWidget);
    await tester.tap(find.text('Pular descanso'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Concluir série'));
    await tester.pumpAndSettle();
    expect(find.text('TREINO CONCLUÍDO'), findsOneWidget);
    expect(find.text('Salvar o treino?'), findsOneWidget);
    expect(find.text('Local · 2 exercícios · 2 séries'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('实时训练组滚轮更新会话副本并保留模板', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final catalog = await loadExerciseCatalog(tester);
    final exercise = catalog.firstWhere(
      (item) => item.unit == 'reps' && !item.bodyweight,
    );
    final plan = LocalWorkoutPlan(
      name: 'Local',
      exercises: [
        WorkoutDraftExercise.withSets(exercise, [
          WorkoutDraftSet(amount: 8, weight: 30),
          WorkoutDraftSet(amount: 10, weight: 10),
        ]),
      ],
    );
    LocalWorkoutPlan? snapshot;
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          workout: plan,
          location: location,
          recordRoute: false,
          elapsed: Duration.zero,
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
          onTrainingChanged: (value, _) => snapshot = value,
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('live-current-set')));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutSetPickerSheet), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    final wheels = find.byType(AppNumberWheel);
    expect(wheels, findsNWidgets(2));
    await tester.drag(wheels.first, const Offset(0, -40));
    await tester.pumpAndSettle();
    expect(snapshot!.exercises.first.sets.first.amount, greaterThan(8));
    tester.widget<AppNumberWheel>(wheels.first).onChanged(12);
    tester.widget<AppNumberWheel>(wheels.last).onChanged(35);
    await tester.pump();
    expect(snapshot!.exercises.first.sets.first.amount, 12);
    expect(snapshot!.exercises.first.sets.first.weight, 35);
    expect(snapshot!.exercises.first.sets.first.completed, isFalse);
    expect(snapshot!.exercises.first.sets.last.completed, isFalse);
    expect(plan.exercises.first.sets.first.amount, 8);
    expect(plan.exercises.first.sets.first.weight, 30);
    await tester.tap(find.byIcon(Icons.check).last);
    await tester.pumpAndSettle();
    expect(find.text('12 × 35 kg'), findsOneWidget);
    await tester.tap(find.text('Concluir série'));
    await tester.pump();
    expect(find.text('420 kg'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(snapshot!.exercises.first.sets.first.completed, isTrue);
    expect(snapshot!.copy().exercises.first.sets.first.completed, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('自由力量训练由用户选择动作后进入组数页面', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 8),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    expect(find.text('TREINO LIVRE'), findsOneWidget);
    expect(find.text('Qual exercício agora?'), findsOneWidget);
    await tester.tap(find.text('Adicionar exercício'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto com barra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Supino reto com barra'), findsOneWidget);
    expect(find.text('0/3'), findsOneWidget);
    await tester.tap(find.text('Concluir série'));
    await tester.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);
    await tester.tap(find.text('Pular descanso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver exercícios'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar exercício').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto com barra').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    expect(find.text('1/6'), findsOneWidget);
    expect(find.text('Sessão local · não salva'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('自由训练完成所有组后保留累计数据并允许追加动作', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          location: location,
          recordRoute: false,
          elapsed: Duration.zero,
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar exercício'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto com barra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Concluir série'));
      await tester.pump(const Duration(milliseconds: 400));
      if (i < 2) {
        await tester.tap(find.text('Pular descanso'));
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('Qual exercício agora?'), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('300 kg'), findsOneWidget);
    expect(find.text('Adicionar exercício'), findsOneWidget);
    expect(find.text('Sessão local · não salva'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    expect(find.text('3/3'), findsOneWidget);
    await tester.tap(find.text('Adicionar exercício'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino inclinado com barra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Supino inclinado com barra'), findsOneWidget);
    expect(find.text('3/6'), findsOneWidget);
    expect(find.text('300 kg'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('网页添加三个动作后展示首个动作及全部组数', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          location: location,
          recordRoute: false,
          elapsed: Duration.zero,
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar exercício'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto com barra'));
    await tester.tap(find.text('Supino inclinado com barra'));
    await tester.tap(find.text('Supino declinado com barra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (3)'));
    await tester.pumpAndSettle();
    expect(find.text('Supino reto com barra'), findsOneWidget);
    expect(find.text('0/9'), findsOneWidget);
    expect(find.textContaining('Supino inclinado com barra'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('计时动作使用 45 秒组间休息', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final catalog = await loadExerciseCatalog(tester);
    final exercise = catalog.firstWhere((item) => item.unit == 'seg');
    final plan = LocalWorkoutPlan(
      name: 'Local',
      exercises: [
        WorkoutDraftExercise.withSets(exercise, [
          WorkoutDraftSet(amount: 30, weight: 0),
          WorkoutDraftSet(amount: 30, weight: 0),
        ]),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          workout: plan,
          location: location,
          recordRoute: false,
          elapsed: Duration.zero,
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir série'));
    await tester.pump();
    expect(find.text('00:45'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('组间休息使用会话时钟并在暂停、切页后保持', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final catalog = await loadExerciseCatalog(tester);
    final exercise = catalog.firstWhere((item) => item.unit == 'reps');
    final plan = LocalWorkoutPlan(
      name: 'Local',
      exercises: [
        WorkoutDraftExercise.withSets(exercise, [
          WorkoutDraftSet(amount: 10, weight: 10),
          WorkoutDraftSet(amount: 10, weight: 10),
        ]),
      ],
    );
    var elapsed = Duration.zero;
    var running = true;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return ActivityLiveDashboard(
              activityName: 'Musculação',
              activity: ActivityTypeCatalog.findById('musculacao'),
              workout: plan,
              location: location,
              recordRoute: false,
              elapsed: elapsed,
              running: running,
              pausedInBackground: false,
              onFinish: () {},
              onPause: () => setState(() => running = !running),
            );
          },
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir série'));
    await tester.pump();
    expect(find.text('01:30'), findsOneWidget);
    update(() => elapsed = const Duration(seconds: 30));
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    expect(find.text('01:00'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    update(() => elapsed = const Duration(seconds: 90));
    await tester.pump();
    expect(find.text('DESCANSO'), findsNothing);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Concluir série'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (id, tab) in [('musculacao', 'Séries'), ('ciclismo', 'Mapa')]) {
    testWidgets('$id 滑到第三屏后仍使用会话心率', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final now = DateTime.utc(2026, 1, 1);
      final location = ActivityLocationController();
      addTearDown(location.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: ActivityLiveDashboard(
            activityName: id,
            clock: () => now,
            activity: ActivityTypeCatalog.findById(id),
            location: location,
            recordRoute: id == 'ciclismo',
            elapsed: const Duration(minutes: 5),
            running: true,
            pausedInBackground: false,
            onPause: () {},
            onFinish: () {},
            heartRateSamples: [
              ActivityWorkoutHeartRateSample(
                measuredAt: now.subtract(const Duration(seconds: 12)),
                bpm: 122,
              ),
              ActivityWorkoutHeartRateSample(
                measuredAt: now.subtract(const Duration(seconds: 2)),
                bpm: 134,
              ),
            ],
          ),
        ),
      );
      final context = tester.element(find.byType(ActivityLiveDashboard));
      expect(
        routeRate(context, 'ciclismo', const Duration(minutes: 5), 1000).$2,
        endsWith('km/h'),
      );
      expect(
        routeRate(context, 'corrida', const Duration(minutes: 5), 1000).$2,
        '5:00 /km',
      );
      await tester.drag(find.byType(PageView).first, const Offset(-320, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView).first, const Offset(-320, 0));
      await tester.pumpAndSettle();
      if (id == 'ciclismo') {
        expect(find.text('134'), findsOneWidget);
        expect(find.text('bpm'), findsOneWidget);
      } else {
        expect(find.text('134 bpm'), findsOneWidget);
      }
      // (122 × 10 seconds + 134 × 2 seconds) / 12.
      expect(find.textContaining('124'), findsOneWidget);
      expect(find.text('— bpm'), findsNothing);
      expect(find.bySemanticsLabel(tab), findsWidgets);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('自由训练面板可收起、展开并在暂停和切页后保留', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    var running = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => ActivityLiveDashboard(
            activityName: 'Musculação',
            activity: ActivityTypeCatalog.findById('musculacao'),
            location: location,
            recordRoute: false,
            elapsed: const Duration(seconds: 8),
            running: running,
            pausedInBackground: false,
            onFinish: () {},
            onPause: () => setState(() => running = !running),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('training-summary')), findsOneWidget);
    expect(find.text('0/0'), findsOneWidget);
    expect(find.text('— bpm'), findsOneWidget);
    final handle = find.byKey(const ValueKey('training-panel-handle'));
    final initialTop = tester.getTopLeft(handle).dy;
    await tester.drag(handle, const Offset(0, 160));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle).dy, greaterThan(initialTop));
    expect(find.text('Adicionar exercício'), findsOneWidget);
    await tester.drag(handle, const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle).dy, closeTo(initialTop, 1));
    await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.byKey(const ValueKey('training-summary')), findsOneWidget);
    expect(find.text('Sessão local · não salva'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('小屏大字体下力量训练页可滚动且不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final catalog = await loadExerciseCatalog(tester);
    final plan = LocalWorkoutPlan(
      name: 'Local',
      exercises: [WorkoutDraftExercise(catalog.first)],
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          workout: plan,
          location: location,
          recordRoute: false,
          elapsed: Duration.zero,
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Séries').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('实时心率页居中布局并保留真实缺失状态', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 8),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    final header = tester.getCenter(find.text('Musculação'));
    final gauge = tester.getRect(find.byKey(const ValueKey('live-heart-dial')));
    final load = tester.getRect(find.text('Carga'));
    final time = tester.getRect(find.text('Tempo'));
    final end = tester.getRect(find.text('Encerrar'));
    final pause = tester.getRect(find.text('Pausar'));
    expect(header.dx, closeTo(195, 1));
    expect(gauge.width, greaterThan(300));
    expect(find.text('0:00'), findsNothing);
    for (var zone = 0; zone < 6; zone++) {
      expect(find.text('$zone'), findsOneWidget);
    }
    expect(load.top, greaterThan(gauge.top));
    expect(time.top, closeTo(load.top, 1));
    expect(end.center.dx, lessThan(pause.center.dx));
    expect(find.text('Sessão local · não salva'), findsNothing);
    expect(
      find.text('Pausado em segundo plano · toque em Continuar'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('负荷页显示真实缺失状态与双层统计，小屏可滚动', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ActivityLiveDashboard(
          activityName: 'Musculação',
          activity: ActivityTypeCatalog.findById('musculacao'),
          location: location,
          recordRoute: false,
          elapsed: const Duration(minutes: 1, seconds: 23),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
    await tester.pumpAndSettle();
    expect(find.text('Carga da atividade indisponível'), findsOneWidget);
    expect(find.text('Tendência de carga indisponível.'), findsNothing);
    await tester.ensureVisible(find.text('de treino'));
    expect(find.text('com este treino'), findsNothing);
    expect(find.text('Carga do dia'), findsOneWidget);
    expect(find.text('Alvo indisponível'), findsOneWidget);
    expect(find.text('01:23'), findsOneWidget);
    expect(find.byKey(const ValueKey('heart-chart-trace')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('GPS 运动第三屏显示地图，关闭轨迹则显示概览', (tester) async {
    final source = FakeLocationSource();
    final location = ActivityLocationController(source: source);
    await location.enable();
    source.stream.add(point(0, 0, timestamp: DateTime.now().toUtc()));
    final activity = ActivityTypeCatalog.findById('corrida');
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Corrida',
          activity: activity,
          location: location,
          recordRoute: true,
          elapsed: const Duration(seconds: 8),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Mapa').last);
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          key: const ValueKey('without-route'),
          activityName: 'Corrida',
          activity: activity,
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 8),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Visão geral').last);
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsNothing);
    await tester.pumpWidget(const SizedBox());
    location.dispose();
    await source.stream.close();
  });

  testWidgets('跑步地图覆盖页面并在切页及暂停后保留实例', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = FakeLocationSource();
    final location = ActivityLocationController(source: source);
    await location.enable();
    source.stream.add(point(0, 0, timestamp: DateTime.now().toUtc()));
    var pauses = 0;
    Widget dashboard(bool running) => MaterialApp(
      home: ActivityLiveDashboard(
        activityName: 'Corrida',
        activity: ActivityTypeCatalog.findById('corrida'),
        location: location,
        recordRoute: true,
        elapsed: const Duration(seconds: 47),
        running: running,
        pausedInBackground: false,
        onFinish: () {},
        onPause: () => pauses++,
      ),
    );
    await tester.pumpWidget(dashboard(true));
    await tester.tap(find.bySemanticsLabel('Mapa').last);
    await tester.pumpAndSettle();
    final map = find.byType(FlutterMap);
    expect(tester.getSize(map).height, 600);
    final mapState = tester.state(map);
    expect(find.text('00:47'), findsOneWidget);
    final handle = find.byKey(const ValueKey('map-panel-handle'));
    final top = tester.getTopLeft(handle).dy;
    final timer = tester.getCenter(find.text('00:47')).dy;
    await tester.drag(handle, const Offset(0, 110));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle).dy, greaterThan(top + 80));
    expect(tester.getCenter(find.text('00:47')).dy, greaterThan(timer + 80));
    expect(find.text('Distância'), findsNothing);
    expect(find.text('Encerrar').hitTestable(), findsOneWidget);
    expect(tester.state(map), same(mapState));
    await tester.drag(handle, const Offset(0, -110));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle).dy, closeTo(top, 1));
    expect(find.text('Distância'), findsOneWidget);
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(find.text('Distância'), findsNothing);
    await tester.tap(find.text('Pausar'));
    expect(pauses, 1);
    await tester.pumpWidget(dashboard(false));
    await tester.pumpAndSettle();
    expect(find.text('Distância'), findsNothing);
    expect(find.text('Continuar'), findsOneWidget);
    expect(tester.state(map), same(mapState));
    await tester.tap(find.bySemanticsLabel('Frequência cardíaca').last);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Mapa').last);
    await tester.pumpAndSettle();
    expect(tester.state(map), same(mapState));
    expect(find.text('Distância'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    location.dispose();
    await source.stream.close();
  });

  testWidgets('跑步页在小屏大字体和定位不可用时不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ActivityLiveDashboard(
          activityName: 'Corrida',
          activity: ActivityTypeCatalog.findById('corrida'),
          location: location,
          recordRoute: true,
          elapsed: Duration.zero,
          running: false,
          pausedInBackground: true,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Mapa').last);
    await tester.pumpAndSettle();
    expect(find.text('Continuar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('小屏大字体下第三屏不发生布局异常', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ActivityLiveDashboard(
          activityName: 'Boxe fitness',
          activity: ActivityTypeCatalog.findById('box-fitness'),
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 12),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Rounds').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('回合与休息边界展示正确的时间和时长', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    Widget dashboard(int seconds) => MaterialApp(
      home: ActivityLiveDashboard(
        activityName: 'Boxe fitness',
        activity: ActivityTypeCatalog.findById('box-fitness'),
        location: location,
        recordRoute: false,
        elapsed: Duration(seconds: seconds),
        running: true,
        pausedInBackground: false,
        onFinish: () {},
        onPause: () {},
      ),
    );
    await tester.pumpWidget(dashboard(179));
    await tester.tap(find.bySemanticsLabel('Rounds').last);
    await tester.pumpAndSettle();
    expect(find.text('Round 1'), findsOneWidget);
    expect(find.text('Boxe fitness · 3 min'), findsOneWidget);
    await tester.pumpWidget(dashboard(180));
    await tester.pump();
    expect(find.text('Descanso'), findsOneWidget);
    expect(find.text('Boxe fitness · 1 min'), findsOneWidget);
    await tester.pumpWidget(dashboard(240));
    await tester.pump();
    expect(find.text('Round 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
