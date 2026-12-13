import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/activity_steps_service.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_steps_detail_page.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'full steps page inherits day, expands analysis and changes date',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 804);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final service = _FakeStepsService();
      await tester.pumpWidget(
        MaterialApp(
          home: ActivityStepsDetailPage(initialDay: 1, service: service),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey('activity-steps-total')),
        findsOneWidget,
      );
      expect(find.text('6.240'), findsOneWidget);
      expect(find.text('78% DA META'), findsOneWidget);
      expect(find.byKey(const ValueKey('steps-chart-1')), findsOneWidget);
      await tester.tap(find.text('Mostrar mais'));
      await tester.pumpAndSettle();
      expect(find.text('Mostrar menos'), findsOneWidget);
      expect(find.textContaining('acima da sua média'), findsOneWidget);
      await tester.tap(find.text('Hoje'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(service.dates, hasLength(2));
      expect(find.text('100'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing data retains full page and chart empty state', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityStepsDetailPage(service: _MissingStepsService()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Passos'), findsWidgets);
    expect(
      find.text('Ainda não há passos sincronizados para este dia.'),
      findsOneWidget,
    );
    expect(
      find.text('Ainda não há uma série temporal completa para este dia.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('chart selection changes only the tooltip, not the daily total', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(home: ActivityStepsDetailPage(service: _FakeStepsService())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final chart = find.byKey(const ValueKey('steps-chart-0'));
    await tester.ensureVisible(chart);
    await tester.pump();
    final top = tester.getTopLeft(chart);
    await tester.tapAt(top + const Offset(43, 170));
    await tester.pump();
    expect(find.textContaining('3.700 passos até aqui'), findsOneWidget);
    expect(find.text('6.240'), findsOneWidget);
    await tester.dragFrom(top + const Offset(43, 170), const Offset(170, 0));
    await tester.pump();
    expect(find.textContaining('6.240 passos até aqui'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeStepsService extends ActivityStepsService {
  final dates = <DateTime>[];
  @override
  Future<ActivityStepsData> load(DateTime date) async {
    dates.add(date);
    return ActivityStepsData(
      total: dates.length == 1 ? 6240 : 100,
      goal: 8000,
      normalMin: dates.length == 1 ? 3904 : null,
      normalMax: dates.length == 1 ? 5856 : null,
      changePercentage: dates.length == 1 ? 28 : null,
      points: dates.length == 1
          ? const [ActivityStepPoint(740, 3700), ActivityStepPoint(930, 6240)]
          : const [],
    );
  }

  @override
  void dispose() {}
}

class _MissingStepsService extends ActivityStepsService {
  @override
  Future<ActivityStepsData> load(DateTime date) async =>
      const ActivityStepsData(total: null, goal: null, points: []);
  @override
  void dispose() {}
}
