import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/home_models.dart';
import 'home_section_header.dart';

class HomeGoalSection extends StatefulWidget {
  const HomeGoalSection({
    required this.snapshot,
    required this.onOpenSleep,
    required this.onOpenEnergy,
    super.key,
  });

  final HomeSnapshot snapshot;
  final VoidCallback onOpenSleep, onOpenEnergy;

  @override
  State<HomeGoalSection> createState() => _HomeGoalSectionState();
}

class _HomeGoalSectionState extends State<HomeGoalSection> {
  int? _selected;

  List<_Goal> _goals(BuildContext context) {
    final l = context.l10n;
    final s = widget.snapshot;
    final feed = s.feed;
    final plan = feed.bedtime;
    return [
      if (feed.stepTarget case final int target)
        _Goal(
          l.homeSupportGoal,
          Icons.directions_walk,
          HomeSignal.steps,
          target,
          s.measurement(HomeSignal.steps).value,
          widget.onOpenEnergy,
        ),
      if (feed.activeTarget case final int target)
        _Goal(
          l.homeMoveGoal,
          Icons.bolt_outlined,
          HomeSignal.activeMinutes,
          target,
          s.measurement(HomeSignal.activeMinutes).value,
          widget.onOpenEnergy,
        ),
      if (feed.sleepTarget case final int target)
        _Goal(
          l.healthGroupSleep,
          Icons.bedtime_outlined,
          HomeSignal.sleep,
          target,
          s.measurement(HomeSignal.sleep).value,
          widget.onOpenSleep,
        ),
      if (plan != null)
        _Goal(
          plan.title ??
              l.homeGoalBedtime(
                MaterialLocalizations.of(context).formatTimeOfDay(
                  TimeOfDay(hour: plan.hour, minute: plan.minute),
                ),
              ),
          Icons.nightlight_outlined,
          null,
          null,
          null,
          widget.onOpenSleep,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final goals = _goals(context);
    final selected = _selected != null && _selected! < goals.length
        ? _selected!
        : goals.length - 1;
    return Column(
      children: [
        HomeSectionHeader(
          title: l.homeRecommendation,
          iconAsset: 'assets/icons/site/home-goals-title.svg',
          onViewAll: () => showAppContentSheet<void>(
            context,
            (sheetContext) => ListView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
              children: [
                Text(l.homeRecommendation, style: AppHomeStyle.section),
                const SizedBox(height: 14),
                if (goals.isEmpty)
                  AppButton(
                    label: l.homeGoalConfigure,
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      widget.onOpenSleep();
                    },
                  ),
                for (final goal in goals) ...[
                  _goalCard(
                    context,
                    goal,
                    expanded: true,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      goal.onOpen();
                    },
                  ),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppHomeStyle.edge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (goals.isEmpty)
                _goalCard(
                  context,
                  _Goal(
                    l.homeGoalNoData,
                    Icons.bedtime_outlined,
                    null,
                    null,
                    null,
                    widget.onOpenSleep,
                  ),
                  expanded: false,
                ),
              for (final (i, goal) in goals.indexed) ...[
                _goalCard(
                  context,
                  goal,
                  expanded: selected == i,
                  onTap: () {
                    if (selected == i) {
                      goal.onOpen();
                    } else {
                      setState(() => _selected = i);
                    }
                  },
                ),
                if (i != goals.length - 1) const SizedBox(height: 6),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _goalCard(
    BuildContext context,
    _Goal goal, {
    required bool expanded,
    VoidCallback? onTap,
  }) {
    final l = context.l10n;
    final signal = goal.signal;
    final target = goal.target;
    final value = goal.value;
    final current = signal?.format(value, l.localeName) ?? '';
    final limit = signal?.format(target, l.localeName) ?? '';
    return Material(
      color: AppHomeStyle.panel,
      borderRadius: BorderRadius.circular(AppHomeStyle.radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? goal.onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(goal.icon, color: AppColors.textSecondary, size: 15),
                  const SizedBox(width: 9),
                  Expanded(child: Text(goal.label, style: AppHomeStyle.label)),
                  if (!expanded && target != null)
                    Flexible(
                      child: Text(
                        '$current / $limit',
                        style: AppHomeStyle.label,
                        textAlign: TextAlign.end,
                      ),
                    ),
                ],
              ),
              if (expanded) ...[
                const SizedBox(height: 8),
                if (value != null && target != null) ...[
                  Text('$current / $limit', style: AppHomeStyle.section),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: (value / target).clamp(0.0, 1.0).toDouble(),
                      backgroundColor: AppHomeStyle.divider,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ] else
                  Text(
                    target == null ? l.homeGoalBedtimeHint : l.homeSyncGoal,
                    style: AppHomeStyle.label,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Goal {
  const _Goal(
    this.label,
    this.icon,
    this.signal,
    this.target,
    this.value,
    this.onOpen,
  );
  final String label;
  final IconData icon;
  final HomeSignal? signal;
  final int? target;
  final num? value;
  final VoidCallback onOpen;
}
