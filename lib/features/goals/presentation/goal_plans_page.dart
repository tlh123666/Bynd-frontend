import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../design_system/components/app_reference_page.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/navigation/app_quick_action_navigation.dart';
import '../data/goal_plans_repository.dart';
import 'goal_plan_copy.dart';
import 'goal_plan_editor.dart';
import 'goal_plan_phases.dart';
import 'goal_questionnaire_page.dart';

class GoalPlansPage extends StatefulWidget {
  const GoalPlansPage({
    this.config,
    this.repository,
    this.onRecord,
    this.onDestinationSelected,
    this.wrapRoute,
    this.initialTemplate,
    super.key,
  });

  final AppConfig? config;
  final GoalPlansRepository? repository;
  final Future<void> Function(BuildContext, String)? onRecord;
  final ValueChanged<int>? onDestinationSelected;
  final Widget Function(Widget)? wrapRoute;
  final String? initialTemplate;

  @override
  State<GoalPlansPage> createState() => _GoalPlansPageState();
}

class _GoalPlansPageState extends State<GoalPlansPage> {
  late final GoalPlansRepository _repository =
      widget.repository ??
      RemoteGoalPlans(ApiClient.configured(config: widget.config));
  late Future<GoalPlans> _plans = _repository.load();

  @override
  void dispose() {
    if (widget.repository == null) _repository.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final request = _repository.load();
    setState(() {
      _plans = request;
    });
    try {
      await request;
    } catch (_) {
      // The page keeps the retry action available for the API error.
    }
  }

  Widget _wrap(Widget child) => widget.wrapRoute?.call(child) ?? child;

  Future<bool> _editor(
    BuildContext context,
    GoalTemplate template, {
    GoalPlan? plan,
    GoalDraft? draft,
  }) async =>
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => _wrap(
            GoalPlanEditor(
              template: template,
              repository: _repository,
              plan: plan,
              draft: draft,
            ),
          ),
        ),
      ) ==
      true;

  Future<bool> _startPlan(BuildContext context, GoalTemplate template) async {
    final repository = _repository;
    if (repository is! GuidedGoalPlans ||
        !GoalQuestionnairePage.supports(template)) {
      return _editor(context, template);
    }
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => _wrap(
              GoalQuestionnairePage(
                template: template,
                repository: repository as GuidedGoalPlans,
                review: (context, draft) =>
                    _editor(context, template, draft: draft),
              ),
            ),
          ),
        ) ==
        true;
  }

  Future<void> _openPlan(GoalPlans plans, GoalPlan plan) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _wrap(_detail(plans, plan))),
    );
    await _reload();
  }

  Widget _detail(GoalPlans plans, GoalPlan plan) => _PlanDetail(
    plan: plan,
    template: plans.template(plan.template),
    repository: _repository,
    onRecord: widget.onRecord,
    onDestinationSelected: widget.onDestinationSelected,
    wrapRoute: _wrap,
  );

  Future<void> _newGoal(GoalPlans plans) async {
    final active = await Navigator.of(context).push<GoalPlan>(
      MaterialPageRoute(
        builder: (routeContext) => _wrap(
          _GoalChooser(
            plans: plans,
            openActive: (plan) => Navigator.pop(routeContext, plan),
            editor: (context, template) async {
              if (await _startPlan(context, template) && routeContext.mounted) {
                Navigator.pop(routeContext);
              }
            },
          ),
        ),
      ),
    );
    if (mounted && active != null) {
      await _openPlan(plans, active);
      return;
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return FutureBuilder<GoalPlans>(
      future: _plans,
      builder: (context, snapshot) {
        final plans = snapshot.data;
        if (plans == null) {
          return AppReferencePage(
            title: l.goals,
            body: (_) => Center(
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.goalLoadError, style: AppHealthStyle.body),
                        const SizedBox(height: 12),
                        AppGlassPill(label: l.homeRetry, onPressed: _reload),
                      ],
                    )
                  : const AppLoadingIndicator(),
            ),
          );
        }
        final initialTemplate = widget.initialTemplate;
        final focused = plans.templates
            .where((template) => template.key == initialTemplate)
            .firstOrNull;
        if (focused != null) {
          final active = plans.active
              .where((plan) => plan.template == focused.key)
              .firstOrNull;
          if (active != null) return _detail(plans, active);
        }
        if (plans.active.isEmpty || focused != null) {
          return _GoalChooser(
            plans: focused == null ? plans : GoalPlans([focused], const []),
            openActive: (plan) => _openPlan(plans, plan),
            editor: (context, template) async {
              if (await _startPlan(context, template)) await _reload();
            },
          );
        }
        return _GoalDock(
          onDestinationSelected: widget.onDestinationSelected,
          build: (dock) => AppReferencePage(
            title: l.goals,
            background: const _GoalPhoto(),
            footer: dock,
            trailing: IconButton(
              tooltip: l.goalOptions,
              icon: const Icon(Icons.more_horiz),
              onPressed: () => _newGoal(plans),
            ),
            body: (inset) => RefreshIndicator(
              edgeOffset: inset,
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, inset + 62, 16, 30),
                children: [
                  Text(
                    l.goalActiveCount(plans.active.length),
                    style: AppHealthStyle.small,
                  ),
                  const SizedBox(height: 8),
                  Text(l.goalYourGoals, style: AppHealthStyle.title),
                  const SizedBox(height: 12),
                  Text(
                    l.goalHeroSummary,
                    style: AppHealthStyle.body.copyWith(fontSize: 17),
                  ),
                  const SizedBox(height: 30),
                  Text(l.goalOngoing, style: AppHealthStyle.section),
                  const SizedBox(height: 10),
                  for (final plan in plans.active)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _PlanCard(
                        plan: plan,
                        template: plans.template(plan.template),
                        onTap: () => _openPlan(plans, plan),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GoalChooser extends StatefulWidget {
  const _GoalChooser({
    required this.plans,
    required this.editor,
    required this.openActive,
  });
  final GoalPlans plans;
  final Future<void> Function(BuildContext, GoalTemplate) editor;
  final ValueChanged<GoalPlan> openActive;

  @override
  State<_GoalChooser> createState() => _GoalChooserState();
}

class _GoalChooserState extends State<_GoalChooser> {
  GoalTemplate? _selection;
  bool _opening = false;

  Future<void> _continue(GoalTemplate template) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await widget.editor(context, template);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final available = widget.plans.templates;
    final selected = _selection;
    final active = {
      for (final item in widget.plans.active) item.template: item,
    };
    return AppReferencePage(
      title: l.goals,
      body: (inset) => ListView(
        padding: EdgeInsets.fromLTRB(16, inset + 14, 16, 24),
        children: [
          Text(
            active.isEmpty ? l.goalChoose : l.goalChooseNext,
            style: AppHealthStyle.title,
          ),
          const SizedBox(height: 22),
          _choices(available.where((item) => !item.premium), active),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: Text(l.goalAtlasPlan, style: AppHealthStyle.section),
              ),
              Text(
                'PREMIUM',
                style: AppHealthStyle.legend.copyWith(
                  color: AppHealthStyle.attention,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _choices(available.where((item) => item.premium), active),
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: AppButton(
          expanded: true,
          height: 48,
          label: selected?.premium == true ? l.goalAtlasAsk : l.goalContinue,
          onPressed: selected == null || _opening
              ? null
              : () => _continue(selected),
        ),
      ),
    );
  }

  Widget _choices(
    Iterable<GoalTemplate> options,
    Map<String, GoalPlan> active,
  ) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final l = context.l10n;
        final scale = MediaQuery.textScalerOf(context).scale(15);
        final width = bounds.maxWidth < 300 || scale > 22
            ? bounds.maxWidth
            : (bounds.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final template in options)
              SizedBox(
                width: width,
                child: Semantics(
                  selected: _selection?.key == template.key,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: _selection?.key == template.key
                          ? Border.all(color: AppColors.textPrimary)
                          : null,
                    ),
                    child: AppGradientCard(
                      color: AppHealthStyle.surface,
                      borderRadius: BorderRadius.circular(18),
                      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                      onTap: _opening
                          ? null
                          : () {
                              if (active[template.key] case final plan?) {
                                widget.openActive(plan);
                              } else {
                                setState(() => _selection = template);
                              }
                            },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 88),
                        child: _ChoiceLabel(
                          template: template,
                          active: active.containsKey(template.key),
                          activeLabel: l.goalAlreadyActive,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ChoiceLabel extends StatelessWidget {
  const _ChoiceLabel({
    required this.template,
    required this.active,
    required this.activeLabel,
  });
  final GoalTemplate template;
  final bool active;
  final String activeLabel;

  @override
  Widget build(BuildContext context) {
    final copy = goalTemplateCopy(context, template.key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              copy.icon,
              size: 21,
              color: template.premium
                  ? AppHealthStyle.attention
                  : AppColors.textSecondary,
            ),
            if (active) ...[
              const Spacer(),
              Flexible(
                child: Text(
                  context.l10n.goalActive,
                  style: AppHealthStyle.legend,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          copy.name,
          style: AppHealthStyle.body.copyWith(
            color: AppColors.textPrimary,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 3),
        Text(active ? activeLabel : copy.hint, style: AppHealthStyle.small),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.template, this.onTap});
  final GoalPlan plan;
  final GoalTemplate template;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final copy = goalTemplateCopy(context, template.key);
    final hasData = plan.progress.any(
      (row) => row.days.any((day) => day.value != null),
    );
    return AppGradientCard(
      onTap: onTap,
      color: AppColors.glassLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(copy.icon, size: 17, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(child: Text(copy.name, style: AppHealthStyle.body)),
              Text(
                l.goalWeek(plan.week).toUpperCase(),
                style: AppHealthStyle.legend.copyWith(
                  color: template.premium
                      ? AppHealthStyle.attention
                      : AppHealthStyle.positive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasData ? '${plan.percent}%' : '—',
            style: AppHealthStyle.hero.copyWith(fontSize: 36),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: (plan.percent / 100).clamp(0, 1),
              minHeight: 3,
              color: AppHealthStyle.positive,
              backgroundColor: AppColors.glassLow,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasData ? l.goalPercent(plan.percent) : l.goalNoData,
            style: AppHealthStyle.small,
          ),
        ],
      ),
    );
  }
}

class _PlanDetail extends StatefulWidget {
  const _PlanDetail({
    required this.plan,
    required this.template,
    required this.repository,
    this.onRecord,
    this.onDestinationSelected,
    required this.wrapRoute,
  });
  final GoalPlan plan;
  final GoalTemplate template;
  final GoalPlansRepository repository;
  final Future<void> Function(BuildContext, String)? onRecord;
  final ValueChanged<int>? onDestinationSelected;
  final Widget Function(Widget) wrapRoute;

  @override
  State<_PlanDetail> createState() => _PlanDetailState();
}

class _PlanDetailState extends State<_PlanDetail> {
  late GoalPlan _plan = widget.plan;
  bool _busy = false;

  Future<void> _refresh() async {
    try {
      final plans = await widget.repository.load();
      if (!mounted) return;
      final plan = plans.active
          .where((item) => item.id == _plan.id)
          .firstOrNull;
      if (plan == null) {
        Navigator.pop(context);
      } else {
        setState(() => _plan = plan);
      }
    } catch (_) {
      if (mounted) AppNotice.error(context, context.l10n.goalLoadError);
    }
  }

  Future<void> _options() async {
    final l = context.l10n;
    final action = await showAppContentSheet<String>(
      context,
      (sheet) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            title: Text(l.goalEdit),
            onTap: () => Navigator.pop(sheet, 'edit'),
          ),
          ListTile(
            title: Text(
              l.goalEnd,
              style: const TextStyle(color: AppHealthStyle.low),
            ),
            onTap: () => Navigator.pop(sheet, 'end'),
          ),
        ],
      ),
      heightFactor: .27,
      glass: true,
    );
    if (!mounted || action == null) return;
    if (action == 'edit') {
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => widget.wrapRoute(
            GoalPlanEditor(
              template: widget.template,
              repository: widget.repository,
              plan: _plan,
            ),
          ),
        ),
      );
      if (saved == true && mounted) await _refresh();
      return;
    }
    final confirmed = await AppConfirmationSheet.show(
      context,
      title: l.goalEnd,
      message: l.goalEndBody,
      confirmLabel: l.goalEnd,
      cancelLabel: l.authCancel,
      danger: true,
    );
    if (!mounted || !confirmed) return;
    setState(() => _busy = true);
    try {
      await widget.repository.end(_plan.id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) AppNotice.error(context, l.goalSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final template = widget.template;
    final copy = goalTemplateCopy(context, template.key);
    final recorder = widget.onRecord;
    final chart = _plan.progress.where((row) {
      final metric = template.metric(row.target.key);
      return metric.direction != 'record' &&
          metric.direction != 'by' &&
          row.days.any((day) => day.value != null);
    }).firstOrNull;
    return PopScope(
      canPop: !_busy,
      child: _GoalDock(
        onDestinationSelected: _busy ? null : widget.onDestinationSelected,
        build: (dock) => AppReferencePage(
          title: copy.name,
          footer: dock,
          trailing: IconButton(
            tooltip: l.goalOptions,
            onPressed: _busy ? null : _options,
            icon: const Icon(Icons.more_horiz),
          ),
          body: (inset) => RefreshIndicator(
            edgeOffset: inset,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16, inset + 16, 16, 32),
              children: [
                _PlanCard(plan: _plan, template: template),
                if (_plan.setup case final setup?) ...[
                  const SizedBox(height: 24),
                  GoalPlanPhases(
                    setup: setup,
                    template: template.key,
                    week: _plan.week,
                  ),
                ],
                if (chart != null) ...[
                  const SizedBox(height: 12),
                  _PlanTrend(chart, metric: template.metric(chart.target.key)),
                ],
                const SizedBox(height: 28),
                Text(l.goalWeekProgress, style: AppHealthStyle.section),
                const SizedBox(height: 10),
                for (final progress in _plan.progress)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _ProgressRow(
                      progress: progress,
                      metric: template.metric(progress.target.key),
                      onRecord:
                          recorder != null &&
                              const {
                                'weight',
                                'pauses',
                                'dose',
                                'cycle_log',
                                'water',
                                'meals',
                                'workouts',
                              }.contains(progress.target.key)
                          ? () async {
                              await recorder(context, progress.target.key);
                              if (mounted) await _refresh();
                            }
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanTrend extends StatelessWidget {
  const _PlanTrend(this.progress, {required this.metric});
  final GoalProgress progress;
  final GoalMetric metric;

  @override
  Widget build(BuildContext context) => AppGradientCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          goalMetricLabel(context, metric.key),
          style: AppHealthStyle.section,
        ),
        const SizedBox(height: 10),
        AppHealthTrend(
          points: [
            for (final day in progress.days) (date: day.date, value: day.value),
          ],
          selected: progress.days.lastWhere((day) => day.value != null).date,
          minimum: 0,
          maximum: progress.target.value,
          marker: AppHealthStyle.positive,
          height: 172,
          unit: switch (metric.unit) {
            'minutes' => 'min',
            'ml' => 'ml',
            _ => '',
          },
        ),
      ],
    ),
  );
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.progress,
    required this.metric,
    this.onRecord,
  });
  final GoalProgress progress;
  final GoalMetric metric;
  final VoidCallback? onRecord;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return AppGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goalMetricLabel(context, metric.key),
                  style: AppHealthStyle.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l.goalDaysDone(progress.finished, progress.target.days),
                  style: AppHealthStyle.small,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          Text(
            goalTargetLabel(context, metric, progress.target),
            style: AppHealthStyle.small,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final day in progress.days)
                Expanded(
                  child: _DayProgress(
                    day: day,
                    metric: metric,
                    weekday: DateFormat.E(locale).format(day.date),
                  ),
                ),
            ],
          ),
          if (onRecord != null)
            TextButton(onPressed: onRecord, child: Text(l.goalRecord)),
        ],
      ),
    );
  }
}

class _DayProgress extends StatelessWidget {
  const _DayProgress({
    required this.day,
    required this.metric,
    required this.weekday,
  });
  final GoalDay day;
  final GoalMetric metric;
  final String weekday;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = switch (day.met) {
      true => l.goalTargetReached,
      false => l.goalTargetMissed,
      null => l.goalNoDataDay,
    };
    final value = day.value;
    final date = MaterialLocalizations.of(context).formatMediumDate(day.date);
    final label = [
      date,
      status,
      if (value != null) goalMetricValue(context, metric, value),
    ].join(' · ');
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Column(
          children: [
            Icon(
              switch (day.met) {
                true => Icons.check_circle_outline,
                false => Icons.radio_button_unchecked,
                null => Icons.remove,
              },
              size: 17,
              color: day.met == true
                  ? AppHealthStyle.positive
                  : AppColors.textMuted,
            ),
            const SizedBox(height: 5),
            Text(
              weekday,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: AppHealthStyle.legend,
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalPhoto extends StatelessWidget {
  const _GoalPhoto();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: SizedBox(
      width: 520,
      height: MediaQuery.sizeOf(context).height * .9,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white54, Colors.white, Colors.transparent],
          stops: [0, .22, 1],
        ).createShader(bounds),
        child: Image.asset(
          'assets/images/site-goals-running.webp',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -.4),
        ),
      ),
    ),
  );
}

class _GoalDock extends StatefulWidget {
  const _GoalDock({required this.build, this.onDestinationSelected});
  final Widget Function(Widget?) build;
  final ValueChanged<int>? onDestinationSelected;

  @override
  State<_GoalDock> createState() => _GoalDockState();
}

class _GoalDockState extends State<_GoalDock> {
  final _key = GlobalKey();
  Rect? _origin;

  @override
  Widget build(BuildContext context) {
    final onSelected = widget.onDestinationSelected;
    final origin = _origin;
    if (onSelected == null) return widget.build(null);
    return PopScope(
      canPop: origin == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && origin != null) setState(() => _origin = null);
      },
      child: Stack(
        children: [
          widget.build(
            AppBottomNav(
              selectedIndex: null,
              moreButtonKey: _key,
              moreOpen: origin != null,
              onDestinationSelected: onSelected,
              onMorePressed: () {
                final box = _key.currentContext?.findRenderObject();
                if (box is RenderBox && box.hasSize) {
                  setState(
                    () => _origin = box.localToGlobal(Offset.zero) & box.size,
                  );
                }
              },
            ),
          ),
          if (origin != null)
            Positioned.fill(
              child: AppQuickActionsOverlay(
                origin: origin,
                onClose: () => setState(() => _origin = null),
                onActionSelected: (action) {
                  if (AppQuickActionNavigation.open(
                    context,
                    action,
                    onDestinationSelected: onSelected,
                  )) {
                    setState(() => _origin = null);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}
