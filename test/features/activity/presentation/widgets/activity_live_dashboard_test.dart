import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../application/activity_location_controller_test.dart'
    show FakeLocationSource, point;
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/data/local_workout_store.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/models/workout_draft_exercise.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';

void main() {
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
    final catalog = await ExerciseCatalogItem.load();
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
    expect(find.text('Sessão local · não salva'), findsOneWidget);
    await tester.tap(find.text('Ver exercícios'));
    await tester.pumpAndSettle();
    expect(find.text(second.name), findsWidgets);
    Navigator.of(tester.element(find.text(second.name).last)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir série'));
    await tester.pumpAndSettle();
    expect(find.text(second.name), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('240 kg'), findsOneWidget);
    expect(plan.exercises.first.sets.single.amount, 8);
    await tester.tap(find.text('Concluir série'));
    await tester.pumpAndSettle();
    expect(find.text('TREINO CONCLUÍDO'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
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
    await tester.tap(find.byTooltip('Adicionar exercício'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supino reto com barra').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    expect(find.text('1/6'), findsOneWidget);
    expect(find.text('Sessão local · não salva'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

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
    expect(find.text('Sessão local · não salva'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('小屏大字体下力量训练页可滚动且不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    final catalog = await ExerciseCatalogItem.load();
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
    final gauge = tester.getRect(
      find.byKey(const ValueKey('preparation-heart-rate')),
    );
    final load = tester.getRect(find.text('Carga'));
    final time = tester.getRect(find.text('Tempo'));
    final end = tester.getRect(find.text('Encerrar'));
    final pause = tester.getRect(find.text('Pausar'));
    expect(header.dx, closeTo(195, 1));
    expect(gauge.width, greaterThan(300));
    expect(load.top, greaterThan(gauge.top));
    expect(time.top, closeTo(load.top, 1));
    expect(end.center.dx, lessThan(pause.center.dx));
    expect(find.text('Sessão local · não salva'), findsOneWidget);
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
    expect(find.text('Histórico cardíaco indisponível'), findsOneWidget);
    await tester.ensureVisible(find.text('de treino'));
    expect(find.text('com este treino'), findsOneWidget);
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
