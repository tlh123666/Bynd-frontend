import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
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
    expect(find.text('As duas metades'), findsOneWidget);
    expect(find.text('Dados de recuperação indisponíveis'), findsOneWidget);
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
                'activityName': 'Musculação',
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
                'activityName': 'Musculação',
                'durationMilliseconds': 120000,
                'completedSets': 1,
                'effort': 7,
                'workout': {
                  'exercises': [
                    {
                      'id': 'supino',
                      'sets': [
                        {'amount': 12, 'weight': 35},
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
    expect(find.text('Histórico cardíaco indisponível'), findsOneWidget);
    expect(
      find.text('Zonas de frequência cardíaca indisponíveis'),
      findsOneWidget,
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
    expect(find.text('7 / 10'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
