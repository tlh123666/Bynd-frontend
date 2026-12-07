import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/steps/data/band_steps_sync.dart';
import 'package:new_jcvital/features/steps/domain/steps_snapshot.dart';
import 'package:new_jcvital/features/steps/presentation/steps_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  test(
    'band activity energy stays separate from steps and exercise sessions',
    () {
      final records = bandStepRecords(
        {
          'totalActivity': [
            {'date': '2026.12.07', 'step': 1200, 'calories': '52.80'},
            {'date': '2026.12.07', 'step': 1230, 'calories': 55},
            {'date': '2026.12.06', 'step': 0, 'calories': 0},
          ],
        },
        'BAND-A',
        DateTime(2026, 12, 7, 15),
      );
      final energy = records.where(
        (row) => row['context'] == 'band_activity_kcal',
      );
      expect(energy.map((row) => row['value']), [0, 55]);
      expect(energy.every((row) => row['unit'] == 'kcal'), isTrue);
      expect(records.where((row) => row['metricType'] == 'steps').length, 2);
    },
  );

  test(
    'normalizes Android and iOS step history without counting the same bucket twice',
    () {
      final now = DateTime(2026, 12, 7, 11, 43);
      final data = {
        'totalActivity': [
          {'date': '2026.12.07', 'step': '4100'},
          {'date': '2026.12.07', 'steps': 4000},
          {'date': '2026-12-06', 'step': 0},
          {'date': '2026.12.08', 'step': 55},
        ],
        'detailActivity': [
          {'date': '2026.12.07 11:15:30', 'detailMinterStep': '56'},
          {'date': '2026.12.07 11:12:00', 'step': 56},
          {'date': '2026.12.07 11:20:00', 'step': 0},
          {'date': '2026.12.07 11:41:00', 'step': 10},
          {'date': '2026.12.07 11:00:00', 'step': -1},
        ],
      };
      final records = bandStepRecords(data, 'BAND-A', now);
      expect(records.map((record) => record['value']).toList(), [
        0,
        4100,
        56,
        0,
      ]);
      expect(records.map((record) => record['context']).toList(), [
        'cumulative',
        'cumulative',
        'band_steps_10min',
        'band_steps_10min',
      ]);
      expect(
        records.map((row) => row['clientReadingId']).toSet(),
        hasLength(4),
      );
      expect(bandStepRecords(data, 'band-a', now), records);
      expect(
        bandStepRecords(data, 'BAND-B', now).first['clientReadingId'],
        isNot(records.first['clientReadingId']),
      );
    },
  );

  test('daily zero stays measured and prior averages ignore missing days', () {
    final snapshot = StepsSnapshot.fromJson({
      'total': 0,
      'goal': 6000,
      'days': [
        {'date': '2026-12-04', 'steps': 8200},
        {'date': '2026-12-05', 'steps': null},
        {'date': '2026-12-06', 'steps': 0},
        {'date': '2026-12-07', 'steps': 0},
      ],
      'intervals': [
        {'minute': 0, 'steps': 0},
        {'minute': 20, 'steps': 12},
        {'minute': 30, 'steps': 9},
      ],
    }, DateTime(2026, 12, 7));
    expect(snapshot.total, 0);
    expect(snapshot.goal, 6000);
    expect(snapshot.average, 4100);
    expect(snapshot.cumulative, {10: 0, 30: 12, 40: 21});
    expect(StepsSnapshot.fromJson({}, DateTime(2026, 12, 7)).total, isNull);
  });

  testWidgets(
    'the steps page shows the selected day, goal and synced cumulative chart',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final today = DateUtils.dateOnly(DateTime.now());
      final requested = <DateTime>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('pt', 'BR'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: StepsPage(
            initialDay: 0,
            now: () => today,
            load: (date) async {
              requested.add(date);
              return date == today
                  ? StepsSnapshot(
                      total: 6400,
                      goal: 8000,
                      intervals: const {600: 400, 610: 800},
                      dailyTotals: {DateUtils.addDaysToDate(today, -2): 4200},
                    )
                  : const StepsSnapshot(total: null, goal: 8000);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('6.400'), findsOneWidget);
      expect(find.text('80% DA META'), findsOneWidget);
      expect(find.text('1.200 passos até aqui'), findsOneWidget);
      await tester.tap(find.text('Mostrar mais'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Média de 4.200 passos'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('day-strip-1')));
      await tester.pumpAndSettle();
      expect(requested.last, DateUtils.addDaysToDate(today, -1));
      expect(find.text('6.400'), findsNothing);
      expect(
        find.text('Ainda não há passos por horário para este dia.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
