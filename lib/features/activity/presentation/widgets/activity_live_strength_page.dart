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
          const SizedBox(height: 10),
          Text(
            s.liveFreeQuestion,
            style: AppTypography.page.copyWith(fontSize: 28),
          ),
          const SizedBox(height: 6),
          Text(
            s.liveFreeHint,
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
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
    required this.onAdd,
    required this.onEditSet,
  });

  final LocalWorkoutPlan plan;
  final int exerciseIndex, setIndex, completedSets;
  final VoidCallback? onAdd;
  final VoidCallback onEditSet;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final complete = exerciseIndex >= plan.exercises.length;
    final item = complete ? null : plan.exercises[exerciseIndex];
    final locale = Localizations.localeOf(context).toString();
    final number = NumberFormat.decimalPattern(locale);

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
                              onPressed: () async {
                                final add =
                                    await AppFrostedModalSheet.show<bool>(
                                      context,
                                      builder: (sheetContext) => SafeArea(
                                        child: ListView.builder(
                                          shrinkWrap: true,
                                          itemCount:
                                              plan.exercises.length +
                                              (onAdd == null ? 0 : 1),
                                          itemBuilder: (context, index) {
                                            if (index ==
                                                plan.exercises.length) {
                                              return TextButton.icon(
                                                onPressed: () => Navigator.pop(
                                                  sheetContext,
                                                  true,
                                                ),
                                                icon: const Icon(Icons.add),
                                                label: Text(s.exerciseAddMore),
                                              );
                                            }
                                            return ListTile(
                                              leading: ExerciseAnatomy(
                                                exercise: plan
                                                    .exercises[index]
                                                    .exercise,
                                                size: 40,
                                              ),
                                              title: Text(
                                                plan
                                                    .exercises[index]
                                                    .exercise
                                                    .name,
                                                style: AppTypography.body,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    );
                                if (add == true && context.mounted) {
                                  onAdd?.call();
                                }
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      s.liveViewExercises,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.chevron_right, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (item == null) ...[
                        const SizedBox(height: 24),
                        Text(
                          s.liveStrengthSaveQuestion,
                          style: AppTypography.page,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${plan.name} · ${s.strengthExerciseCount(plan.exercises.length, completedSets)}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ] else ...[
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
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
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
                                          color: i < setIndex
                                              ? AppColors.textPrimary
                                              : i == setIndex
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
                        const SizedBox(height: 48),
                        InkWell(
                          key: const ValueKey('live-current-set'),
                          onTap: onEditSet,
                          child: Container(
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
                        ),
                      ],
                    ],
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

/// 固定在第三页底部的训练面板；只有手柄接管竖向拖动。
class _TrainingPanelBody extends StatefulWidget {
  final SessionPulse pulse;
  const _TrainingPanelBody({
    required this.pulse,
    required this.plan,
    required this.completedSets,
    required this.exerciseIndex,
  });
  final LocalWorkoutPlan? plan;
  final int completedSets;
  final int exerciseIndex;

  @override
  State<_TrainingPanelBody> createState() => _TrainingPanelBodyState();
}

class _TrainingPanelBodyState extends State<_TrainingPanelBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _expansion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );

  @override
  void dispose() {
    _expansion.dispose();
    super.dispose();
  }

  void _settle(bool expanded) {
    _expansion.animateTo(expanded ? 1 : 0, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: context.l10n.liveStrengthSets,
          onTap: () => _settle(_expansion.value < .5),
          child: GestureDetector(
            key: const ValueKey('training-panel-handle'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _settle(_expansion.value < .5),
            onVerticalDragUpdate: (details) {
              _expansion.value = (_expansion.value - details.delta.dy / 140)
                  .clamp(0, 1);
            },
            onVerticalDragCancel: () => _settle(_expansion.value >= .5),
            onVerticalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              _settle(
                velocity.abs() > 150 ? velocity < 0 : _expansion.value >= .5,
              );
            },
            child: SizedBox(
              height: 22,
              width: 90,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _expansion,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .25,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _TrainingSummaryCard(
                pulse: widget.pulse,
                plan: widget.plan,
                completedSets: widget.completedSets,
                exerciseIndex: widget.exerciseIndex,
              ),
            ),
          ),
          builder: (context, child) => ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: _expansion.value,
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}

/// 展示本次会话的实测心率和训练量。
class _TrainingSummaryCard extends StatelessWidget {
  final SessionPulse pulse;
  const _TrainingSummaryCard({
    required this.pulse,
    required this.plan,
    required this.completedSets,
    required this.exerciseIndex,
  });
  final LocalWorkoutPlan? plan;
  final int completedSets;
  final int exerciseIndex;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    var remaining = completedSets;
    var totalWeight = 0.0;
    for (final exercise in plan?.exercises ?? <WorkoutDraftExercise>[]) {
      for (final set in exercise.sets) {
        if (remaining <= 0) break;
        if (exercise.exercise.unit == 'reps' && !exercise.exercise.bodyweight) {
          totalWeight += set.amount * set.weight;
        }
        remaining--;
      }
    }
    final nextIndex = exerciseIndex + 1;
    final next = plan != null && nextIndex < plan!.exercises.length
        ? plan!.exercises[nextIndex]
        : null;
    // 原型用下一动作的首组概览；实际训练记录仍以每组数据为准。
    String? nextSummary;
    if (next != null && next.sets.isNotEmpty) {
      final first = next.sets.first;
      final amount = next.exercise.unit == 'reps'
          ? '${first.amount}${next.exercise.bodyweight ? '' : ' · ${number.format(first.weight)} kg'}'
          : '${first.amount} ${next.exercise.unit == 'seg' ? 's' : s.liveMinutes}';
      nextSummary = '${next.sets.length} × $amount';
    }
    return Container(
      key: const ValueKey('training-summary'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xff23282f),
        borderRadius: BorderRadius.circular(20),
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
              Text(pulse.bpm, style: AppTypography.body),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pulse.reading(context),
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  plan == null
                      ? s.liveHeart
                      : next == null
                      ? s.liveStrengthNoNext
                      : '${s.liveStrengthNext}: ${next.exercise.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .38,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    nextSummary ?? pulse.stats(context),
                    maxLines: 1,
                    textAlign: TextAlign.end,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _Metrics(
            items: [
              (s.liveStrengthSets, '$completedSets/${plan?.setCount ?? 0}'),
              (s.weight, '${number.format(totalWeight)} kg'),
              (s.liveCalories, '—'),
            ],
          ),
        ],
      ),
    );
  }
}

/// 组间休息复用会话时钟和当前训练草稿，不额外创建计时器。
class _StrengthRestPage extends StatelessWidget {
  const _StrengthRestPage({
    required this.remaining,
    required this.plan,
    required this.exerciseIndex,
    required this.setIndex,
    required this.completedSet,
    required this.completedTotal,
  });
  final Duration remaining;
  final LocalWorkoutPlan plan;
  final int exerciseIndex, setIndex, completedSet, completedTotal;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final item = plan.exercises[exerciseIndex];
    final set = item.sets[setIndex];
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final value = item.exercise.unit == 'reps'
        ? '${set.amount}${item.exercise.bodyweight ? '' : ' × ${number.format(set.weight)} kg'}'
        : '${set.amount} ${item.exercise.unit == 'seg' ? 's' : s.liveMinutes}';
    // 倒计时向上取整，避免开始瞬间提前少显示一秒。
    final milliseconds = math.max(0, remaining.inMilliseconds);
    final time = _formatActivityTime(
      Duration(seconds: (milliseconds + 999) ~/ 1000),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.liveRest.toUpperCase(),
                  style: AppTypography.kicker.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  s.liveRestCompleted(completedSet, completedTotal),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      time,
                      style: AppTypography.signalValue.copyWith(
                        fontSize: 48,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      item.exercise.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.page.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.liveRestNextSet(setIndex + 1, item.sets.length)} · $value',
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
