import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_share_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import '../activity_type_directory_test_support.dart';

import '../exercise_catalog_test_support.dart';

void main() {
  setUp(() {
    installExerciseCatalogTestItems();
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(removeActivityTypeDirectoryTestLoader);
  testWidgets('短步行无轨迹时保留有效数据，不展示空白心率或无关训练分析', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityId': 'caminhada',
              'activityName': 'Caminhada',
              'durationMilliseconds': 16000,
              'load': 2,
              'effort': 6,
              'routeRequested': true,
              'routeSegments': [[]],
              'syncStatus': 'uploaded',
            },
          ),
        ),
      ),
    );
    for (final label in ['00:00:16', '6 / 10', 'Percurso indisponível']) {
      expect(find.text(label), findsOneWidget);
    }
    for (final label in [
      '—',
      'Alta intensidade',
      'Picos de esforço',
      'Dados insuficientes para comparar este treino.',
      'Zonas da FC',
      'Ritmo médio',
    ]) {
      expect(find.text(label), findsNothing);
    }
  });
  testWidgets('短距离 GPS 不推算每公里配速', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityId': 'caminhada',
              'durationMilliseconds': 16000,
              'distanceMeters': 10,
            },
          ),
        ),
      ),
    );
    expect(find.text('0.01 km'), findsOneWidget);
    expect(find.text('Ritmo médio'), findsNothing);
  });
  for (final (id, metric) in [
    ('natacao', '1:00 /100 m'),
    ('natacao-aberta', '1:00 /100 m'),
    ('esteira', '10:00 /km'),
    ('remo-ergometro', '5:00 /500 m'),
    ('ski-erg', '5:00 /500 m'),
    ('ciclismo', '6.00 km/h'),
  ]) {
    testWidgets('保存结果按项目显示速度或配速 $id', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ActivitySavedSessionSheet(
              session: {
                'activityId': id,
                'durationMilliseconds': 600000,
                'distanceMeters': 1000,
                'avgPaceSecondsPerKm': 600,
              },
            ),
          ),
        ),
      );
      expect(find.text(metric), findsOneWidget);
    });
  }

  testWidgets('远程心率预览只用于绘图，不把抽稀值当成统计值', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityName': 'Yoga',
              'activityId': 'yoga',
              'durationMilliseconds': 1200000,
              'heartRatePreview': [
                {'measuredAt': '2026-12-01T10:00:00Z', 'bpm': 145},
                {'measuredAt': '2026-12-01T10:19:59Z', 'bpm': 115},
              ],
            },
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('heart-chart-trace')), findsOneWidget);
    expect(find.text('130 bpm'), findsNothing);
    expect(find.text('145 bpm'), findsNothing);
  });
  testWidgets('骑行结果使用平均速度和完整心率历史，统计优先使用服务端数值', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityId': 'ciclismo',
              'activityName': 'Ciclismo',
              'distanceMeters': 10000,
              'durationMilliseconds': 1800000,
              'avgHeartRate': 124,
              'heartRateSamples': [
                {'measuredAt': '2026-12-01T10:00:00Z', 'bpm': 145},
                {'measuredAt': '2026-12-01T10:29:59Z', 'bpm': 110},
                {'measuredAt': 'invalid', 'bpm': 220},
              ],
            },
          ),
        ),
      ),
    );
    expect(find.textContaining('km/h'), findsOneWidget);
    expect(find.text('124 bpm'), findsOneWidget);
    expect(find.text('145 bpm'), findsOneWidget);
    expect(find.byKey(const ValueKey('heart-chart-trace')), findsOneWidget);
    expect(find.text('Histórico cardíaco indisponível'), findsNothing);
  });
  testWidgets('已保存会话通过玻璃菜单打开真实数据分享面板', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActivitySavedSessionSheet.show(context, {
                'activityName': 'Corrida',
                'durationMilliseconds': 300000,
                'startedAt': '2026-12-01T10:00:00Z',
                'endedAt': '2026-12-01T10:05:00Z',
              }),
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
    await tester.tap(find.text('Compartilhar'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityShareSheet), findsOneWidget);
    expect(find.text('5 min'), findsWidgets);
    expect(find.text('Dados de exemplo'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('跑步结果展示真实完整公里和不足一公里的尾段', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityName': 'Corrida',
              'durationMilliseconds': 400000,
              'distanceMeters': 1112,
              'routeSegments': [
                [
                  {
                    'latitude': 0,
                    'longitude': 0,
                    'timestamp': '2026-01-01T00:00:00Z',
                  },
                  {
                    'latitude': 0,
                    'longitude': .01,
                    'timestamp': '2026-01-01T00:06:40Z',
                  },
                ],
              ],
            },
          ),
        ),
      ),
    );
    final scroll = find.descendant(
      of: find.byKey(const ValueKey('saved-session-scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(find.text('Km 1'), 250, scrollable: scroll);
    expect(find.text('melhor'), findsOneWidget);
    expect(find.textContaining('Até 1.11 km'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('跑步结果显示真实距离和平均配速，并保留分段轨迹', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityId': 'corrida',
              'activityName': 'Corrida',
              'durationMilliseconds': 360000,
              'distanceMeters': 1000,
              'routeSegments': [
                [
                  {'latitude': -15.8, 'longitude': -47.9},
                  {'latitude': -15.801, 'longitude': -47.901},
                ],
                [
                  {'latitude': -15.802, 'longitude': -47.902},
                  {'latitude': -15.803, 'longitude': -47.903},
                ],
              ],
            },
          ),
        ),
      ),
    );
    expect(find.text('1.00 km'), findsWidgets);
    expect(find.text('6:00 /km'), findsOneWidget);
    final scroll = find.descendant(
      of: find.byKey(const ValueKey('saved-session-scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('saved-route-map')),
      250,
      scrollable: scroll,
    );
    await tester.pump();
    final polylines = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
    expect(polylines.polylines.length, 2);
    expect(polylines.polylines.first.points.length, 2);
    expect(find.text('Treino realizado'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('骑行使用原始分段速度，地图不跨坏点连线', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityId': 'ciclismo',
              'activityName': 'Ciclismo',
              'durationMilliseconds': 200000,
              'distanceMeters': 1000,
              'avgSpeedMps': 5.0,
              'hasRoute': true,
              'routeSampled': true,
              'routeSplits': [
                {'distanceMeters': 1000, 'seconds': 180},
              ],
              'routeSegments': [
                [
                  for (var i = 0; i < 5; i++)
                    {
                      'latitude': 0,
                      'longitude': i * .001,
                      'qualityFlag': i == 2 ? 'inaccurate' : 'accepted',
                    },
                ],
              ],
            },
          ),
        ),
      ),
    );
    expect(find.text('18.00 km/h'), findsOneWidget);
    final scroll = find.descendant(
      of: find.byKey(const ValueKey('saved-session-scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('saved-route-map')),
      250,
      scrollable: scroll,
    );
    await tester.pump();
    expect(
      tester.widget<PolylineLayer>(find.byType(PolylineLayer)).polylines,
      hasLength(2),
    );
    await tester.scrollUntilVisible(find.text('Km 1'), 250, scrollable: scroll);
    expect(find.text('20.00 km/h'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('缺失或无效的路线数据展示空态', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityName': 'Corrida',
              'durationMilliseconds': 0,
              'distanceMeters': 0,
              'routeSegments': [
                [
                  {'latitude': 1000, 'longitude': 0},
                  {'latitude': 'bad'},
                ],
              ],
            },
          ),
        ),
      ),
    );
    final scroll = find.descendant(
      of: find.byKey(const ValueKey('saved-session-scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Percurso indisponível'),
      250,
      scrollable: scroll,
    );
    expect(find.byType(FlutterMap), findsNothing);
    expect(find.text('Percurso indisponível'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('近期训练只显示本账号同类型的真实记录，恢复数据缺失不编造', (tester) async {
    final guest = LocalActivitySessionStore(null);
    await guest.save({
      'activityId': 'musculacao',
      'activityName': 'Musculação',
      'endedAt': '2026-12-01T12:00:00Z',
      'durationMilliseconds': 120000,
    });
    await guest.save({
      'activityId': 'corrida',
      'activityName': 'Corrida',
      'endedAt': '2026-12-01T12:01:00Z',
      'durationMilliseconds': 330000,
    });
    await LocalActivitySessionStore('other').save({
      'activityId': 'musculacao',
      'activityName': 'Musculação',
      'durationMilliseconds': 440000,
    });
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ActivitySavedSessionSheet.show(context, {
                'activityId': 'musculacao',
                'activityName': 'Musculação',
                'completedSets': 0,
                'durationMilliseconds': 120000,
                'effort': 6,
              }),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Seus últimos treinos'),
      250,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('saved-session-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('As duas metades'), findsNothing);
    expect(find.text('Dados de recuperação indisponíveis'), findsNothing);
    expect(find.text('Duração: 00:02:00'), findsOneWidget);
    expect(find.text('Duração: 00:05:30'), findsNothing);
    expect(find.text('Duração: 00:07:20'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('导航容器高度小于屏幕时结果弹层不溢出且可滚动', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(height: 520, child: child!),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ActivitySavedSessionSheet.show(context, {
                'activityId': 'musculacao',
                'activityName': 'Musculação',
                'isTraining': true,
                'workout': {'exercises': <Object>[]},
                'durationMilliseconds': 44000,
                'completedSets': 0,
                'effort': 6,
              }),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Treino realizado'),
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('saved-session-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Treino realizado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('真实结果展示已完成组，未完成组和缺失心率不伪造', (tester) async {
    await tester.runAsync(ExerciseCatalogItem.load);
    await tester.runAsync(ExerciseCatalogItem.load);
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ActivitySavedSessionSheet.show(context, {
                'activityId': 'musculacao',
                'activityName': 'Musculação',
                'durationMilliseconds': 120000,
                'completedSets': 1,
                'effort': 7,
                'load': 245,
                'strengthVolumeKgReps': 420,
                'workout': {
                  'exercises': [
                    {
                      'id': 'supino',
                      'sets': [
                        {'amount': 12, 'weight': 35, 'completed': true},
                        {'amount': 9, 'weight': 22},
                      ],
                    },
                  ],
                },
              }),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Treino salvo neste dispositivo'), findsOneWidget);
    expect(find.text('Histórico cardíaco indisponível'), findsNothing);
    expect(
      find.text('Zonas de frequência cardíaca indisponíveis'),
      findsNothing,
    );
    await tester.scrollUntilVisible(
      find.text('12 × 35 kg'),
      180,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('saved-session-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('12 × 35 kg'), findsOneWidget);
    expect(find.text('9 × 22 kg'), findsNothing);
    // 力量训练量、通用活动负荷和努力程度使用独立指标展示。
    expect(find.text('Volume de carga'), findsOneWidget);
    expect(find.text('420 kg·rep'), findsOneWidget);
    expect(find.text('Carga da atividade'), findsOneWidget);
    expect(find.text('245'), findsOneWidget);
    expect(find.text('7 / 10'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('已同步的训练显示已保存状态，不再提示仅保存在本机', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ActivitySavedSessionSheet(
            session: {
              'activityId': 'musculacao',
              'activityName': 'Musculação',
              'durationMilliseconds': 120000,
              'syncStatus': 'uploaded',
              'completedSets': 3,
              'strengthVolumeKgReps': 300,
              'workout': {
                'exercises': [
                  {
                    'id': 'supino',
                    'sets': [
                      {'amount': 10, 'weight': 10, 'completed': true},
                      {'amount': 10, 'weight': 10, 'completed': true},
                      {'amount': 10, 'weight': 10, 'completed': true},
                    ],
                  },
                ],
              },
            },
          ),
        ),
      ),
    );

    expect(find.text('Registro salvo.'), findsOneWidget);
    expect(find.text('Treino salvo neste dispositivo'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
