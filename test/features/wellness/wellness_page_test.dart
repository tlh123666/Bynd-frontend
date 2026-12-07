import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/wellness/data/wellness_repository.dart';
import 'package:new_jcvital/features/wellness/presentation/wellness_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  test('unmeasured nutritional values stay distinct from zero', () {
    final data = MetabolismData({
      'day': {
        'date': '2026-12-06',
        'entries': 1,
        'recorded': {'protein': 0, 'calories': 450},
        'complete': {'calories': 450},
      },
      'preferences': {
        'targets': {'protein': 95},
        'showCalories': false,
      },
    });
    expect(data.day.recorded[Nutrient.protein], 0);
    expect(data.day.complete[Nutrient.protein], isNull);
    expect(data.day.expenditure, isNull);
    expect(data.day.balance, isNull);
    expect(data.settings.targets[Nutrient.protein], 95);
    expect(data.effectiveTargets[Nutrient.protein], 95);
    expect(data.settings.showCalories, isFalse);
  });

  test(
    'linked goals use effective targets without changing personal settings',
    () {
      final data = MetabolismData({
        'day': {'date': '2026-12-06'},
        'preferences': {
          'targets': {'calories': 1800, 'protein': 95, 'fiber': 26},
          'showCalories': false,
        },
        'nutritionPlan': {
          'id': 'plan-1',
          'targets': {'protein': 106.5},
        },
        'targets': {'calories': 1800, 'protein': 106.5, 'fiber': 26},
      });
      expect(data.planTargets[Nutrient.calories], isNull);
      expect(data.effectiveTargets[Nutrient.protein], 106.5);
      expect(data.effectiveTargets[Nutrient.calories], 1800);
      expect(data.settings.targets[Nutrient.protein], 95);
      expect(data.settings.showCalories, isFalse);
    },
  );

  testWidgets('late Atlas guidance cannot replace a selected historical day', (
    tester,
  ) async {
    final pending = Completer<String>();
    final today = DateUtils.dateOnly(DateTime.now());
    final calls = <(DateTime, bool)>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: WellnessPage<String>(
          title: 'Metabolismo',
          initialDate: today,
          load: (date, atlas) async {
            calls.add((date, atlas));
            if (atlas) return pending.future;
            return date == today ? 'Today data' : 'Yesterday data';
          },
          sections: (_, data, _, _) => [Text(data)],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Today data'), findsOneWidget);
    expect(calls, [(today, false), (today, true)]);
    await tester.tap(find.byKey(const ValueKey('day-strip-1')));
    await tester.pumpAndSettle();
    pending.complete('Stale Atlas data');
    await tester.pumpAndSettle();
    expect(find.text('Yesterday data'), findsOneWidget);
    expect(find.text('Stale Atlas data'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
