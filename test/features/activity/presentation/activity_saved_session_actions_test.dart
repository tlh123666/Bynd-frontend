import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/data/local_workout_store.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_frosted_sheet_header.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_edit_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_effort_scale.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/exercise_selection_sheet.dart';

import '../exercise_catalog_test_support.dart';

void main() {
  setUp(installExerciseCatalogTestItems);
  testWidgets('仅修改主观强度时保留原始秒和毫秒', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, Object?>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await ActivityEditSheet.show(
                context,
                session: const {
                  'activityId': 'corrida',
                  'startedAt': '2026-01-01T10:00:23.123Z',
                  'durationMilliseconds': 44567,
                },
                onSave: (_) async {},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final scale = find.byType(ActivityEffortScale);
    await tester.ensureVisible(scale);
    final bounds = tester.getRect(scale);
    await tester.tapAt(
      Offset(bounds.left + bounds.width * .55, bounds.center.dy),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(result!['startedAt'], '2026-01-01T10:00:23.123Z');
    expect(result!['durationMilliseconds'], 44567);
  });
  testWidgets('所有力量项目显示五项菜单并持久化编辑、模板和删除', (tester) async {
    for (final id in [
      'musculacao',
      'crossfit',
      'calistenia',
      'powerlifting',
      'funcional',
      'f45',
      'kettlebell',
      'trx',
      'strongman',
    ]) {
      debugPrint('strength actions $id');
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(ExerciseCatalogItem.load);
      final catalog = await ExerciseCatalogItem.load();
      final exercise = catalog.first;
      final additionalExercise = catalog[1];
      final rawSession = <String, dynamic>{
        'activityId': id,
        'activityName': id,
        'startedAt': '2026-12-01T10:00:00Z',
        'endedAt': '2026-12-01T10:05:00Z',
        'durationMilliseconds': 300000,
        'completedSets': 1,
        'workout': {
          'name': 'Treino real',
          'exercises': [
            {
              'id': exercise.id,
              'sets': [
                {'amount': 10, 'weight': 5},
              ],
            },
          ],
        },
      };
      final store = LocalActivitySessionStore(null);
      final session = await store.save(rawSession);
      tester.view.physicalSize = const Size(400, 840);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    ActivitySavedSessionSheet.show(context, session),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Opções'));
      await tester.pumpAndSettle();
      for (final label in [
        'Compartilhar',
        'Editar horário e duração',
        'Editar exercícios',
        'Salvar como treino',
        'Apagar atividade',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(find.text('Editar exercícios'));
      await tester.pumpAndSettle();
      expect(find.text('Começar'), findsNothing);
      expect(find.text(exercise.name), findsWidgets);
      await tester.ensureVisible(find.text('Adicionar exercício'));
      await tester.tap(find.text('Adicionar exercício'));
      await tester.pumpAndSettle();
      final extraInPicker = find.descendant(
        of: find.byType(ExerciseSelectionSheet),
        matching: find.text(additionalExercise.name),
      );
      await tester.ensureVisible(extraInPicker);
      await tester.tap(extraInPicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar (2)'));
      await tester.pumpAndSettle();
      expect(
        ((await store.load()).single['workout'] as Map)['exercises'],
        hasLength(1),
      );
      await tester.tap(find.text('Salvar').last);
      await tester.pumpAndSettle();
      final afterSelection = (await store.load()).single;
      expect((afterSelection['workout'] as Map)['exercises'], hasLength(2));
      expect(afterSelection['completedSets'], 1);
      await tester.tap(find.bySemanticsLabel('Opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar horário e duração'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Começou às'));
      await tester.tap(find.text('Começou às'));
      await tester.pumpAndSettle();
      final hourWheel = tester.widget<CupertinoPicker>(
        find.byType(CupertinoPicker).first,
      );
      final minuteWheel = tester.widget<CupertinoPicker>(
        find.byType(CupertinoPicker).last,
      );
      hourWheel.scrollController!.jumpToItem(11);
      minuteWheel.scrollController!.jumpToItem(20);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check).last);
      await tester.pumpAndSettle();
      final durationField = find.descendant(
        of: find.byType(ActivityEditSheet),
        matching: find.text('Duração'),
      );
      await tester.ensureVisible(durationField);
      await tester.tap(durationField);
      await tester.pumpAndSettle();
      tester
          .widget<CupertinoPicker>(find.byType(CupertinoPicker).last)
          .scrollController!
          .jumpToItem(12);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar').last);
      await tester.pumpAndSettle();
      final updated = (await store.load()).single;
      expect(updated['durationMilliseconds'], 720000);
      expect(DateTime.parse(updated['startedAt'] as String).toLocal().hour, 11);
      expect(
        DateTime.parse(updated['startedAt'] as String).toLocal().minute,
        20,
      );
      await tester.tap(find.bySemanticsLabel('Opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar como treino'));
      await tester.pumpAndSettle();
      final plans = await LocalWorkoutStore(null).load();
      expect(plans.single.exercises.first.exercise.id, exercise.id);
      expect(plans.single.exercises.first.sets.single.amount, 10);
      expect(plans.single.exercises.last.exercise.id, additionalExercise.id);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar como treino'));
      await tester.pumpAndSettle();
      expect(find.text('Já existe um treino com este nome.'), findsOneWidget);
      await tester.tap(find.text('Substituir'));
      await tester.pumpAndSettle();
      expect((await LocalWorkoutStore(null).load()).single.id, plans.single.id);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar como treino'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Criar outro'));
      await tester.pumpAndSettle();
      expect(
        (await LocalWorkoutStore(null).load()).map((p) => p.name).toSet(),
        {'Treino real', 'Treino real (2)'},
      );
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apagar atividade'));
      await tester.pumpAndSettle();
      expect(find.text('Apagar atividade?'), findsOneWidget);
      expect(find.textContaining('$id de '), findsOneWidget);
      // 关闭确认叶片不能删数据；再次打开后确认才持久化删除。
      final confirmationHeader = find.ancestor(
        of: find.text('Apagar atividade?'),
        matching: find.byType(ActivityFrostedSheetHeader),
      );
      await tester.tap(
        find.descendant(
          of: confirmationHeader,
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
      expect(await store.load(), hasLength(1));
      await tester.tap(find.bySemanticsLabel('Opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apagar atividade'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apagar'));
      await tester.pumpAndSettle();
      expect(await store.load(), isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
  testWidgets('跑步记录不显示力量训练专属菜单', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityId': 'corrida',
              'activityName': 'Corrida',
              'durationMilliseconds': 1000,
            },
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Opções'));
    await tester.pumpAndSettle();
    expect(find.text('Compartilhar'), findsOneWidget);
    expect(find.text('Editar horário e duração'), findsOneWidget);
    expect(find.text('Apagar atividade'), findsOneWidget);
    expect(find.text('Editar exercícios'), findsNothing);
    expect(find.text('Adicionar exercícios'), findsNothing);
    expect(find.text('Salvar como treino'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('编辑抽稀过的轨迹前先换回全量，避免回写时降级', (tester) async {
    // 详情页首屏拿的是服务端抽稀副本（routeSampled=true）。编辑器一旦把这份
    // 副本当成原始轨迹保存，几千个点就会被写成几百个，所以打开编辑器之前
    // 必须先用 routeLoader 换回全量。
    var loads = 0;
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActivitySavedSessionSheet.show(
                context,
                _sampledRouteSession(),
                routeLoader: () async {
                  loads++;
                  return [
                    [
                      for (var index = 0; index < 3; index++)
                        {
                          'timestamp': '2026-12-01T10:0$index:00Z',
                          'latitude': -23.55 + index / 1000,
                          'longitude': -46.63,
                          'speedMetersPerSecond': 2.4,
                        },
                    ],
                  ];
                },
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar horário e duração'));
    await tester.pumpAndSettle();
    expect(loads, 1);
    expect(find.byType(ActivityEditSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('全量轨迹拉不回来时拒绝进入编辑器', (tester) async {
    // 宁可让用户重试，也不能带着抽稀点进编辑器——那等于用一次保存换取
    // 不可逆的数据降级。
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActivitySavedSessionSheet.show(
                context,
                _sampledRouteSession(),
                routeLoader: () async => throw StateError('offline'),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar horário e duração'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityEditSheet), findsNothing);
    expect(
      find.text('Não foi possível salvar. Tente novamente.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('详情显示这次训练的负荷与强度', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: const {
              'activityId': 'corrida',
              'activityName': 'Corrida',
              'startedAt': '2026-12-01T10:00:00Z',
              'endedAt': '2026-12-01T10:45:00Z',
              'durationMilliseconds': 2700000,
              'remoteOnly': true,
              'load': 245,
              'effort': 7,
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Carga da atividade'), findsOneWidget);
    expect(find.text('245'), findsOneWidget);
    expect(find.text('Esforço'), findsOneWidget);
    expect(find.text('7 / 10'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('没有强度也没有负荷时不留一行空的指标', (tester) async {
    // 旧记录两个值都缺。留一行 "Carga da atividade — / Esforço —" 只会让用户
    // 以为数据坏了，设计稿里这种情况整行不出现。
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: const {
              'activityId': 'corrida',
              'activityName': 'Corrida',
              'startedAt': '2026-12-01T10:00:00Z',
              'endedAt': '2026-12-01T10:45:00Z',
              'durationMilliseconds': 2700000,
              'remoteOnly': true,
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Carga da atividade'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Map<String, dynamic> _sampledRouteSession() => <String, dynamic>{
  'activityId': 'corrida',
  'activityName': 'Corrida',
  'startedAt': '2026-12-01T10:00:00Z',
  'endedAt': '2026-12-01T10:30:00Z',
  'durationMilliseconds': 1800000,
  'remoteOnly': true,
  'hasRoute': true,
  'routeSampled': true,
  'routeSegments': [
    [
      {
        'timestamp': '2026-12-01T10:00:00Z',
        'latitude': -23.55,
        'longitude': -46.63,
        'speedMetersPerSecond': 2.4,
      },
    ],
  ],
};
