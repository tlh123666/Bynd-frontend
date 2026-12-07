import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../design_system/components/app_reference_page.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../membership/presentation/pages/subscription_page.dart';
import '../data/goal_plans_repository.dart';
import 'goal_plan_copy.dart';
import 'goal_plan_phases.dart';

class GoalPlanEditor extends StatefulWidget {
  const GoalPlanEditor({
    required this.template,
    required this.repository,
    this.plan,
    this.draft,
    super.key,
  });

  final GoalTemplate template;
  final GoalPlansRepository repository;
  final GoalPlan? plan;
  final GoalDraft? draft;

  @override
  State<GoalPlanEditor> createState() => _GoalPlanEditorState();
}

class _GoalPlanEditorState extends State<GoalPlanEditor> {
  late final Map<String, GoalTarget> _targets = {
    if (widget.plan case final plan?)
      for (final row in plan.progress) row.target.key: row.target
    else if (widget.draft case final draft?)
      for (final target in draft.targets) target.key: target
    else if (widget.template.key != 'meu')
      for (final metric in widget.template.metrics)
        if (!metric.usesNumericInput) metric.key: metric.defaultTarget,
  };
  late bool _preview = widget.draft != null;
  bool _saving = false;
  bool _premiumLocked = false;

  void _toggle(GoalMetric metric, bool enabled) {
    if (enabled && _targets.length == 4) {
      AppNotice.error(context, context.l10n.goalPickLimit);
      return;
    }
    if (enabled && metric.usesNumericInput) {
      _editTarget(metric, metric.defaultTarget);
      return;
    }
    setState(() {
      if (enabled) {
        _targets[metric.key] = metric.defaultTarget;
      } else {
        _targets.remove(metric.key);
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    var saved = false;
    try {
      final targets = [
        for (final metric in widget.template.metrics) ?_targets[metric.key],
      ];
      if (widget.plan case final plan?) {
        await widget.repository.edit(plan.id, targets);
      } else if (widget.draft case final draft?) {
        final repository = widget.repository as GuidedGoalPlans;
        await repository.startGuided(widget.template, targets, draft.setup);
      } else {
        await widget.repository.start(widget.template, targets);
      }
      saved = true;
    } catch (error) {
      if (mounted) {
        if (widget.template.premium &&
            error is ApiException &&
            (error.statusCode == 403 || error.statusCode == 402)) {
          setState(() => _premiumLocked = true);
        } else {
          AppNotice.error(context, context.l10n.goalSaveError);
        }
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted && saved) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final template = widget.template;
    final copy = goalTemplateCopy(context, template.key);
    final metrics = template.metrics;
    return PopScope(
      canPop: !_saving && (!_preview || widget.draft != null),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_saving && _preview) {
          setState(() {
            _preview = false;
            _premiumLocked = false;
          });
        }
      },
      child: AppReferencePage(
        title: _preview ? l.goalYourPlan : copy.name,
        body: (inset) => ListView(
          key: ValueKey(_preview),
          padding: EdgeInsets.fromLTRB(16, inset + 24, 16, 32),
          children: [
            Icon(copy.icon, size: 28, color: AppColors.textSecondary),
            const SizedBox(height: 14),
            Text(
              _preview ? copy.name : l.goalConfigure,
              style: AppHealthStyle.title,
            ),
            const SizedBox(height: 8),
            Text(
              _preview
                  ? (widget.draft != null
                        ? l.goalSetupReview
                        : l.goalPlanSummary)
                  : l.goalConfigureHint,
              style: AppHealthStyle.body,
            ),
            if (template.key == 'nut' && metrics.any((m) => m.usesNumericInput))
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  l.goalNutritionTargetsNote,
                  style: AppHealthStyle.small,
                ),
              ),
            const SizedBox(height: 26),
            Text(l.goalMetrics, style: AppHealthStyle.section),
            const SizedBox(height: 10),
            for (final metric in metrics)
              if (!_preview || _targets.containsKey(metric.key))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _preview
                      ? AppGradientCard(
                          child: _targetSummary(
                            context,
                            metric,
                            _targets[metric.key]!,
                          ),
                        )
                      : _metricCard(metric),
                ),
            if (_premiumLocked)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(l.goalPremiumRequired, style: AppHealthStyle.body),
              ),
            if ((widget.draft?.setup ?? widget.plan?.setup) case final setup?
                when _preview) ...[
              const SizedBox(height: 24),
              GoalPlanPhases(setup: setup, template: template.key),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: AppGlassPill(
                  label: l.goalEdit,
                  onPressed: () {
                    if (!_saving) setState(() => _preview = false);
                  },
                ),
              ),
            ],
          ],
        ),
        footer: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: AppButton(
            expanded: true,
            height: 48,
            loading: _saving,
            label: _premiumLocked
                ? l.goalSubscription
                : !_preview
                ? l.goalContinue
                : widget.plan == null
                ? l.goalStart
                : l.goalSaveChanges,
            onPressed: _saving || _targets.isEmpty
                ? null
                : _premiumLocked
                ? () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => const SubscriptionPage(),
                      ),
                    );
                    if (mounted) setState(() => _premiumLocked = false);
                  }
                : _preview
                ? _save
                : () => setState(() => _preview = true),
          ),
        ),
      ),
    );
  }

  Widget _metricCard(GoalMetric metric) {
    final target = _targets[metric.key];
    return AppGradientCard(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: target == null
                  ? () => _toggle(metric, true)
                  : () => _editTarget(metric, target),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: target == null
                    ? Text(
                        goalMetricLabel(context, metric.key),
                        style: AppHealthStyle.body,
                      )
                    : _targetSummary(context, metric, target),
              ),
            ),
          ),
          Switch(
            value: target != null,
            onChanged: (value) => _toggle(metric, value),
          ),
        ],
      ),
    );
  }

  Future<void> _editTarget(GoalMetric metric, GoalTarget target) async {
    final result = await showAppContentSheet<GoalTarget>(
      context,
      (_) => _GoalTargetSheet(metric: metric, initial: target),
      glass: true,
      heightFactor: .66,
    );
    if (mounted && result != null) {
      setState(() => _targets[metric.key] = result);
    }
  }
}

Widget _targetSummary(
  BuildContext context,
  GoalMetric metric,
  GoalTarget target,
) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      goalMetricLabel(context, metric.key),
      style: AppHealthStyle.body.copyWith(color: AppColors.textPrimary),
    ),
    Text(
      '${goalTargetLabel(context, metric, target)} · ${context.l10n.goalDays(target.days)}',
      style: AppHealthStyle.small,
    ),
  ],
);

class _GoalTargetSheet extends StatefulWidget {
  const _GoalTargetSheet({required this.metric, required this.initial});
  final GoalMetric metric;
  final GoalTarget initial;

  @override
  State<_GoalTargetSheet> createState() => _GoalTargetSheetState();
}

class _GoalTargetSheetState extends State<_GoalTargetSheet> {
  late double _value = widget.initial.value;
  late int _days = widget.initial.days;
  late final _input = TextEditingController(
    text: widget.initial.value < widget.metric.minimum
        ? ''
        : widget.initial.value.toString(),
  );

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _save() {
    final metric = widget.metric;
    final value = metric.usesNumericInput
        ? double.tryParse(_input.text.trim().replaceAll(',', '.'))
        : _value;
    if (value == null ||
        !value.isFinite ||
        value < metric.minimum ||
        value > metric.maximum) {
      AppNotice.error(context, context.l10n.metTargetInvalid);
      return;
    }
    final steps = (value - metric.minimum) / metric.increment;
    if ((steps - steps.round()).abs() > 1e-6) {
      AppNotice.error(context, context.l10n.metTargetInvalid);
      return;
    }
    Navigator.pop(context, GoalTarget(metric.key, value, _days));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final metric = widget.metric;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
      children: [
        AppDetailHeader(
          title: goalMetricLabel(context, metric.key),
          onClose: () => Navigator.pop(context),
        ),
        if (metric.usesNumericInput)
          TextField(
            controller: _input,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: goalMetricLabel(context, metric.key),
              suffixText: metric.unit,
            ),
          )
        else if (metric.canChangeValue) ...[
          Text(
            goalMetricValue(context, metric, _value),
            textAlign: TextAlign.center,
            style: AppHealthStyle.hero,
          ),
          Slider(
            min: metric.minimum,
            max: metric.maximum,
            divisions: ((metric.maximum - metric.minimum) / metric.increment)
                .round(),
            value: _value,
            onChanged: (value) => setState(() {
              _value =
                  metric.minimum +
                  ((value - metric.minimum) / metric.increment).round() *
                      metric.increment;
            }),
          ),
        ],
        const SizedBox(height: 12),
        Text(l.goalDays(_days), style: AppHealthStyle.body),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (var day = 1; day <= 7; day++)
              ChoiceChip(
                label: Text('$day'),
                selected: _days == day,
                onSelected: (_) => setState(() => _days = day),
              ),
          ],
        ),
        const SizedBox(height: 20),
        AppButton(label: l.goalSaveChanges, onPressed: _save),
      ],
    );
  }
}
