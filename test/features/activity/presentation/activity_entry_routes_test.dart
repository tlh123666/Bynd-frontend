import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'package:new_jcvital/features/activity/presentation/activity_selection_flow.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_preparation_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/breathing_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_selection_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/strength_workout_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../activity_type_directory_test_support.dart';
import '../exercise_catalog_test_support.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installExerciseCatalogTestItems();
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(removeActivityTypeDirectoryTestLoader);

  test('server picker preference overrides the old catalog fallback', () {
    for (final flag in [null, false, true]) {
      final directory = ActivityTypeDirectoryData.fromJson({
        'locale': 'pt',
        'version': 2,
        'categories': [
          {
            'categoryCode': 'strength',
            'items': [
              for (final id in ['musculacao', 'crossfit'])
                {
                  'activityId': id,
                  'name': id,
                  'categoryCode': 'strength',
                  'livePageFamily': 'strength',
                  'usesStrengthSets': true,
                  'showWorkoutPicker': ?flag,
                },
            ],
          },
        ],
      });
      for (final item in directory.types) {
        expect(item.showWorkoutPicker, flag ?? item.id == 'musculacao');
      }
    }
  });

  testWidgets(
    'switching modality skips plans and replaces preparation for breathing',
    (tester) async {
      final directory = await testActivityTypeDirectory(locale: 'pt_BR');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    openActivityType(context, directory.findById('crossfit')!),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      for (final change in [
        ('crossfit', 'musculacao'),
        ('musculacao', 'respiracao'),
      ]) {
        await tester.tap(
          find.text(directory.findById(change.$1)!.displayName!),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), change.$2);
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(directory.findById(change.$2)!.displayName!).last,
        );
        await tester.pumpAndSettle();
        expect(find.byType(StrengthWorkoutSheet), findsNothing);
      }
      expect(find.byType(BreathingPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    },
  );

  testWidgets('each catalog activity opens its prototype destination', (
    tester,
  ) async {
    final directory = await testActivityTypeDirectory(locale: 'pt_BR');
    expect(directory.types.map((item) => item.id).toSet(), hasLength(140));
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openActivitySelection(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    for (final type in directory.types) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), type.id);
      await tester.pumpAndSettle();
      final row = find
          .descendant(
            of: find.byType(ActivitySelectionSheet),
            matching: find.text(type.displayName!),
          )
          .first;
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      final expected = switch (type.id) {
        'musculacao' => StrengthWorkoutSheet,
        'respiracao' => BreathingPage,
        _ => ActivityPreparationPage,
      };
      expect(find.byType(expected), findsOneWidget, reason: type.id);
      if (expected == ActivityPreparationPage) {
        final page = tester.widget<ActivityPreparationPage>(
          find.byType(expected),
        );
        expect(page.initialActivity.id, type.id);
        expect(page.initialWorkout, isNull);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });
}
