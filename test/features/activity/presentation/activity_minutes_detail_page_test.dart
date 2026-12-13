import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/activity_minutes_service.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_minutes_detail_page.dart';

void main() {
  test('goal calculations handle missing, reached and over goal', () {
    const missing = ActivityMinutesData(
      total: null,
      goal: 45,
      points: [],
      intensity: {},
    );
    expect(missing.percent, isNull);
    expect(missing.remaining, isNull);
    const partial = ActivityMinutesData(
      total: 38,
      goal: 45,
      points: [],
      intensity: {},
    );
    expect(partial.percent, 84);
    expect(partial.remaining, 7);
    const over = ActivityMinutesData(
      total: 50,
      goal: 45,
      points: [],
      intensity: {},
    );
    expect(over.percent, 111);
    expect(over.remaining, 0);
  });

  test('cumulative chart keeps one device and discards falling readings', () {
    final day = DateTime(2026, 12, 13);
    Map<String, dynamic> row(String device, int hour, int value) => {
      'valueType': 'aggregate',
      'context': 'cumulative',
      'deviceId': device,
      'measuredAt': DateTime(2026, 12, 13, hour).toIso8601String(),
      'value': value,
    };
    final points = ActivityMinutesService.cumulativePoints([
      row('band-1', 8, 10),
      row('band-1', 9, 25),
      row('band-1', 10, 20),
      row('band-2', 7, 100),
    ], day);
    expect(points.map((p) => p.total), [10, 25]);
  });

  test(
    'intensity only uses explicitly classified non-overlapping sessions',
    () {
      final day = DateTime(2026, 12, 13);
      Map<String, dynamic> session(String intensity, int start, int end) => {
        'valueType': 'session',
        'payload': {'intensity': intensity},
        'startAt': DateTime(2026, 12, 13, 8, start).toIso8601String(),
        'endAt': DateTime(2026, 12, 13, 8, end).toIso8601String(),
      };
      expect(
        ActivityMinutesService.classifiedMinutes([
          session('moderate', 0, 20),
          session('moderate', 10, 30),
          session('light', 30, 35),
        ], day),
        {'moderate': 30, 'light': 5},
      );
      expect(
        ActivityMinutesService.classifiedMinutes([
          session('moderate', 0, 20),
          session('light', 10, 30),
        ], day),
        isEmpty,
      );
    },
  );

  testWidgets('detail remains a page, expands and reloads by selected day', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final service = _FakeMinutesService();
    await tester.pumpWidget(
      MaterialApp(home: ActivityMinutesDetailPage(service: service)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('activity-minutes-total')),
      findsOneWidget,
    );
    expect(find.text('38'), findsOneWidget);
    expect(find.text('84% DA META'), findsOneWidget);
    await tester.tap(find.text('Mostrar mais'));
    await tester.pumpAndSettle();
    expect(find.text('Mostrar menos'), findsOneWidget);
    await tester.tap(find.text('Ontem'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('50'), findsOneWidget);
    expect(service.dates, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing daily data still renders a full detail page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityMinutesDetailPage(service: _MissingMinutesService()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('—'), findsWidgets);
    expect(
      find.text('Ainda não há minutos ativos sincronizados para este dia.'),
      findsOneWidget,
    );
    expect(
      find.text('Ainda não há leituras acumuladas com horário para este dia.'),
      findsOneWidget,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(find.text('Intensidade'), findsOneWidget);
    expect(find.text('Intenso'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chart selection updates from a real cumulative point', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityMinutesDetailPage(service: _TimelineMinutesService()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final chart = find.byKey(const ValueKey('minutes-chart-0'));
    await tester.ensureVisible(chart);
    await tester.pump();
    final top = tester.getTopLeft(chart);
    final width = tester.getSize(chart).width - 32;
    await tester.tapAt(top + Offset(width / 3, 170));
    await tester.pump();
    expect(find.text('08:00\n10 min'), findsOneWidget);
    await tester.dragFrom(top + Offset(width / 3, 170), Offset(width / 3, 0));
    await tester.pump();
    expect(find.text('16:00\n38 min'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeMinutesService extends ActivityMinutesService {
  final dates = <DateTime>[];

  @override
  Future<ActivityMinutesData> load(DateTime date) async {
    dates.add(date);
    return ActivityMinutesData(
      total: dates.length == 1 ? 38 : 50,
      goal: 45,
      points: const [],
      intensity: const {},
    );
  }

  @override
  void dispose() {}
}

class _MissingMinutesService extends ActivityMinutesService {
  @override
  Future<ActivityMinutesData> load(DateTime date) async =>
      const ActivityMinutesData(
        total: null,
        goal: null,
        points: [],
        intensity: {},
      );

  @override
  void dispose() {}
}

class _TimelineMinutesService extends ActivityMinutesService {
  @override
  Future<ActivityMinutesData> load(DateTime date) async => ActivityMinutesData(
    total: 38,
    goal: 45,
    points: [
      ActivityMinutePoint(DateTime(date.year, date.month, date.day, 8), 10),
      ActivityMinutePoint(DateTime(date.year, date.month, date.day, 16), 38),
    ],
    intensity: const {},
  );

  @override
  void dispose() {}
}
