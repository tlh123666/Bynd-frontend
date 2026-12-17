part of 'activity_live_dashboard.dart';

class _LoadPage extends StatelessWidget {
  const _LoadPage({
    required this.time,
    required this.pulse,
    required this.target,
    required this.plan,
  });
  final String time;
  final _LivePulse pulse;
  final int? target;
  final TrainingGoal? plan;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final load = pulse.load;
    final goal = plan;
    final projected = load == null ? null : goal?.projected(load);
    final status = projected == null || goal == null
        ? '—'
        : projected < goal.low
        ? s.liveBelowGoal
        : projected > goal.high
        ? s.liveAboveGoal
        : s.liveInGoal;
    final range = goal == null
        ? s.liveTargetUnavailable
        : '${goal.low}–${goal.high}';
    final hint = load == null
        ? s.liveNoLoad
        : target == null
        ? s.liveEstimate
        : load >= target!
        ? s.liveGoalReached
        : s.liveRemainingLoad(target! - load);
    double fraction(int n) => goal == null || goal.current >= 100
        ? 0
        : ((n - goal.current) / (100 - goal.current)).clamp(0, 1).toDouble();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.liveLoad.toUpperCase(),
            style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  load?.toString() ?? '—',
                  style: AppTypography.signalValue.copyWith(
                    fontSize: 44,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                if (target != null)
                  Text(
                    '  ${s.liveOfGoal(target!)}',
                    style: AppTypography.page.copyWith(
                      fontSize: 24,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            children: [
              if (projected != null)
                Text(
                  status,
                  style: AppTypography.kicker.copyWith(
                    color: AppColors.signalAttention,
                  ),
                ),
              Text(
                hint,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (_, c) => Stack(
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.glassBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                if (goal != null)
                  Positioned(
                    left: fraction(goal.low) * c.maxWidth,
                    right: (1 - fraction(goal.high)) * c.maxWidth,
                    child: const ColoredBox(
                      color: AppColors.textInactive,
                      child: SizedBox(height: 6),
                    ),
                  ),
                if (load != null)
                  Container(
                    width: c.maxWidth * load / 100,
                    height: 6,
                    color: AppColors.textPrimary,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('0', style: AppTypography.caption),
              if (goal != null && goal.current < 100)
                Text(
                  '${(fraction(goal.low) * 100).round()}–${(fraction(goal.high) * 100).round()}',
                  style: AppTypography.caption,
                ),
              Text('100', style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: 18),
          ActivityHeartRateChart(
            samples: pulse.trace,
            now: pulse.now,
            maxGap: const Duration(seconds: 10),
          ),
          const SizedBox(height: 12),
          _ActivityMetricRow(
            label: s.liveDayLoad,
            subtitle: projected == null ? null : s.liveWithWorkout,
            value: projected == null
                ? goal?.current.toString() ?? '—'
                : '${goal!.current} → $projected',
          ),
          _ActivityMetricRow(
            label: s.liveDayTarget,
            subtitle: range,
            value: status,
          ),
          _ActivityMetricRow(
            label: s.liveTime,
            subtitle: s.liveWorkoutDuration,
            value: time,
            showDivider: false,
          ),
        ],
      ),
    );
  }
}
