part of 'activity_live_dashboard.dart';

/// 未选择计划时展示自由训练入口；动作只能由用户主动添加。
class _FreeStrengthPage extends StatelessWidget {
  const _FreeStrengthPage();

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.liveFreeWorkout,
            style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 24),
          Text(s.liveFreeQuestion, style: AppTypography.page),
          const SizedBox(height: 8),
          Text(
            s.liveFreeHint,
            style: AppTypography.body.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// 仅记录当前页面内用户完成的组数，不修改原始训练模板。
class _StrengthPage extends StatelessWidget {
  const _StrengthPage({
    required this.plan,
    required this.exerciseIndex,
    required this.setIndex,
    required this.completedSets,
  });

  final LocalWorkoutPlan plan;
  final int exerciseIndex, setIndex, completedSets;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final complete = exerciseIndex >= plan.exercises.length;
    final item = complete ? null : plan.exercises[exerciseIndex];
    final next = exerciseIndex + 1 < plan.exercises.length
        ? plan.exercises[exerciseIndex + 1]
        : null;
    final locale = Localizations.localeOf(context).toString();
    final number = NumberFormat.decimalPattern(locale);
    var remaining = completedSets;
    var totalWeight = 0.0;
    for (final exercise in plan.exercises) {
      for (final set in exercise.sets) {
        if (remaining <= 0) break;
        if (exercise.exercise.unit == 'reps' && !exercise.exercise.bodyweight) {
          totalWeight += set.amount * set.weight;
        }
        remaining--;
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              complete
                                  ? s.liveStrengthComplete.toUpperCase()
                                  : s
                                        .liveStrengthProgress(
                                          exerciseIndex + 1,
                                          plan.exercises.length,
                                        )
                                        .toUpperCase(),
                              style: AppTypography.kicker.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          Flexible(
                            child: TextButton(
                              onPressed: () => AppFrostedModalSheet.show<void>(
                                context,
                                builder: (context) => SafeArea(
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: plan.exercises.length,
                                    itemBuilder: (context, index) => ListTile(
                                      leading: ExerciseAnatomy(
                                        exercise:
                                            plan.exercises[index].exercise,
                                        size: 40,
                                      ),
                                      title: Text(
                                        plan.exercises[index].exercise.name,
                                        style: AppTypography.body,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              child: Text(
                                s.liveViewExercises,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (item != null) ...[
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            ExerciseAnatomy(
                              exercise: item.exercise,
                              size: 96,
                              animate: true,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.exercise.name,
                                    style: AppTypography.page.copyWith(
                                      fontSize: 26,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.exercise.muscles.take(2).join(' · '),
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            for (var i = 0; i < item.sets.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 5),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: i <= setIndex
                                              ? AppColors.textSecondary
                                              : Colors.white12,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                      if (item.sets.length <= 5) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          '${s.workoutSet} ${i + 1}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.caption.copyWith(
                                            color: i == setIndex
                                                ? AppColors.textPrimary
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (item.sets.length > 5) ...[
                          const SizedBox(height: 12),
                          Text(
                            '${s.workoutSet} ${setIndex + 1}',
                            style: AppTypography.caption,
                          ),
                        ],
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          decoration: const BoxDecoration(
                            border: Border.symmetric(
                              horizontal: BorderSide(color: Colors.white12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${s.workoutSet} ${setIndex + 1}',
                                  style: AppTypography.body,
                                ),
                              ),
                              Text(
                                item.exercise.unit == 'reps'
                                    ? (item.exercise.bodyweight
                                          ? '${item.sets[setIndex].amount}'
                                          : '${item.sets[setIndex].amount} × ${number.format(item.sets[setIndex].weight)} kg')
                                    : '${item.sets[setIndex].amount} ${item.exercise.unit == 'seg' ? 's' : s.liveMinutes}',
                                style: AppTypography.body,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                AppFrostedSurface.modalSheet(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    child: Column(
                      children: [
                        Container(
                          width: 34,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.textMuted,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0x18ffffff),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.favorite_border,
                                    color: Color(0xffed8881),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text('— bpm', style: AppTypography.body),
                                  const Spacer(),
                                  Flexible(
                                    child: Text(
                                      s.liveNoSensor,
                                      textAlign: TextAlign.end,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const LinearProgressIndicator(
                                value: 0,
                                backgroundColor: Colors.white12,
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  next == null
                                      ? s.liveStrengthNoNext
                                      : '${s.liveStrengthNext}: ${next.exercise.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _Metrics(
                                items: [
                                  (
                                    s.liveStrengthSets,
                                    '$completedSets/${plan.setCount}',
                                  ),
                                  (
                                    s.weight,
                                    '${number.format(totalWeight)} kg',
                                  ),
                                  (s.liveCalories, '—'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
