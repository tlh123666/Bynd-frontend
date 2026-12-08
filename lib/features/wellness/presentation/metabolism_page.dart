import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';
import '../../../design_system/components/app_reference_page.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../activity/domain/models/activity_type_catalog.dart';
import '../../activity/presentation/localization/activity_type_localizations.dart';
import '../../diary/presentation/diary_page.dart';
import '../../diary/presentation/diary_quick_meal_sheet.dart';
import '../../goals/presentation/goal_plans_page.dart';
import '../data/wellness_repository.dart';
import 'wellness_page.dart';

class MetabolismPage extends StatefulWidget {
  const MetabolismPage({
    required this.date,
    this.demo = false,
    this.config,
    super.key,
  });
  final DateTime date;
  final bool demo;
  final AppConfig? config;

  @override
  State<MetabolismPage> createState() => _MetabolismPageState();
}

class _MetabolismPageState extends State<MetabolismPage> {
  late final _repo = WellnessRepository(
    config: widget.config,
    demo: widget.demo,
  );

  @override
  void dispose() {
    _repo.dispose();
    super.dispose();
  }

  Future<void> _editSettings(
    MetabolismData data,
    Future<void> Function() reload,
  ) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _NutritionSettingsPage(
          settings: data.settings,
          planTargets: data.planTargets,
          save: _repo.saveNutrition,
        ),
      ),
    );
    if (saved == true && mounted) await reload();
  }

  Future<void> _openNutritionPlan(Future<void> Function() reload) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            GoalPlansPage(config: widget.config, initialTemplate: 'nut'),
      ),
    );
    if (mounted) await reload();
  }

  Future<void> _addMeal(DateTime date, Future<void> Function() reload) async {
    final saved = await DiaryQuickMealSheet.show(
      context,
      demo: widget.demo,
      initialDate: date,
    );
    if (saved != null && mounted) await reload();
  }

  Future<void> _openDiary(DateTime date, Future<void> Function() reload) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => DiaryPage(date: date)));
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return WellnessPage<MetabolismData>(
      title: l.metTitle,
      initialDate: widget.date,
      load: _repo.metabolism,
      demo: widget.demo,
      trailing: (data, reload) => IconButton(
        icon: const Icon(Icons.tune),
        tooltip: l.settings,
        onPressed: () => _editSettings(data, reload),
      ),
      sections: (c, data, date, reload) {
        final day = data.day;
        final showKcal = data.settings.showCalories;
        final hasLinkedTargets =
            data.planTargets[Nutrient.protein] != null ||
            (showKcal && data.planTargets[Nutrient.calories] != null);
        final editable = !date.isBefore(
          DateUtils.addDaysToDate(DateUtils.dateOnly(DateTime.now()), -7),
        );
        return [
          if (showKcal)
            _EnergySummary(
              day,
              target: data.effectiveTargets[Nutrient.calories],
            ),
          WellnessSection(l.metPlate, [
            AppGradientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final nutrient in Nutrient.values.where(
                    (n) => n != Nutrient.calories,
                  ))
                    _Macro(
                      nutrient: nutrient,
                      recorded: day.recorded[nutrient],
                      goal: data.effectiveTargets[nutrient],
                      partial: day.complete[nutrient] == null,
                    ),
                  if (!widget.demo) ...[
                    if (hasLinkedTargets)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          l.metPlanTargetsSource,
                          style: AppHealthStyle.small,
                        ),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AppGlassPill(
                          label: l.metOpenNutritionPlan,
                          onPressed: () => _openNutritionPlan(reload),
                        ),
                        AppGlassPill(
                          label: l.metTargets,
                          onPressed: () => _editSettings(data, reload),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ]),
          if (DateUtils.isSameDay(date, DateTime.now()))
            WellnessDirectionCard(data.direction),
          WellnessSection(l.metActivities, [
            if (data.activities.isEmpty)
              Text(l.metNoActivities, style: AppHealthStyle.body)
            else
              AppGradientCard(
                child: Column(
                  children: [
                    for (final row in data.activities)
                      WellnessValue(
                        _activityLabel(c, row['type'] as String?),
                        [
                          wellnessNumber(
                            c,
                            row['minutes'] as num?,
                            unit: 'min',
                          ),
                          if (showKcal && row['calories'] != null)
                            wellnessNumber(
                              c,
                              row['calories'] as num?,
                              unit: 'kcal',
                            ),
                        ].join(' · '),
                      ),
                  ],
                ),
              ),
          ]),
          WellnessSection(
            l.metMeals,
            [
              if (data.meals.isEmpty)
                Text(l.metNoMeals, style: AppHealthStyle.body)
              else
                AppGradientCard(
                  child: Column(
                    children: [
                      for (final meal in data.meals)
                        WellnessValue(
                          meal['label'] as String? ?? l.homeMeal,
                          [
                            meal['time'] as String? ?? '',
                            if (showKcal &&
                                fields(meal['nutrients'])['calories'] != null)
                              wellnessNumber(
                                c,
                                fields(meal['nutrients'])['calories'] as num?,
                                unit: 'kcal',
                              ),
                          ].join(' · '),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              if (editable && !widget.demo)
                AppButton(
                  label: l.metAddMeal,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _addMeal(date, reload),
                ),
              if (!editable && !widget.demo)
                AppButton(
                  label: l.diary,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _openDiary(date, reload),
                ),
            ],
            trailing: editable && !widget.demo && data.meals.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: l.diary,
                    onPressed: () => _openDiary(date, reload),
                  )
                : null,
          ),
          WellnessSection(l.metWeek, [
            _MetabolismTrend(
              days: data.days,
              date: date,
              showCalories: showKcal,
            ),
          ]),
        ];
      },
    );
  }
}

String nutrientLabel(BuildContext context, Nutrient nutrient) {
  final l = context.l10n;
  return switch (nutrient) {
    Nutrient.calories => l.metCalories,
    Nutrient.protein => l.metProtein,
    Nutrient.fiber => l.metFiber,
    Nutrient.carbs => l.metCarbs,
    Nutrient.fat => l.metFat,
  };
}

String _activityLabel(BuildContext context, String? id) {
  final l = context.l10n;
  final activity = id == null ? null : ActivityTypeCatalog.findById(id);
  if (activity != null) return activityTypeLocalizedName(activity, l);
  return switch (id) {
    'corrida' || 'run' || 'running' => l.metRun,
    'caminhada' || 'walk' || 'walking' => l.metWalk,
    'musculacao' || 'strength' => l.metStrength,
    'bicicleta' || 'cycling' => l.metCycling,
    _ => l.activities,
  };
}

class _EnergySummary extends StatelessWidget {
  const _EnergySummary(this.day, {this.target});
  final MetabolismDay day;
  final num? target;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.metLoggedBalance, style: AppHealthStyle.body),
          const SizedBox(height: 8),
          Text(
            wellnessNumber(context, day.balance, signed: true, unit: 'kcal'),
            style: AppHealthStyle.hero,
          ),
          const SizedBox(height: 10),
          WellnessValue(
            l.metLoggedIntake,
            wellnessNumber(
              context,
              day.recorded[Nutrient.calories],
              unit: 'kcal',
            ),
          ),
          if (target != null)
            WellnessValue(
              '${l.metTargets} · ${l.metCalories}',
              wellnessNumber(context, target, unit: 'kcal'),
            ),
          WellnessValue(
            l.metExpenditure,
            wellnessNumber(context, day.expenditure, unit: 'kcal'),
          ),
          WellnessValue(
            l.metBasal,
            wellnessNumber(context, day.basal, unit: 'kcal'),
          ),
          WellnessValue(
            l.metActive,
            wellnessNumber(context, day.active, unit: 'kcal'),
          ),
          const Divider(color: AppHealthStyle.divider),
          Text(
            day.expenditure == null
                ? l.metEnergyMissing
                : day.complete[Nutrient.calories] == null
                ? l.metIntakeMissing
                : l.metBalanceNote,
            style: AppHealthStyle.small,
          ),
        ],
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  const _Macro({
    required this.nutrient,
    required this.recorded,
    required this.goal,
    required this.partial,
  });
  final Nutrient nutrient;
  final num? recorded, goal;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final g = goal;
    final current = recorded;
    final hasComplete = current != null && !partial;
    final amount = wellnessNumber(context, current, unit: nutrient.unit);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WellnessValue(
            nutrientLabel(context, nutrient),
            g == null
                ? amount
                : '$amount / ${wellnessNumber(context, g, unit: nutrient.unit)}',
          ),
          if (g != null && g > 0 && hasComplete)
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: (current / g).clamp(0.0, 1.0).toDouble(),
                minHeight: 4,
                backgroundColor: AppColors.divider,
                color: AppHealthStyle.positive,
              ),
            ),
          if (current != null && partial)
            Text(l.metPartial, style: AppHealthStyle.small),
        ],
      ),
    );
  }
}

class _MetabolismTrend extends StatefulWidget {
  const _MetabolismTrend({
    required this.days,
    required this.date,
    required this.showCalories,
  });
  final List<MetabolismDay> days;
  final DateTime date;
  final bool showCalories;

  @override
  State<_MetabolismTrend> createState() => _MetabolismTrendState();
}

class _MetabolismTrendState extends State<_MetabolismTrend> {
  bool _protein = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final protein = _protein || !widget.showCalories;
    final points = <AppHealthPoint>[
      for (final day in widget.days)
        (
          date: day.date,
          value: protein ? day.complete[Nutrient.protein] : day.balance,
        ),
    ];
    final numbers = points.map((point) => point.value).whereType<num>();
    final lo = numbers.fold<num>(0, math.min);
    final hi = numbers.fold<num>(0, math.max);
    return AppGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showCalories)
            AppUnderlineTabs(
              labels: [l.metLoggedBalance, l.metProtein],
              selectedIndex: protein ? 1 : 0,
              onChanged: (index) => setState(() => _protein = index == 1),
            ),
          if (numbers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(l.metNoTrend, style: AppHealthStyle.body),
            )
          else
            AppHealthTrend(
              key: ValueKey(protein),
              points: points,
              selected: widget.date,
              minimum: lo,
              maximum: hi == lo ? lo + 1 : hi,
              unit: protein ? 'g' : 'kcal',
              marker: AppHealthStyle.positive,
              height: 178,
            ),
        ],
      ),
    );
  }
}

class _NutritionSettingsPage extends StatefulWidget {
  const _NutritionSettingsPage({
    required this.settings,
    required this.planTargets,
    required this.save,
  });
  final NutritionSettings settings;
  final Nutrients planTargets;
  final Future<void> Function(NutritionSettings) save;

  @override
  State<_NutritionSettingsPage> createState() => _NutritionSettingsPageState();
}

class _NutritionSettingsPageState extends State<_NutritionSettingsPage> {
  late final _inputs = {
    for (final key in Nutrient.values)
      key: TextEditingController(
        text: widget.settings.targets[key]?.toString() ?? '',
      ),
  };
  late bool _showCalories = widget.settings.showCalories;
  bool _saving = false;

  @override
  void dispose() {
    for (final input in _inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l = context.l10n;
    final values = <Nutrient, num?>{};
    for (final key in Nutrient.values) {
      final text = _inputs[key]!.text.trim();
      final value = double.tryParse(text.replaceAll(',', '.'));
      if (text.isNotEmpty &&
          (value == null ||
              !value.isFinite ||
              value < 1 ||
              value > key.maxTarget)) {
        AppNotice.error(context, l.metTargetInvalid);
        return;
      }
      values[key] = value;
    }
    setState(() => _saving = true);
    try {
      await widget.save(NutritionSettings(Nutrients(values), _showCalories));
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) AppNotice.error(context, l.goalSaveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopScope(
      canPop: !_saving,
      child: AppReferencePage(
        title: l.metTargets,
        body: (inset) => ListView(
          padding: EdgeInsets.fromLTRB(16, inset + 18, 16, 26),
          children: [
            Text(
              widget.planTargets.values.values.any((value) => value != null)
                  ? l.metPlanTargetsNote
                  : l.metTargetsNote,
              style: AppHealthStyle.body,
            ),
            const SizedBox(height: 12),
            AppGradientCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                title: Text(l.metShowCalories),
                value: _showCalories,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _showCalories = value),
              ),
            ),
            const SizedBox(height: 10),
            for (final nutrient in Nutrient.values)
              if (_showCalories || nutrient != Nutrient.calories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppGradientCard(
                    child: switch (widget.planTargets[nutrient]) {
                      final value? => WellnessValue(
                        nutrientLabel(context, nutrient),
                        wellnessNumber(context, value, unit: nutrient.unit),
                      ),
                      null => TextField(
                        enabled: !_saving,
                        controller: _inputs[nutrient],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: nutrientLabel(context, nutrient),
                          suffixText: nutrient.unit,
                        ),
                      ),
                    },
                  ),
                ),
          ],
        ),
        footer: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: AppButton(
            expanded: true,
            label: l.goalSaveChanges,
            loading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ),
      ),
    );
  }
}
