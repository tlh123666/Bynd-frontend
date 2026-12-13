import 'package:flutter/material.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../../shared/navigation/app_tab_navigation.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../data/activity_calories_service.dart';
import '../../data/activity_workout_history_service.dart';
import '../../data/local_activity_session_store.dart';
import '../../domain/services/activity_training_scope.dart';
import '../../data/activity_type_directory_service.dart';
import '../localization/activity_type_localizations.dart';
import '../widgets/activity_saved_session_sheet.dart';
import '../widgets/activity_type_icon.dart';
import 'activity_history_page.dart';

class ActivityCaloriesDetailPage extends StatefulWidget {
  const ActivityCaloriesDetailPage({
    this.initialDay = 0,
    this.service,
    super.key,
  });

  final int initialDay;
  final ActivityCaloriesService? service;

  @override
  State<ActivityCaloriesDetailPage> createState() =>
      _ActivityCaloriesDetailPageState();
}

class _ActivityCaloriesDetailPageState
    extends State<ActivityCaloriesDetailPage> {
  final _moreKey = GlobalKey();
  late final _service = widget.service ?? ActivityCaloriesService();
  late int _day = widget.initialDay;
  late Future<_PageData> _data;
  String? _owner;
  bool _initialized = false;
  bool _expanded = false;
  bool _moreOpen = false;
  Rect? _moreOrigin;

  DateTime get _date {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - _day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = AuthScope.maybeOf(context)?.userId;
    if (!_initialized || owner != _owner) {
      _owner = owner;
      _initialized = true;
      _data = _load(_date, owner);
    }
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<_PageData> _load(DateTime date, String? owner) async {
    final results = await Future.wait<Object?>([
      _service.load(date).then<Object?>((v) => v, onError: (Object e) => e),
      LocalActivitySessionStore(
        owner,
      ).load().then<Object?>((v) => v, onError: (Object e) => e),
    ]);
    final metric = results[0] is ActivityCaloriesData
        ? results[0] as ActivityCaloriesData
        : null;
    final rawLocal = results[1] is List<Map<String, dynamic>>
        ? results[1] as List<Map<String, dynamic>>
        : const <Map<String, dynamic>>[];
    final remoteIds = metric?.workouts.map((w) => w.id).toSet() ?? <String>{};
    final local = rawLocal.where((row) {
      final at = DateTime.tryParse('${row['startedAt'] ?? ''}')?.toLocal();
      return at != null &&
          at.year == date.year &&
          at.month == date.month &&
          at.day == date.day &&
          (row['syncStatus'] != 'uploaded' ||
              !remoteIds.contains(row['remoteWorkoutId']));
    }).toList();
    return _PageData(
      metric: metric,
      local: local,
      metricError: results[0] is ActivityCaloriesData ? null : results[0],
      localError: results[1] is List<Map<String, dynamic>> ? null : results[1],
    );
  }

  void _refresh() => setState(() => _data = _load(_date, _owner));

  void _openMore() {
    final box = _moreKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    setState(() {
      _moreOrigin = box.localToGlobal(Offset.zero) & box.size;
      _moreOpen = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          backgroundColor: AppColors.canvas,
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF22303A),
                  Color(0xFF151C21),
                  Color(0xFF0F1418),
                ],
                stops: [0, .36, 1],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  AppPageHeader(
                    title: Text(
                      l.activityMetricActiveCalories,
                      style: AppTypography.title,
                    ),
                    leading: IconButton(
                      tooltip: l.back,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const AppSvgIcon(AppSvgAssets.back, size: 21),
                    ),
                  ),
                  DayStrip(
                    day: _day,
                    showCalendarIcon: true,
                    onDayChanged: (day) => setState(() {
                      _day = day;
                      _expanded = false;
                      _data = _load(_date, _owner);
                    }),
                  ),
                  Expanded(
                    child: FutureBuilder<_PageData>(
                      future: _data,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final page = snapshot.data;
                        if (page == null || page.metricError != null) {
                          return Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(l.vitalityLoadingFailed),
                                TextButton(
                                  onPressed: _refresh,
                                  child: Text(l.workoutHistoryRetry),
                                ),
                              ],
                            ),
                          );
                        }
                        return _content(page);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: AppBottomNav(
            selectedIndex: null,
            moreButtonKey: _moreKey,
            moreOpen: _moreOpen,
            onDestinationSelected: (index) => AppTabNavigation.open(
              context,
              index,
              origin: 'activity',
              pageKey: 'activity-calories',
            ),
            onMorePressed: _openMore,
          ),
        ),
        if (_moreOpen)
          Positioned.fill(
            child: AppQuickActionsOverlay(
              origin: _moreOrigin!,
              onClose: () => setState(() => _moreOpen = false),
              onActionSelected: (action) {
                setState(() => _moreOpen = false);
                if (AppQuickActionNavigation.open(
                  context,
                  action,
                  onActivityChanged: _refresh,
                )) {
                  return;
                }
                if (action == AppQuickAction.dayReview ||
                    action == AppQuickAction.meal) {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DiaryPage(
                        openRecord: true,
                        initialTracker: action == AppQuickAction.meal
                            ? 'almoco'
                            : null,
                      ),
                    ),
                  );
                } else {
                  AppNotice.show(
                    context,
                    kind: AppNoticeKind.info,
                    message: context.l10n.comingSoon(
                      action.localizedLabel(context.l10n).replaceAll('\n', ' '),
                    ),
                  );
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _content(_PageData page) {
    final l = context.l10n;
    final metric = page.metric!;
    final total = metric.total;
    final low = metric.normalLow;
    final high = metric.normalHigh;
    // A full-day baseline is not a valid comparator for an incomplete today.
    final comparable = _day > 0 && total != null && low != null && high != null;
    final status = comparable
        ? total < low
              ? l.activityCaloriesBelow
              : total > high
              ? l.activityCaloriesAbove
              : l.activityCaloriesNormal
        : null;
    final statusColor = comparable
        ? total < low
              ? AppColors.signalAttention
              : total > high
              ? AppColors.sage
              : AppColors.sage
        : AppColors.textMuted;
    final workouts = <_CalorieWorkout>[
      for (final workout in metric.workouts)
        if (ActivityTrainingScope.isTrainingId(workout.activityId))
          _CalorieWorkout.remote(workout),
      for (final local in page.local)
        if (ActivityTrainingScope.isTrainingSession(local))
          _CalorieWorkout.local(local),
    ]..sort((a, b) => b.start.compareTo(a.start));
    final minutes =
        workouts.fold<int>(0, (sum, item) => sum + item.seconds) ~/ 60;
    final workoutCalories = workouts
        .where((w) => w.calories != null)
        .fold<int>(0, (sum, w) => sum + w.calories!);
    final analysisBase = total == null
        ? l.activityMetricDetailMissing
        : comparable
        ? l.activityCaloriesAnalysisRange(total, low, high)
        : l.activityCaloriesAnalysisTotal(total);
    final analysis = workoutCalories > 0
        ? '$analysisBase ${l.activityCaloriesWorkoutNote(workoutCalories)}'
        : analysisBase;
    final hasMore = analysis.length > 145;
    return RefreshIndicator(
      onRefresh: () async {
        _refresh();
        await _data;
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 34, 24, 136),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                total?.toString() ?? '—',
                key: const ValueKey('activity-calories-total'),
                style: AppTypography.hero.copyWith(fontSize: 64, height: 1),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'kcal',
                      style: AppTypography.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (status != null)
                      Text(
                        status,
                        style: AppTypography.kicker.copyWith(
                          color: statusColor,
                          letterSpacing: 1.3,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            alignment: Alignment.topCenter,
            child: Text(
              analysis,
              maxLines: _expanded ? null : 3,
              overflow: _expanded ? null : TextOverflow.fade,
              style: AppTypography.homeBody.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
                fontSize: 15,
              ),
            ),
          ),
          if (hasMore)
            TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              iconAlignment: IconAlignment.end,
              icon: Icon(
                _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              ),
              label: Text(
                _expanded
                    ? l.activityCaloriesShowLess
                    : l.activityCaloriesShowMore,
              ),
            ),
          if (low != null && high != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                l.activityCaloriesFullDayRange(low, high),
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          if (metric.historyError != null ||
              metric.readingsError != null ||
              metric.workoutsError != null ||
              page.localError != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.activityCaloriesPartial,
                      style: AppTypography.caption,
                    ),
                  ),
                  TextButton(
                    onPressed: _refresh,
                    child: Text(l.workoutHistoryRetry),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 58),
          if (metric.points.isEmpty)
            SizedBox(
              height: 300,
              child: Center(
                child: Text(
                  l.activityCaloriesNoChart,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            )
          else ...[
            _CaloriesChart(points: metric.points),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                l.activityCaloriesPartialChart,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
          const SizedBox(height: 44),
          Row(
            children: [
              const Icon(
                Icons.history,
                color: AppColors.textSecondary,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _day == 0
                      ? l.activityCaloriesTodayWorkouts
                      : l.activityCaloriesDateWorkouts(_date.day, _date.month),
                  style: AppTypography.section.copyWith(fontSize: 20),
                ),
              ),
              Text(
                l.activityCaloriesTotalMinutes(minutes),
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (workouts.isEmpty)
            Text(
              l.workoutHistoryEmpty,
              style: AppTypography.body.copyWith(color: AppColors.textMuted),
            ),
          for (final workout in workouts)
            _WorkoutRow(
              workout: workout,
              onTap: () async {
                if (workout.remote != null) {
                  await Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ActivityHistoryPage(
                        initialWorkoutId: workout.remote!.id,
                        initialWorkout: workout.remote,
                      ),
                    ),
                  );
                } else if (workout.local != null) {
                  await ActivitySavedSessionSheet.show(context, workout.local!);
                }
                if (mounted) _refresh();
              },
            ),
        ],
      ),
    );
  }
}

class _PageData {
  const _PageData({
    required this.metric,
    required this.local,
    this.metricError,
    this.localError,
  });
  final ActivityCaloriesData? metric;
  final List<Map<String, dynamic>> local;
  final Object? metricError;
  final Object? localError;
}

class _CalorieWorkout {
  const _CalorieWorkout.remote(this.remote) : local = null;
  const _CalorieWorkout.local(this.local) : remote = null;
  final ActivityWorkoutSummary? remote;
  final Map<String, dynamic>? local;
  DateTime get start =>
      remote?.startAt.toLocal() ??
      DateTime.tryParse('${local?['startedAt'] ?? ''}')?.toLocal() ??
      DateTime(1970);
  String get typeId => remote?.activityId ?? '${local?['activityId'] ?? ''}';
  int get seconds =>
      remote?.activeSeconds ??
      ((local?['durationMilliseconds'] as num?)?.toInt() ?? 0) ~/ 1000;
  int? get heart =>
      remote?.averageHeartRate ?? (local?['avgHeartRate'] as num?)?.round();
  int? get calories =>
      remote?.calories ?? (local?['calories'] as num?)?.round();
}

class _WorkoutRow extends StatelessWidget {
  const _WorkoutRow({required this.workout, required this.onTap});
  final _CalorieWorkout workout;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final type = resolveActivityType(workout.typeId);
    final time =
        '${workout.start.hour.toString().padLeft(2, '0')}:'
        '${workout.start.minute.toString().padLeft(2, '0')}';
    final title = type == null
        ? workout.typeId
        : activityTypeLocalizedName(type, context.l10n);
    final meta = [
      time,
      '${workout.seconds ~/ 60} min',
      if (workout.heart != null) '${workout.heart} bpm',
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 17),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 32,
                  child: type == null
                      ? const Icon(
                          Icons.fitness_center,
                          color: AppColors.textSecondary,
                          size: 20,
                        )
                      : ActivityTypeIcon(
                          type: type,
                          fallback: Icons.fitness_center,
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.label),
                      const SizedBox(height: 4),
                      Text(
                        meta,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (workout.calories != null)
                  Text('${workout.calories} kcal', style: AppTypography.label),
              ],
            ),
            const SizedBox(height: 17),
            const Divider(height: 1, color: AppColors.divider),
          ],
        ),
      ),
    );
  }
}

class _CaloriesChart extends StatefulWidget {
  const _CaloriesChart({required this.points});
  final List<ActivityCaloriePoint> points;
  @override
  State<_CaloriesChart> createState() => _CaloriesChartState();
}

class _CaloriesChartState extends State<_CaloriesChart> {
  final _scroll = ScrollController();
  int? _selected;
  static const _slot = 18.0;
  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (mounted) setState(() {});
    });
    _selected = widget.points.isEmpty ? null : _index(widget.points.last.start);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients && _selected != null) {
        _scroll.jumpTo(
          ((_selected! - 7) * _slot).clamp(
            0.0,
            _scroll.position.maxScrollExtent,
          ),
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant _CaloriesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _selected = widget.points.isEmpty
          ? null
          : _index(widget.points.last.start);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static int _index(DateTime at) => at.hour * 4 + at.minute ~/ 15;
  void _select(Offset position) {
    final index = ((position.dx + _scroll.offset) / _slot).floor().clamp(0, 95);
    if (index != _selected) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final values = <int, double>{
      for (final p in widget.points) _index(p.start): p.kcal,
    };
    final maxValue = values.values.fold<double>(0, (a, b) => a > b ? a : b);
    final tick = ((maxValue / 5).ceil() / 5).ceil().clamp(1, 1000) * 5;
    final scale = tick * 5.0;
    final selectedValue = _selected == null ? null : values[_selected];
    final selectedLabel = _selected == null
        ? null
        : '${(_selected! ~/ 4).toString().padLeft(2, '0')}:'
              '${((_selected! % 4) * 15).toString().padLeft(2, '0')}';
    return SizedBox(
      height: 320,
      child: LayoutBuilder(
        builder: (context, box) {
          final chartWidth = box.maxWidth - 34;
          return Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  onPointerDown: (event) => _select(event.localPosition),
                  onPointerMove: (event) => _select(event.localPosition),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: CustomPaint(
                      size: const Size(96 * _slot, 320),
                      painter: _CaloriesChartPainter(values, scale, _selected),
                    ),
                  ),
                ),
              ),
              if (selectedLabel != null)
                Positioned(
                  top: 44,
                  left:
                      (((_selected! + .5) * _slot -
                                  (_scroll.hasClients ? _scroll.offset : 0)) +
                              8)
                          .clamp(6.0, chartWidth - 82),
                  child: IgnorePointer(
                    child: Text(
                      '$selectedLabel\n${selectedValue == null ? '—' : '${selectedValue.round()} kcal'}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                top: 20,
                bottom: 20,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 5; i >= 0; i--)
                      Text(
                        '${tick * i}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CaloriesChartPainter extends CustomPainter {
  const _CaloriesChartPainter(this.values, this.scale, this.selected);
  final Map<int, double> values;
  final double scale;
  final int? selected;
  static const slot = 18.0;
  @override
  void paint(Canvas canvas, Size size) {
    const top = 30.0, bottom = 300.0;
    final grid = Paint()
      ..color = const Color(0x20FFFFFF)
      ..strokeWidth = 1;
    for (var i = 0; i <= 5; i++) {
      final y = bottom - (bottom - top) * i / 5;
      canvas.drawLine(Offset.zero.translate(0, y), Offset(size.width, y), grid);
    }
    final labelStyle = const TextStyle(
      color: AppColors.textMuted,
      fontSize: 11,
    );
    for (var h = 0; h <= 24; h += 2) {
      final x = h * 4 * slot;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), grid);
      if (h < 24) {
        final tp = TextPainter(
          text: TextSpan(text: '${h}h', style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + 3, 2));
      }
    }
    final bar = Paint()..color = const Color(0xFFF4F1ED);
    for (final entry in values.entries) {
      final x = entry.key * slot + 5;
      final height = (entry.value / scale * (bottom - top)).clamp(
        0.0,
        bottom - top,
      );
      if (height > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, bottom - height, 8, height),
            const Radius.circular(3),
          ),
          bar,
        );
      }
    }
    if (selected != null) {
      final x = (selected! + .5) * slot;
      canvas.drawLine(
        Offset(x, top),
        Offset(x, bottom),
        Paint()
          ..color = AppColors.textPrimary
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CaloriesChartPainter old) =>
      old.values != values || old.scale != scale || old.selected != selected;
}
