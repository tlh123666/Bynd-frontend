import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/activity_calories_service.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_calories_detail_page.dart';

void main() {
  testWidgets('detail keeps its full page and reloads metrics with the date', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final service = _FakeCaloriesService();

    await tester.pumpWidget(
      MaterialApp(home: ActivityCaloriesDetailPage(service: service)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('activity-calories-total')),
      findsOneWidget,
    );
    expect(find.text('111'), findsOneWidget);
    expect(
      find.text(
        'Ainda não há leituras por período suficientes para o gráfico.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Ontem'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('222'), findsOneWidget);
    expect(service.dates, hasLength(2));
    expect(
      service.dates.last.day,
      DateTime(
        service.dates.first.year,
        service.dates.first.month,
        service.dates.first.day - 1,
      ).day,
    );
    expect(tester.takeException(), isNull);
  });
}

class _FakeCaloriesService extends ActivityCaloriesService {
  final dates = <DateTime>[];

  @override
  Future<ActivityCaloriesData> load(DateTime date) async {
    dates.add(date);
    return ActivityCaloriesData(
      total: dates.length == 1 ? 111 : 222,
      workouts: const [],
      points: const [],
    );
  }

  @override
  void dispose() {}
}
