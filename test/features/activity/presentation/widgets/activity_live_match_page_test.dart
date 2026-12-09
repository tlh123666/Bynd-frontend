import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';

void main() {
  Widget dashboard({
    required String name,
    required String activityId,
    required Duration elapsed,
    required ActivityLocationController location,
  }) {
    return MaterialApp(
      home: ActivityLiveDashboard(
        activityName: name,
        activity: ActivityTypeCatalog.findById(activityId),
        location: location,
        recordRoute: false,
        elapsed: elapsed,
        running: true,
        pausedInBackground: false,
        onFinish: () {},
        onPause: () {},
      ),
    );
  }

  testWidgets('分段球类显示段数与段名，不再出现回合制文案', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);

    await tester.pumpWidget(
      dashboard(
        name: 'Futebol',
        activityId: 'futebol',
        elapsed: const Duration(minutes: 20),
        location: location,
      ),
    );
    await tester.tap(find.bySemanticsLabel('Jogo').last);
    await tester.pumpAndSettle();

    expect(find.text('1º TEMPO DE 2'), findsOneWidget);
    expect(find.text('Primeiro tempo'), findsOneWidget);
    expect(find.text('Futebol · 2 tempos'), findsOneWidget);
    expect(find.text('20:00'), findsWidgets);
    expect(find.text('tempo de ~25 min'), findsOneWidget);
    expect(find.text('Falta: ~5:00'), findsOneWidget);
    expect(find.text('Round 1'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('四节制比赛按节推进，段名随项目变化', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);

    await tester.pumpWidget(
      dashboard(
        name: 'Basquete',
        activityId: 'basquete',
        elapsed: const Duration(minutes: 30),
        location: location,
      ),
    );
    await tester.tap(find.bySemanticsLabel('Jogo').last);
    await tester.pumpAndSettle();

    expect(find.text('2º QUARTO DE 4'), findsOneWidget);
    expect(find.text('Segundo quarto'), findsOneWidget);
    expect(find.text('Basquete · 4 quartos'), findsOneWidget);
    expect(find.text('quarto de ~25 min'), findsOneWidget);
    expect(find.text('Falta: ~20:00'), findsOneWidget);
    expect(find.text('Round 2'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('没有分节结构的比赛只显示总时长与十分钟刻度', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);

    await tester.pumpWidget(
      dashboard(
        name: 'Tênis',
        activityId: 'tenis',
        elapsed: const Duration(minutes: 12),
        location: location,
      ),
    );
    await tester.tap(find.bySemanticsLabel('Jogo').last);
    await tester.pumpAndSettle();

    expect(find.text('TEMPO DE JOGO'), findsOneWidget);
    expect(find.text('Tênis'), findsWidgets);
    expect(find.text('12:00'), findsWidgets);
    expect(find.text('próximos 10 min em 8:00'), findsOneWidget);
    expect(find.text('10 min'), findsOneWidget);
    expect(find.text('40 min'), findsOneWidget);
    expect(find.textContaining('Round'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('窄屏大字体下三种赛制都不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const cases = [
      ('futebol', 'Futebol'),
      ('basquete', 'Basquete'),
      ('tenis', 'Tênis'),
    ];
    for (final (id, name) in cases) {
      final location = ActivityLocationController();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: ActivityLiveDashboard(
            activityName: name,
            activity: ActivityTypeCatalog.findById(id),
            location: location,
            recordRoute: false,
            elapsed: const Duration(minutes: 30),
            running: true,
            pausedInBackground: false,
            onFinish: () {},
            onPause: () {},
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Jogo').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: id);
      location.dispose();
    }
    await tester.pumpWidget(const SizedBox());
  });
}
