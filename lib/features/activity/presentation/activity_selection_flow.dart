import 'package:flutter/material.dart';

import '../data/local_workout_store.dart';
import '../domain/models/activity_type.dart';
import 'pages/activity_preparation_page.dart';
import 'pages/breathing_page.dart';
import 'widgets/activity_selection_sheet.dart';
import 'widgets/strength_workout_sheet.dart';

/// 从任一快捷操作入口打开统一目录，并按原型分流到准备页或力量训练入口。
Future<void> openActivitySelection(BuildContext context) async {
  final selected = await ActivitySelectionSheet.show(
    context,
    waitForExit: true,
    preferredActivityId: 'musculacao',
  );
  if (!context.mounted || selected == null) return;

  await openActivityType(context, selected);
}

/// Launches a known directory item through its existing activity flow.
Future<void> openActivityType(
  BuildContext context,
  ActivityType selected,
) async {
  if (!context.mounted) return;

  if (selected.launchMode == ActivityLaunchMode.breathing) {
    await BreathingPage.show(context, activity: selected);
    return;
  }

  LocalWorkoutPlan? plan;
  if (selected.showWorkoutPicker) {
    final start = await StrengthWorkoutSheet.show(context, selected);
    if (!context.mounted || start == null) return;
    plan = start.plan;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ActivityPreparationPage(
        initialActivity: selected,
        initialWorkout: plan,
      ),
    ),
  );
}
