import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/activity_sedentary_service.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_sedentary_detail_page.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('unavailable source still opens a complete detail page', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final service = _FakeSedentaryService(false);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivitySedentaryDetailPage(initialDay: 1, service: service),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Tempo parado'), findsWidgets);
    expect(
      find.byKey(const ValueKey('activity-sedentary-total')),
      findsOneWidget,
    );
    expect(
      find.textContaining('fonte de estados de atividade'),
      findsOneWidget,
    );
    await tester.tap(find.text('Hoje'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(service.dates, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'real intervals and periods render without changing the daily total',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 804);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          home: ActivitySedentaryDetailPage(
            service: _FakeSedentaryService(true),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('5h31'), findsOneWidget);
      expect(find.text('ESTÁVEL'), findsOneWidget);
      final chart = find.byKey(const ValueKey('sedentary-chart-0'));
      await tester.ensureVisible(chart);
      await tester.pump();
      expect(chart, findsOneWidget);
      await tester.ensureVisible(find.text('Períodos parados'));
      await tester.pump();
      expect(find.text('1h00'), findsOneWidget);
      expect(find.text('longo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _FakeSedentaryService extends ActivitySedentaryService {
  _FakeSedentaryService(this.hasData);
  final bool hasData;
  final dates = <DateTime>[];
  @override
  Future<ActivitySedentaryData> load(DateTime date) async {
    dates.add(date);
    if (!hasData) return const ActivitySedentaryData();
    return ActivitySedentaryData(
      totalMinutes: 331,
      normalMin: 226,
      normalMax: 338,
      dataStatus: 'available',
      buckets: const [SedentaryBucket(900, 12), SedentaryBucket(915, 3)],
      periods: [
        SedentaryPeriod(
          DateTime(2026, 12, 12, 13),
          DateTime(2026, 12, 12, 14),
          60,
        ),
      ],
      periodsTotalMinutes: 60,
    );
  }

  @override
  void dispose() {}
}
