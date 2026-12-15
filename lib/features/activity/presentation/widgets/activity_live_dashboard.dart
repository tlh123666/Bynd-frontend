import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_location_controller.dart';
import '../../data/activity_workout_history_service.dart';
import '../../data/local_workout_store.dart';
import 'exercise_anatomy.dart';
import 'exercise_selection_sheet.dart';
import 'workout_set_picker_sheet.dart';
import '../models/workout_draft_exercise.dart';
import '../../domain/models/activity_type.dart';
import '../../domain/models/activity_workout_heart_rate_sample.dart';
import '../localization/activity_gps_localizations.dart';
import 'activity_heart_rate_chart.dart';
import 'activity_preparation_heart_rate.dart';
import 'activity_route_map.dart';
import 'activity_workout_load_trend_card.dart';
import '../format_activity_time.dart';

part 'activity_live_heart_page.dart';
part 'activity_live_load_page.dart';
part 'activity_live_third_page.dart';
part 'activity_live_strength_page.dart';
part 'activity_live_running_page.dart';

/// 活动时长统一显示：一小时内为分秒，超过一小时保留小时。
String _formatActivityTime(Duration value) {
  return formatActivityTime(value);
}

/// 按当前语言格式化距离，避免葡语界面显示英文小数点。
String _formatActivityDistance(BuildContext context, double meters) {
  final locale = Localizations.localeOf(context).toString();
  return '${NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: 2).format(meters / 1000)} km';
}

/// 原型的前三屏共享同一个会话和操作区；不可测量的指标保持缺失状态。
class ActivityLiveDashboard extends StatefulWidget {
  const ActivityLiveDashboard({
    required this.activityName,
    required this.activity,
    this.workout,
    required this.location,
    required this.recordRoute,
    required this.elapsed,
    required this.running,
    required this.pausedInBackground,
    this.initialCompletedSets = 0,
    this.initialActivityProgress = const {},
    this.heartRateSamples = const [],
    required this.onFinish,
    this.onClose,
    required this.onPause,
    this.onTrainingChanged,
    this.onActivityProgressChanged,
    super.key,
  });
  final String activityName;
  final ActivityType? activity;
  final LocalWorkoutPlan? workout;
  final ActivityLocationController location;
  final bool recordRoute;
  final Duration elapsed;
  final bool running;
  final bool pausedInBackground;
  final int initialCompletedSets;
  final Map<String, dynamic> initialActivityProgress;
  final List<ActivityWorkoutHeartRateSample> heartRateSamples;
  final VoidCallback onFinish;
  final VoidCallback? onClose;
  final VoidCallback onPause;
  final void Function(LocalWorkoutPlan?, int)? onTrainingChanged;
  final ValueChanged<Map<String, Object?>>? onActivityProgressChanged;

  @override
  State<ActivityLiveDashboard> createState() => _ActivityLiveDashboardState();
}

class _ActivityLiveDashboardState extends State<ActivityLiveDashboard> {
  final PageController _pages = PageController();
  late LocalWorkoutPlan? _liveWorkout = widget.workout?.copy();
  // 自由训练追加动作后仍属于自由训练，不能以当前计划是否为空判断。
  late final bool _startedAsFreeStrength =
      widget.activity?.usesStrengthSets == true && widget.workout == null;
  int _page = 0;
  final GlobalKey _runningFooterKey = GlobalKey();
  double _runningFooterHeight = 200;
  int _strengthExercise = 0;
  int _strengthSet = 0;
  late int _completedSets = widget.initialCompletedSets;
  late Map<String, Object?> _activityProgress = Map<String, Object?>.from(
    widget.initialActivityProgress,
  );
  Timer? _setTapCooldown;
  bool _setTapLocked = false;
  Duration? _restDeadline;
  int _restSetNumber = 0;
  int _restSetTotal = 0;

  @override
  void initState() {
    super.initState();
    var remaining = _completedSets;
    final plan = _liveWorkout;
    if (plan == null) return;
    for (var index = 0; index < plan.exercises.length; index++) {
      final setCount = plan.exercises[index].sets.length;
      if (remaining >= setCount) {
        remaining -= setCount;
        _strengthExercise = index + 1;
      } else {
        _strengthExercise = index;
        _strengthSet = remaining;
        return;
      }
    }
  }

  @override
  void didUpdateWidget(covariant ActivityLiveDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_restDeadline != null && widget.elapsed >= _restDeadline!) {
      _restDeadline = null;
    }
  }

  bool get _hasStrengthPlan =>
      widget.activity?.usesStrengthSets == true &&
      _liveWorkout != null &&
      _liveWorkout!.exercises.isNotEmpty &&
      _liveWorkout!.exercises.every((item) => item.sets.isNotEmpty);

  void _completeStrengthSet() {
    final plan = _liveWorkout;
    if (_setTapLocked ||
        plan == null ||
        _strengthExercise >= plan.exercises.length) {
      return;
    }
    setState(() {
      _setTapLocked = true;
      final item = plan.exercises[_strengthExercise];
      _restSetNumber = _strengthSet + 1;
      _restSetTotal = item.sets.length;
      item.sets[_strengthSet].completed = true;
      final restSeconds = item.exercise.unit == 'reps' ? 90 : 45;
      _completedSets++;
      _strengthSet++;
      if (_strengthSet >= plan.exercises[_strengthExercise].sets.length) {
        _strengthExercise++;
        _strengthSet = 0;
      }
      // 会话时钟在暂停时冻结，组间休息也随之暂停。
      if (_strengthExercise < plan.exercises.length) {
        _restDeadline = widget.elapsed + Duration(seconds: restSeconds);
      }
    });
    widget.onTrainingChanged?.call(_liveWorkout?.copy(), _completedSets);
    // 短暂锁定按钮，防止双击误完成下一组。
    _setTapCooldown?.cancel();
    _setTapCooldown = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _setTapLocked = false);
    });
  }

  /// 编辑仅作用于会话副本；完成组及原始训练模板保持不变。
  Future<void> _editStrengthSet() async {
    final plan = _liveWorkout;
    if (plan == null ||
        _strengthExercise >= plan.exercises.length ||
        _restDeadline != null) {
      return;
    }
    final item = plan.exercises[_strengthExercise];
    final set = item.sets[_strengthSet];
    await AppFrostedModalSheet.show<bool>(
      context,
      barrierColor: const Color(0x4d080a0e),
      barrierBlurSigma: 0,
      surfaceTint: const Color(0xe614181e),
      waitForExit: true,
      builder: (_) => WorkoutSetPickerSheet(
        item: item,
        set: set,
        number: _strengthSet + 1,
        allowRemoval: false,
        onChanged: () {
          if (!mounted) return;
          setState(() {});
          widget.onTrainingChanged?.call(_liveWorkout?.copy(), _completedSets);
        },
      ),
    );
  }

  bool get _freeStrength =>
      widget.activity?.usesStrengthSets == true &&
      (!_hasStrengthPlan ||
          (_startedAsFreeStrength &&
              _strengthExercise >= _liveWorkout!.exercises.length));

  Future<void> _addStrengthExercises() async {
    final selected = await ExerciseSelectionSheet.show(context);
    if (!mounted || selected == null || selected.isEmpty) return;
    setState(() {
      final previous = _hasStrengthPlan ? _liveWorkout : null;
      _liveWorkout = LocalWorkoutPlan(
        id: previous?.id,
        name: previous?.name ?? widget.activityName,
        exercises: [
          ...?previous?.exercises,
          for (final exercise in selected) WorkoutDraftExercise(exercise),
        ],
        origin: previous?.origin ?? WorkoutPlanOrigin.device,
      );
    });
    widget.onTrainingChanged?.call(_liveWorkout?.copy(), _completedSets);
  }

  /// 比赛类活动的赛制由活动目录给出；不在 match 家族里的活动没有第三屏比赛页。
  ActivityMatchStructure? get _match {
    final activity = widget.activity;
    if (activity == null) return null;
    final family = activity.resolveLivePageFamily(
      routeRecordingEnabled: widget.recordRoute,
    );
    if (family != ActivityLivePageFamily.match) return null;
    return activity.matchStructure;
  }

  bool get _map =>
      widget.activity?.resolveLivePageFamily(
            routeRecordingEnabled: widget.recordRoute,
          ) ==
          ActivityLivePageFamily.map &&
      widget.recordRoute;

  @override
  void dispose() {
    _setTapCooldown?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _measureRunningFooter() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _runningFooterKey.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.hasSize &&
          (box.size.height - _runningFooterHeight).abs() > .5) {
        setState(() => _runningFooterHeight = box.size.height);
      }
    });
  }

  Widget _buildRunningDashboard(BuildContext context) {
    final s = context.l10n;
    final time = _formatActivityTime(widget.elapsed);
    final insets = MediaQuery.paddingOf(context);
    final titles = [s.liveHeart, s.liveLoad, s.liveMap];
    _measureRunningFooter();
    return Scaffold(
      backgroundColor: const Color(0xff171b1f),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff25343f), Color(0xff171e23), Color(0xff12171b)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final top = insets.top + 58;
            final bottom = math.min(
              _runningFooterHeight,
              constraints.maxHeight * .7,
            );
            return Stack(
              children: [
                Positioned.fill(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (index) => setState(() => _page = index),
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: top, bottom: bottom),
                        child: _HeartPage(
                          time: time,
                          recordRoute: widget.recordRoute,
                          location: widget.location,
                          samples: widget.heartRateSamples,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: top, bottom: bottom),
                        child: _LoadPage(
                          time: time,
                          target: _activityProgress['targetLoad'] as int?,
                        ),
                      ),
                      _RunningMapPage(
                        location: widget.location,
                        time: time,
                        footerHeight: bottom,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: insets.top,
                  left: 0,
                  right: 0,
                  child: AppPageHeader(
                    height: 58,
                    actionWidth: 74,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      widget.activityName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    leading: IconButton(
                      tooltip: s.preparationClose,
                      onPressed: widget.onClose ?? widget.onFinish,
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    trailing: _LiveStatus(running: widget.running),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    key: _runningFooterKey,
                    decoration: _page == 2
                        ? BoxDecoration(
                            color: const Color(0xff14191f),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(28),
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .08),
                            ),
                          )
                        : null,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * .7,
                      ),
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: insets.bottom + 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_page == 2)
                                _RunningSummary(
                                  location: widget.location,
                                  elapsed: widget.elapsed,
                                ),
                              if (widget.pausedInBackground)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Text(
                                    s.activityPausedInBackground,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              Text(
                                s.liveLocalOnly,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  3,
                                  (index) => Semantics(
                                    label: titles[index],
                                    selected: index == _page,
                                    button: true,
                                    child: InkWell(
                                      onTap: () => _pages.animateToPage(
                                        index,
                                        duration: const Duration(
                                          milliseconds: 250,
                                        ),
                                        curve: Curves.easeOut,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(7),
                                        child: Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: index == _page
                                                ? AppColors.textPrimary
                                                : AppColors.textMuted
                                                      .withValues(alpha: .45),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: math.min(
                                    328,
                                    constraints.maxWidth * .75,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: AppButton(
                                        label: s.liveEnd,
                                        variant: AppButtonVariant.secondary,
                                        onPressed: widget.onFinish,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: AppButton(
                                        label: widget.running
                                            ? s.activityPause
                                            : s.activityResume,
                                        onPressed: widget.onPause,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_map) return _buildRunningDashboard(context);
    final s = context.l10n;
    final time = _formatActivityTime(widget.elapsed);
    final pt = s.localeName.startsWith('pt');
    final activity = widget.activity;
    final titles = [
      s.liveHeart,
      s.liveLoad,
      switch (activity?.resolveLivePageFamily(
        routeRecordingEnabled: widget.recordRoute,
      )) {
        ActivityLivePageFamily.strength => s.liveStrengthSets,
        ActivityLivePageFamily.pool => pt ? 'Piscina' : 'Pool',
        ActivityLivePageFamily.eventStages => pt ? 'Etapa' : 'Stage',
        ActivityLivePageFamily.match =>
          _match?.format == ActivityMatchFormat.rounds
              ? s.liveRounds
              : s.liveGame,
        ActivityLivePageFamily.cardio when activity!.usesGuidedIntervals =>
          pt ? 'Intervalos' : 'Intervals',
        ActivityLivePageFamily.cardio when activity!.usesMachineDistance =>
          pt ? 'Máquina' : 'Machine',
        ActivityLivePageFamily.cardio => s.liveTime,
        ActivityLivePageFamily.stress => pt ? 'Estresse' : 'Stress',
        ActivityLivePageFamily.calm => pt ? 'Calma' : 'Calm',
        ActivityLivePageFamily.daily =>
          activity!.category == ActivityCategory.recovery
              ? s.categoryRecovery
              : pt
              ? 'Dia a dia'
              : 'Daily',
        _ => s.liveOverview,
      },
    ];
    return Scaffold(
      backgroundColor: const Color(0xff10181d),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff25343f), Color(0xff171e23), Color(0xff12171b)],
            stops: [0, .48, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                height: 58,
                actionWidth: 74,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                title: Text(
                  widget.activityName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                leading: IconButton(
                  tooltip: s.preparationClose,
                  onPressed: widget.onClose ?? widget.onFinish,
                  icon: const Icon(Icons.close, color: AppColors.textPrimary),
                ),
                trailing: _LiveStatus(running: widget.running),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (index) => setState(() => _page = index),
                  children: [
                    _HeartPage(
                      time: time,
                      recordRoute: _map,
                      location: widget.location,
                      samples: widget.heartRateSamples,
                    ),
                    _LoadPage(
                      time: time,
                      target: _activityProgress['targetLoad'] as int?,
                    ),
                    if (_hasStrengthPlan && _restDeadline != null)
                      _StrengthRestPage(
                        remaining: _restDeadline! - widget.elapsed,
                        plan: _liveWorkout!,
                        exerciseIndex: _strengthExercise,
                        setIndex: _strengthSet,
                        completedSet: _restSetNumber,
                        completedTotal: _restSetTotal,
                      )
                    else if (_freeStrength)
                      const _FreeStrengthPage()
                    else if (_hasStrengthPlan)
                      _StrengthPage(
                        plan: _liveWorkout!,
                        exerciseIndex: _strengthExercise,
                        setIndex: _strengthSet,
                        completedSets: _completedSets,
                        onEditSet: _editStrengthSet,
                        onAdd: widget.running ? _addStrengthExercises : null,
                      )
                    else
                      _ThirdPage(
                        activity: widget.activity,
                        name: widget.activityName,
                        heartRateSamples: widget.heartRateSamples,
                        match: _match,
                        elapsed: widget.elapsed,
                        activityProgress: _activityProgress,
                        onActivityProgressChanged: (progress) {
                          setState(() => _activityProgress = progress);
                          widget.onActivityProgressChanged?.call(progress);
                        },
                      ),
                  ],
                ),
              ),
              Container(
                decoration: _page == 2 && (_freeStrength || _hasStrengthPlan)
                    ? BoxDecoration(
                        color: const Color(0xff12181e),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .08),
                        ),
                      )
                    : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_page == 2 && (_freeStrength || _hasStrengthPlan))
                      _TrainingPanelBody(
                        plan: _hasStrengthPlan ? _liveWorkout : null,
                        completedSets: _completedSets,
                        exerciseIndex: _strengthExercise,
                      ),
                    if (widget.pausedInBackground)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          s.activityPausedInBackground,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    if (_page == 2 && !_freeStrength && !_hasStrengthPlan)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(context).height * .34,
                        ),
                        child: SingleChildScrollView(
                          child: _LiveHeartStatsPanel(
                            elapsed: widget.elapsed,
                            samples: widget.heartRateSamples,
                          ),
                        ),
                      )
                    else
                      Text(
                        s.liveLocalOnly,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (index) => Semantics(
                          label: titles[index],
                          selected: index == _page,
                          button: true,
                          child: InkWell(
                            onTap: () => _pages.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: index == _page
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted.withValues(
                                          alpha: .45,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(36, 0, 36, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: math.min(
                              328,
                              MediaQuery.sizeOf(context).width * .75,
                            ),
                          ),
                          child:
                              _restDeadline != null &&
                                  _page == 2 &&
                                  widget.running
                              ? Row(
                                  children: [
                                    Expanded(
                                      child: AppButton(
                                        label: '+15 s',
                                        variant: AppButtonVariant.secondary,
                                        onPressed: () => setState(
                                          () => _restDeadline =
                                              _restDeadline! +
                                              const Duration(seconds: 15),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: AppButton(
                                        label: s.liveSkipRest,
                                        onPressed: () => setState(
                                          () => _restDeadline = null,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : _page == 2 &&
                                    _hasStrengthPlan &&
                                    _strengthExercise >=
                                        _liveWorkout!.exercises.length
                              ? Row(
                                  children: [
                                    if (widget.running) ...[
                                      Expanded(
                                        child: AppButton(
                                          label: s.exerciseAddMore,
                                          variant: AppButtonVariant.secondary,
                                          onPressed: _addStrengthExercises,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    Expanded(
                                      child: AppButton(
                                        label: s.liveEnd,
                                        onPressed: widget.onFinish,
                                      ),
                                    ),
                                  ],
                                )
                              : _freeStrength && _page == 2
                              ? AppButton(
                                  label: widget.running
                                      ? s.exerciseAddMore
                                      : s.activityResume,
                                  expanded: true,
                                  onPressed: widget.running
                                      ? _addStrengthExercises
                                      : widget.onPause,
                                )
                              : _hasStrengthPlan && _page == 2
                              ? AppButton(
                                  label: widget.running
                                      ? s.liveCompleteSet
                                      : s.activityResume,
                                  expanded: true,
                                  onPressed: !widget.running
                                      ? widget.onPause
                                      : !_setTapLocked &&
                                            _strengthExercise <
                                                _liveWorkout!.exercises.length
                                      ? _completeStrengthSet
                                      : null,
                                )
                              : Center(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: math.min(
                                        328,
                                        MediaQuery.sizeOf(context).width * .75,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: AppButton(
                                            label: s.liveEnd,
                                            variant: AppButtonVariant.secondary,
                                            onPressed: widget.onFinish,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: AppButton(
                                            label: widget.running
                                                ? s.activityPause
                                                : s.activityResume,
                                            onPressed: widget.onPause,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared summary for non-route sessions. Use only recorded measurements.
class _LiveHeartStatsPanel extends StatelessWidget {
  const _LiveHeartStatsPanel({required this.elapsed, required this.samples});

  final Duration elapsed;
  final List<ActivityWorkoutHeartRateSample> samples;

  @override
  Widget build(BuildContext context) {
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final latest = samples.isEmpty ? null : samples.last.bpm;
    final average = samples.isEmpty
        ? null
        : (samples.fold<int>(0, (sum, sample) => sum + sample.bpm) /
                  samples.length)
              .round();
    final maximum = samples.isEmpty
        ? null
        : samples.fold<int>(0, (value, sample) => math.max(value, sample.bpm));
    final foreground = AppColors.textPrimary;
    final muted = AppColors.textMuted;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xff12181e),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .28),
              borderRadius: AppRadii.pillBorder,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: const Color(0xff252b31),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.favorite_border,
                      size: 16,
                      color: Color(0xffe57b78),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      latest == null ? '— bpm' : '$latest bpm',
                      style: AppTypography.body.copyWith(
                        color: foreground,
                        fontSize: 18,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        latest == null
                            ? (zh
                                  ? '心率不可用'
                                  : 'Frequência cardíaca indisponível')
                            : (zh ? '心率区间不可用' : 'Zona cardíaca indisponível'),
                        textAlign: TextAlign.right,
                        style: AppTypography.caption.copyWith(color: muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(
                    5,
                    (index) => Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: index == 4 ? 0 : 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .12),
                          borderRadius: AppRadii.pillBorder,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        latest == null
                            ? (zh
                                  ? '心率数据等待设备连接'
                                  : 'Aguardando dados da pulseira')
                            : (zh
                                  ? '${samples.length} 个样本'
                                  : '${samples.length} amostras'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(color: muted),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 2,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          zh
                              ? '均值 ${average ?? '—'} · 最大 ${maximum ?? '—'}'
                              : 'média ${average ?? '—'} · máx ${maximum ?? '—'}',
                          maxLines: 1,
                          style: AppTypography.caption.copyWith(color: muted),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _LiveMetric(
                        label: zh ? '总计' : 'Total',
                        value: _formatActivityTime(elapsed),
                      ),
                    ),
                    _liveMetricDivider(),
                    Expanded(
                      child: _LiveMetric(
                        label: zh ? '负荷' : 'Carga',
                        value: '—',
                      ),
                    ),
                    _liveMetricDivider(),
                    Expanded(
                      child: _LiveMetric(
                        label: zh ? '卡路里' : 'Calorias',
                        value: '—',
                        suffix: 'kcal',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _liveMetricDivider() => Container(
    width: 1,
    height: 38,
    color: Colors.white.withValues(alpha: .1),
  );
}

class _LiveMetric extends StatelessWidget {
  const _LiveMetric({required this.label, required this.value, this.suffix});

  final String label;
  final String value;
  final String? suffix;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      ),
      const SizedBox(height: 2),
      Text.rich(
        TextSpan(
          text: value,
          style: AppTypography.body.copyWith(
            color: AppColors.textPrimary,
            fontSize: 22,
          ),
          children: suffix == null
              ? null
              : [
                  TextSpan(
                    text: ' $suffix',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
        ),
      ),
    ],
  );
}

/// 状态与标题共享公共头部布局，颜色只表示会话运行状态。
class _LiveStatus extends StatelessWidget {
  const _LiveStatus({required this.running});
  final bool running;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: running ? const Color(0xffed8881) : AppColors.textMuted,
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          running ? context.l10n.liveNow : context.l10n.livePaused,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.kicker.copyWith(
            fontSize: 10,
            color: AppColors.textMuted,
          ),
        ),
      ),
    ],
  );
}

class _CaptionValue extends StatelessWidget {
  const _CaptionValue(
    this.label,
    this.value, {
    this.align = CrossAxisAlignment.start,
  });
  final String label, value;
  final CrossAxisAlignment align;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: align,
    children: [
      Text(
        label,
        style: AppTypography.kicker.copyWith(
          color: AppColors.textMuted,
          fontSize: 10,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: AppTypography.page.copyWith(
          fontSize: 25,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.items});
  final List<(String, String)> items;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: Colors.white12,
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  items[i].$1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _MetricValue(value: items[i].$2),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

/// 统计数字与单位保持同一基线，未知值仍按原样展示。
class _MetricValue extends StatelessWidget {
  const _MetricValue({required this.value});
  final String value;

  @override
  Widget build(BuildContext context) {
    final unit = value.endsWith(' kg')
        ? ' kg'
        : value.endsWith(' kcal')
        ? ' kcal'
        : value.endsWith(' km')
        ? ' km'
        : value.endsWith(' /km')
        ? ' /km'
        : '';
    return Text.rich(
      TextSpan(
        text: unit.isEmpty
            ? value
            : value.substring(0, value.length - unit.length),
        children: [
          if (unit.isNotEmpty)
            TextSpan(
              text: unit,
              style: AppTypography.caption.copyWith(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
        ],
      ),
      style: AppTypography.page.copyWith(
        fontSize: 24,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _ActivityMetricRow extends StatelessWidget {
  const _ActivityMetricRow({
    required this.label,
    required this.subtitle,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String subtitle;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.body),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppTypography.body.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        if (showDivider) ...[
          const SizedBox(height: 12),
          const Divider(height: 1, color: Colors.white12),
        ],
      ],
    ),
  );
}
