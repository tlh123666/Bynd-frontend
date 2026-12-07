import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations_context.dart';
import '../data/goal_plans_repository.dart';

({String name, String hint, IconData icon}) goalTemplateCopy(
  BuildContext context,
  String key,
) {
  final l = context.l10n;
  final (name, hint, icon) = switch (key) {
    'sono' => (l.goalSleepName, l.goalSleepHint, Icons.bedtime_outlined),
    'mov' => (l.goalMoveName, l.goalMoveHint, Icons.directions_run),
    'met' => (
      l.goalMetabolismName,
      l.goalMetabolismHint,
      Icons.monitor_heart_outlined,
    ),
    'men' => (l.goalMindName, l.goalMindHint, Icons.air),
    'glp' => (l.goalGlpName, l.goalGlpHint, Icons.medication_outlined),
    'cic' => (l.goalCycleName, l.goalCycleHint, Icons.sync),
    'nut' => (
      l.goalNutritionName,
      l.goalNutritionHint,
      Icons.restaurant_outlined,
    ),
    'tre' => (l.goalTrainingName, l.goalTrainingHint, Icons.fitness_center),
    _ => (l.goalCustomName, l.goalCustomHint, Icons.add),
  };
  return (name: name, hint: hint, icon: icon);
}

String goalMetricLabel(BuildContext context, String key) {
  final l = context.l10n;
  return switch (key) {
    'sleep' => l.goalMetricSleep,
    'bedtime' => l.goalMetricBedtime,
    'recovery' => l.goalMetricRecovery,
    'steps' => l.goalMetricSteps,
    'active' => l.goalMetricActive,
    'weight' => l.goalMetricWeight,
    'stress' => l.goalMetricStress,
    'pauses' => l.goalMetricPauses,
    'dose' => l.goalMetricDose,
    'cycle_log' => l.goalMetricCycle,
    'water' => l.goalMetricWater,
    'meals' => l.goalMetricMeals,
    'calories' => l.metCalories,
    'protein' => l.metProtein,
    _ => l.goalMetricWorkouts,
  };
}

String goalMetricValue(BuildContext context, GoalMetric metric, num value) {
  final number = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  );
  return switch (metric.unit) {
    'clock' => MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: value.toInt() ~/ 60, minute: value.toInt() % 60),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    ),
    'minutes' when metric.key == 'sleep' =>
      '${value.toInt() ~/ 60} h${value.toInt() % 60 == 0 ? '' : ' ${value.toInt() % 60} min'}',
    'minutes' => '${number.format(value)} min',
    'kg' || 'ml' || 'kcal' || 'g' => '${number.format(value)} ${metric.unit}',
    _ => number.format(value),
  };
}

String goalTargetLabel(
  BuildContext context,
  GoalMetric metric,
  GoalTarget target,
) {
  final l = context.l10n;
  final value = goalMetricValue(context, metric, target.value);
  return switch (metric.direction) {
    'record' => l.goalRecordMetric,
    'atMost' => l.goalAtMost(value),
    'by' => l.goalBy(value),
    _ => l.goalAtLeast(value),
  };
}
