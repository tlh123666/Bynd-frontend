import '../../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../../shared/navigation/app_tab_navigation.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../core/auth/auth_scope.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../../../shared/widgets/day_calendar.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../activity_selection_flow.dart';
import '../../data/activity_workout_history_service.dart';
import '../../data/activity_daily_health_service.dart';
import '../../data/activity_calories_service.dart';
import '../../data/activity_sedentary_service.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/activity_type_directory_service.dart';
import '../../domain/services/activity_training_scope.dart';
import '../../domain/models/activity_type.dart';
import '../localization/activity_type_localizations.dart';
import '../widgets/activity_type_icon.dart';
import 'activity_history_page.dart';
import 'activity_calories_detail_page.dart';
import 'activity_minutes_detail_page.dart';
import 'activity_steps_detail_page.dart';
import 'activity_sedentary_detail_page.dart';
import '../widgets/activity_registration_sheet.dart';

/// 活动总览页：对应网页原型的 `exercicio` 页面。
class ActivityOverviewPage extends StatefulWidget {
  const ActivityOverviewPage({super.key});

  @override
  State<ActivityOverviewPage> createState() => _ActivityOverviewPageState();
}

class _ActivityOverviewPageState extends State<ActivityOverviewPage> {
  final GlobalKey _moreButtonKey = GlobalKey();
  final GlobalKey<_DailySummaryState> _summaryKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  bool _quickActionsOpen = false;
  Rect? _quickActionOrigin;
  int _selectedDay = 0;
  void _refreshSummary() {
    _summaryKey.currentState?.refresh();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openQuickActions() {
    final box = _moreButtonKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    setState(() {
      _quickActionOrigin = box.localToGlobal(Offset.zero) & box.size;
      _quickActionsOpen = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.paddingOf(context).top;
    const headerContentHeight = 56.0 + 46.0;
    final glassHeight = safeTop + headerContentHeight + 20;
    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          backgroundColor: const Color(0xFF14191E),
          body: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF1C2832),
                      Color(0xFF171E24),
                      Color(0xFF14191E),
                    ],
                    stops: [0, .45, 1],
                  ),
                ),
              ),
              Positioned.fill(
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _scrollController,
                    builder: (context, child) => Transform.translate(
                      // 背景与正文共用滚动偏移，导航和日期带则继续固定在上层。
                      offset: Offset(
                        0,
                        -(_scrollController.hasClients
                            ? _scrollController.offset
                            : 0.0),
                      ),
                      child: child,
                    ),
                    child: const Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        height: 820,
                        child: _ActivityHeroBackground(),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RefreshIndicator(
                        displacement: headerContentHeight + 24,
                        onRefresh: () =>
                            _summaryKey.currentState?.refresh() ??
                            Future<void>.value(),
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          // 正文从固定头部下方开始，但滚动视口覆盖头部，内容可从头部后方经过。
                          padding: const EdgeInsets.fromLTRB(
                            24,
                            headerContentHeight + 74,
                            24,
                            128,
                          ),
                          child: _DailySummary(
                            key: _summaryKey,
                            initialDay: _selectedDay,
                            onStart: () async {
                              await openActivitySelection(context);
                              _refreshSummary();
                            },
                            onRegister: () => ActivityRegistrationSheet.show(
                              context,
                              initialDay: _selectedDay,
                              onSaved: _refreshSummary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -safeTop,
                      left: 0,
                      right: 0,
                      height: glassHeight,
                      child: _ActivityScrollFrostedHeader(
                        controller: _scrollController,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ActivityHeader(
                            onBack: () => Navigator.of(context).maybePop(),
                            onHistoryReturn: _refreshSummary,
                          ),
                          DayStrip(
                            day: _selectedDay,
                            tone: DayStripTone.neutral,
                            showCalendarIcon: true,
                            onDayChanged: (day) {
                              setState(() => _selectedDay = day);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // 导航组件内部已处理底部安全区，避免像首页一样重复叠加留白。
          bottomNavigationBar: AppBottomNav(
            selectedIndex: null,
            moreButtonKey: _moreButtonKey,
            moreOpen: _quickActionsOpen,
            onDestinationSelected: (index) =>
                AppTabNavigation.open(context, index, origin: 'activity'),
            onMorePressed: _openQuickActions,
          ),
        ),
        if (_quickActionsOpen)
          Positioned.fill(
            child: AppQuickActionsOverlay(
              origin: _quickActionOrigin!,
              onClose: () => setState(() => _quickActionsOpen = false),
              onActionSelected: (action) {
                if (AppQuickActionNavigation.open(
                  context,
                  action,
                  onActivityChanged: action == AppQuickAction.logActivity
                      ? _refreshSummary
                      : null,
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
}

class _ActivityHeroBackground extends StatelessWidget {
  const _ActivityHeroBackground();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.black, Colors.black, Colors.transparent],
        stops: [0, .58, 1],
      ).createShader(bounds),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/activity-track.webp', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66141B22),
                  Color(0x22141B22),
                  Color(0x55141B22),
                  Color(0xD914191E),
                  Color(0x0014191E),
                ],
                stops: [0, .20, .55, .82, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 活动页滚动时覆盖在固定头部下方的渐隐磨砂层。
class _ActivityScrollFrostedHeader extends StatelessWidget {
  const _ActivityScrollFrostedHeader({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => IgnorePointer(
      child: TweenAnimationBuilder<double>(
        key: const ValueKey('activity-scroll-frosted-header'),
        tween: Tween<double>(
          begin: 0,
          end: controller.hasClients && controller.offset > 6 ? 1 : 0,
        ),
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
        builder: (context, progress, child) => ClipRect(
          // 保持 BackdropFilter 直接参与页面合成，避免外层 ShaderMask、
          // ColorFiltered 或 Opacity 在 Web 上隔离背景采样。
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(
              sigmaX: 22 * progress,
              sigmaY: 22 * progress,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                // 原型在标题区更深、向下逐渐透明；滚动停止时色彩和模糊同步淡出。
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.fromRGBO(0, 0, 0, .5 * progress),
                    Color.fromRGBO(0, 0, 0, .32 * progress),
                    Colors.transparent,
                  ],
                  stops: const [0, .6, 1],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader({required this.onBack, required this.onHistoryReturn});

  final VoidCallback onBack;
  final VoidCallback onHistoryReturn;

  @override
  Widget build(BuildContext context) {
    return AppPageHeader(
      title: Text(context.l10n.activities, style: AppTypography.title),
      leading: Semantics(
        label: context.l10n.back,
        button: true,
        child: IconButton(
          onPressed: onBack,
          icon: const AppSvgIcon(AppSvgAssets.back, size: 21),
        ),
      ),
      trailing: Semantics(
        label: context.l10n.history,
        button: true,
        child: IconButton(
          onPressed: () async {
            final destination = await Navigator.of(context).push<int>(
              MaterialPageRoute<int>(
                builder: (_) => const ActivityHistoryPage(),
              ),
            );
            if (!context.mounted) return;
            onHistoryReturn();
            // 将历史页的首页选择交给活动页处理，保持原有返回链路。
            if (destination == 0) Navigator.of(context).pop(destination);
          },
          icon: const Icon(Icons.history, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _DailySummary extends StatefulWidget {
  const _DailySummary({
    required this.onStart,
    required this.onRegister,
    required this.initialDay,
    super.key,
  });

  final VoidCallback onStart;
  final VoidCallback onRegister;
  final int initialDay;

  @override
  State<_DailySummary> createState() => _DailySummaryState();
}

class _DailySummaryState extends State<_DailySummary> {
  final _history = ActivityWorkoutHistoryService();
  final _dailyHealth = ActivityDailyHealthService();
  final _calories = ActivityCaloriesService();
  final _sedentary = ActivitySedentaryService();
  late Future<_OverviewData> _data;
  String? _ownerId;
  String? _locale;
  bool _initialized = false;

  Future<void> refresh() async {
    final next = _load(_ownerId, _locale ?? context.l10n.localeName);
    setState(() {
      _data = next;
    });
    await next;
  }

  @override
  void dispose() {
    _dailyHealth.dispose();
    _calories.dispose();
    _sedentary.dispose();
    super.dispose();
  }

  Future<_OverviewData> _load(String? ownerId, String locale) async {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day - widget.initialDay);
    final results = await Future.wait<Object?>(
      [
        _history.fetchPage(startDate: dayStart, endDate: dayStart),
        LocalActivitySessionStore(ownerId).load(),
        // The backend already exposes the same scored daily load and
        // personal baseline used by the activity history screen.
        _history.fetchLoadTrend(days: 30, endDate: dayStart),
        // Warm the shared directory so operator renames and isTraining edits
        // reach the counters below on the first frame, not after the picker
        // has been opened once.
        ActivityDirectoryStore.instance.ensureLoaded(locale: locale),
        _dailyHealth.load(dayStart),
        _calories.fetchBaseline(dayStart),
        _sedentary.load(dayStart),
      ].map((future) async {
        try {
          return await future;
        } catch (error) {
          return error;
        }
      }),
    );
    final page = results[0] is ActivityWorkoutHistoryPage
        ? results[0] as ActivityWorkoutHistoryPage
        : null;
    final sessions = results[1] is List<Map<String, dynamic>>
        ? results[1] as List<Map<String, dynamic>>
        : const <Map<String, dynamic>>[];
    final remoteIds = page?.items.map((item) => item.id).toSet() ?? <String>{};
    final localRows = sessions.where((session) {
      final start = DateTime.tryParse(
        '${session['startedAt'] ?? ''}',
      )?.toLocal();
      if (start == null ||
          start.year != dayStart.year ||
          start.month != dayStart.month ||
          start.day != dayStart.day) {
        return false;
      }
      return session['syncStatus'] != 'uploaded' ||
          !remoteIds.contains(session['remoteWorkoutId']);
    }).toList();
    return _OverviewData(
      workouts: page?.items ?? const [],
      localSessions: localRows,
      historyError: results[0] is! ActivityWorkoutHistoryPage
          ? results[0]
          : null,
      localError: results[1] is List<Map<String, dynamic>> ? null : results[1],
      loadTrend: results[2] is ActivityWorkoutLoadTrend
          ? results[2] as ActivityWorkoutLoadTrend
          : null,
      loadTrendError: results[2] is ActivityWorkoutLoadTrend
          ? null
          : results[2],
      activityTypes: results[3] is ActivityTypeDirectoryData
          ? (results[3] as ActivityTypeDirectoryData).types
          : ActivityDirectoryStore.instance.types,
      dailyHealth: results[4] is ActivityDailyHealthMetrics
          ? results[4] as ActivityDailyHealthMetrics
          : const ActivityDailyHealthMetrics(),
      calorieBaseline: results[5] is (int?, int?)
          ? results[5] as (int?, int?)
          : (null, null),
      sedentary: results[6] is ActivitySedentaryData
          ? results[6] as ActivitySedentaryData
          : const ActivitySedentaryData(dataStatus: 'error'),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = AuthScope.maybeOf(context)?.userId;
    final locale = context.l10n.localeName;
    if (!_initialized || owner != _ownerId || locale != _locale) {
      _ownerId = owner;
      _locale = locale;
      _initialized = true;
      _data = _load(owner, locale);
    }
  }

  @override
  void didUpdateWidget(covariant _DailySummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialDay != widget.initialDay) {
      _data = _load(_ownerId, _locale ?? context.l10n.localeName);
    }
  }

  Future<void> _openHistoryEntry(_OverviewEntry entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ActivityHistoryPage(
          initialWorkoutId:
              entry.remote?.id ??
              entry.local?['remoteWorkoutId'] as String? ??
              entry.local?['sessionId'] as String?,
          initialWorkout: entry.remote,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _data = _load(_ownerId, _locale ?? context.l10n.localeName);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return FutureBuilder<_OverviewData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.connectionState == ConnectionState.waiting
            ? null
            : snapshot.data;
        // Training counters exclude recovery and daily activities; the
        // activity list below still shows every recorded session.
        final trainingWorkouts =
            data?.workouts
                .where(
                  (item) => ActivityTrainingScope.isTrainingId(item.activityId),
                )
                .toList() ??
            const <ActivityWorkoutSummary>[];
        final trainingLocal =
            data?.localSessions
                .where(ActivityTrainingScope.isTrainingSession)
                .toList() ??
            const <Map<String, dynamic>>[];
        final count = trainingWorkouts.length + trainingLocal.length;
        final minutes =
            ((trainingWorkouts.fold<int>(
                  0,
                  (sum, item) => sum + item.activeSeconds,
                )) +
                (trainingLocal.fold<int>(
                  0,
                  (sum, item) =>
                      sum +
                      ((item['durationMilliseconds'] as num?)?.toInt() ?? 0) ~/
                          1000,
                ))) ~/
            60;
        final now = DateTime.now();
        final selectedDate = DateTime(
          now.year,
          now.month,
          now.day - widget.initialDay,
        );
        final selectedDateKey =
            '${selectedDate.year.toString().padLeft(4, '0')}-'
            '${selectedDate.month.toString().padLeft(2, '0')}-'
            '${selectedDate.day.toString().padLeft(2, '0')}';
        ActivityWorkoutLoadDay? selectedLoad;
        for (final day
            in data?.loadTrend?.items ?? const <ActivityWorkoutLoadDay>[]) {
          if (day.date == selectedDateKey) {
            selectedLoad = day;
            break;
          }
        }
        final entries = <_OverviewEntry>[
          ...?data?.workouts.map((item) => _OverviewEntry.remote(item)),
          ...?data?.localSessions.map((item) => _OverviewEntry.local(item)),
        ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _WorkoutLoadHero(
              load: selectedLoad != null && selectedLoad.scoredSessions > 0
                  ? selectedLoad.load
                  : null,
              normalLow: data?.loadTrend?.normalLow,
              normalHigh: data?.loadTrend?.normalHigh,
              hasScoredSessions: (selectedLoad?.scoredSessions ?? 0) > 0,
              loadFailed: data?.loadTrendError != null,
            ),
            const SizedBox(height: 8),
            if (snapshot.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator(minHeight: 2)
            else if (data?.historyError != null ||
                data?.localError != null ||
                data?.loadTrendError != null ||
                data?.dailyHealth.summaryError != null ||
                data?.dailyHealth.preferencesError != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.vitalityLoadingFailed,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _data = _load(
                        _ownerId,
                        _locale ?? context.l10n.localeName,
                      );
                    }),
                    child: Text(strings.workoutHistoryRetry),
                  ),
                ],
              )
            else if (count == 0)
              Text(
                // A day with only recovery/daily activities is not "no records":
                // the list below still shows them, so explain the zero training
                // count instead of contradicting the visible rows.
                entries.isEmpty
                    ? strings.workoutHistoryEmpty
                    : strings.workoutHistoryNoTraining,
                style: AppTypography.homeBody.copyWith(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            const SizedBox(height: 46),
            _ActivityActions(
              onStart: widget.onStart,
              onRegister: widget.onRegister,
            ),
            const SizedBox(height: 36),
            _OverviewSectionTitle(
              strings.dayInNumbers,
              icon: Icons.bolt_outlined,
            ),
            _RealActivityMetrics(
              metrics: data?.dailyHealth,
              baseline: data?.calorieBaseline ?? (null, null),
              sedentary: data?.sedentary,
              day: widget.initialDay,
              onReturn: () {
                final next = _load(
                  _ownerId,
                  _locale ?? context.l10n.localeName,
                );
                setState(() {
                  _data = next;
                });
              },
            ),
            const SizedBox(height: 36),
            _OverviewSectionTitle(
              strings.modalities,
              icon: Icons.apps_outlined,
              actionLabel: strings.viewAll,
              onAction: () async {
                await openActivitySelection(context);
                if (!mounted) return;
                setState(() {
                  _data = _load(_ownerId, _locale ?? context.l10n.localeName);
                });
              },
            ),
            _RecentActivityTypes(
              types: data?.activityTypes ?? const [],
              onSelect: (type) async {
                await openActivityType(context, type);
                if (!mounted) return;
                setState(() {
                  _data = _load(_ownerId, _locale ?? context.l10n.localeName);
                });
              },
            ),
            const SizedBox(height: 36),
            _OverviewSectionTitle(
              widget.initialDay == 0
                  ? strings.todayActivities
                  : '${strings.activities} · ${selectedDate.day}/${selectedDate.month}',
              icon: Icons.history,
              trailingLabel: strings.workoutHistoryTotalActiveMinutes(minutes),
            ),
            if (entries.isEmpty)
              Text(
                strings.workoutHistoryEmpty,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              )
            else
              for (var index = 0; index < entries.length; index++) ...[
                _OverviewActivityRow(
                  entry: entries[index],
                  onTap: () => _openHistoryEntry(entries[index]),
                ),
                if (index < entries.length - 1)
                  const Divider(height: 1, color: Color(0x2639434B)),
              ],
          ],
        );
      },
    );
  }
}

class _OverviewData {
  const _OverviewData({
    required this.workouts,
    required this.localSessions,
    this.loadTrend,
    this.activityTypes = const [],
    this.dailyHealth = const ActivityDailyHealthMetrics(),
    this.calorieBaseline = (null, null),
    this.sedentary,
    this.loadTrendError,
    this.historyError,
    this.localError,
  });
  final List<ActivityWorkoutSummary> workouts;
  final List<Map<String, dynamic>> localSessions;
  final ActivityWorkoutLoadTrend? loadTrend;
  final List<ActivityType> activityTypes;
  final ActivityDailyHealthMetrics dailyHealth;
  final (int?, int?) calorieBaseline;
  final ActivitySedentaryData? sedentary;
  final Object? loadTrendError;
  final Object? historyError;
  final Object? localError;
}

class _WorkoutLoadHero extends StatelessWidget {
  const _WorkoutLoadHero({
    required this.load,
    required this.normalLow,
    required this.normalHigh,
    required this.hasScoredSessions,
    required this.loadFailed,
  });

  final int? load;
  final int? normalLow;
  final int? normalHigh;
  final bool hasScoredSessions;
  final bool loadFailed;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final low = normalLow;
    final high = normalHigh;
    final hasBaseline = low != null && high != null;
    final inRange =
        load != null &&
        low != null &&
        high != null &&
        load! >= low &&
        load! <= high;
    final status = loadFailed
        ? strings.workoutLoadTrendUnavailable
        : !hasScoredSessions
        ? strings.workoutLoadTrendUnavailable
        : !hasBaseline
        ? strings.activityLoadNoBaseline
        : inRange
        ? strings.workoutLoadTrendNormal
        : (load! < normalLow!
              ? strings.activityLoadBelowRange
              : strings.activityLoadAboveRange);

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                load?.toString() ?? '—',
                style: AppTypography.hero.copyWith(fontSize: 68),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    status.toUpperCase(),
                    style: AppTypography.kicker.copyWith(
                      color: inRange ? AppColors.sage : AppColors.textSecondary,
                      fontSize: 11,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            strings.workoutLoadTrendTitle,
            style: AppTypography.homeTitle.copyWith(
              fontSize: 32,
              fontWeight: FontWeight.w400,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            loadFailed
                ? strings.vitalityLoadingFailed
                : !hasScoredSessions
                ? strings.workoutLoadTrendUnscored
                : hasBaseline
                ? '${strings.workoutLoadTrendMethod} · $normalLow–$normalHigh'
                : '${strings.workoutLoadTrendMethod}. ${strings.workoutLoadTrendBaselineBuilding}',
            style: AppTypography.homeBody.copyWith(
              fontSize: 15,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewEntry {
  const _OverviewEntry.remote(this.remote) : local = null;
  const _OverviewEntry.local(this.local) : remote = null;
  final ActivityWorkoutSummary? remote;
  final Map<String, dynamic>? local;
  DateTime get startedAt =>
      remote?.startAt ??
      DateTime.tryParse('${local?['startedAt'] ?? ''}') ??
      DateTime.fromMillisecondsSinceEpoch(0);
  String get activityId =>
      remote?.activityId ?? '${local?['activityId'] ?? ''}';
  int? get averageHeartRate =>
      remote?.averageHeartRate ?? (local?['avgHeartRate'] as num?)?.round();
  int? get load => remote?.load ?? (local?['load'] as num?)?.round();
  int get seconds =>
      remote?.activeSeconds ??
      ((local?['durationMilliseconds'] as num?)?.toInt() ?? 0) ~/ 1000;
}

class _RealActivityMetrics extends StatelessWidget {
  const _RealActivityMetrics({
    required this.metrics,
    required this.baseline,
    required this.sedentary,
    required this.day,
    required this.onReturn,
  });
  final ActivityDailyHealthMetrics? metrics;
  final (int?, int?) baseline;
  final ActivitySedentaryData? sedentary;
  final int day;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The reference keeps four daily activity metrics in a 2 × 2 grid.
        // Its cards sit 6 px from the screen edge; the heading keeps the
        // page's regular 24 px inset.
        final gridWidth = constraints.maxWidth + 36;
        final width = (gridWidth - 6) / 2;
        return SizedBox(
          height: 290,
          child: OverflowBox(
            alignment: Alignment.center,
            minWidth: gridWidth,
            maxWidth: gridWidth,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _RealMetricCard(
                  key: const ValueKey('activity-metric-active-calories'),
                  width: width,
                  icon: Icons.water_drop_outlined,
                  label: l.activityMetricActiveCalories,
                  value: _number(m?.activeCalories, l.localeName),
                  unit: m?.activeCalories == null ? '' : 'kcal',
                  supporting: baseline.$1 == null || baseline.$2 == null
                      ? null
                      : l.activityCaloriesCardRange(
                          _number(baseline.$1, l.localeName),
                          _number(baseline.$2, l.localeName),
                        ),
                  status:
                      day == 0 ||
                          m?.activeCalories == null ||
                          baseline.$1 == null ||
                          baseline.$2 == null
                      ? null
                      : m!.activeCalories! < baseline.$1!
                      ? l.activityCaloriesBelow
                      : m.activeCalories! > baseline.$2!
                      ? l.activityCaloriesAbove
                      : l.activityCaloriesNormal,
                  statusColor:
                      m?.activeCalories != null &&
                          baseline.$1 != null &&
                          m!.activeCalories! < baseline.$1!
                      ? AppColors.signalAttention
                      : AppColors.sage,
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ActivityCaloriesDetailPage(initialDay: day),
                      ),
                    );
                    if (context.mounted) onReturn();
                  },
                  detail: m?.activeCalories == null
                      ? l.activityMetricDetailMissing
                      : l.activityMetricDetailHealth,
                ),
                _RealMetricCard(
                  key: const ValueKey('activity-metric-active-minutes'),
                  width: width,
                  icon: Icons.bolt_outlined,
                  label: l.activityMetricActiveMinutes,
                  value: _number(m?.activeMinutes, l.localeName),
                  unit: m?.activeMinutes == null ? '' : 'min',
                  progress: _goalProgress(
                    m?.activeMinutes,
                    m?.activeMinutesGoal,
                  ),
                  supporting:
                      m?.activeMinutes == null ||
                          m?.activeMinutesGoal == null ||
                          m!.activeMinutesGoal! <= 0
                      ? null
                      : m.activeMinutes! >= m.activeMinutesGoal!
                      ? l.activityGoalReached
                      : l.activityMinutesRemaining(
                          m.activeMinutesGoal! - m.activeMinutes!,
                        ),
                  detail: m?.activeMinutes == null
                      ? l.activityMetricDetailMissing
                      : l.activityMetricDetailHealth,
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ActivityMinutesDetailPage(initialDay: day),
                      ),
                    );
                    if (context.mounted) onReturn();
                  },
                ),
                _RealMetricCard(
                  key: const ValueKey('activity-metric-steps'),
                  width: width,
                  icon: Icons.directions_walk_outlined,
                  label: l.activityMetricSteps,
                  value: _number(m?.steps, l.localeName),
                  unit: '',
                  progress: _goalProgress(m?.steps, m?.stepGoal),
                  supporting: _goalRemaining(l, m?.steps, m?.stepGoal),
                  detail: m?.steps == null
                      ? l.activityMetricDetailMissing
                      : l.activityMetricDetailHealth,
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ActivityStepsDetailPage(initialDay: day),
                      ),
                    );
                    if (context.mounted) onReturn();
                  },
                ),
                _RealMetricCard(
                  key: const ValueKey('activity-metric-resting-time'),
                  width: width,
                  icon: Icons.event_seat_outlined,
                  label: l.activityMetricRestingTime,
                  value: sedentary?.totalMinutes == null
                      ? '—'
                      : formatSedentaryMinutes(sedentary!.totalMinutes),
                  unit: '',
                  status: switch (sedentary?.evaluatedStatus) {
                    'stable' => l.activitySedentaryStable,
                    'below' => l.activitySedentaryBelow,
                    'above' => l.activitySedentaryAbove,
                    _ => null,
                  },
                  statusColor: AppColors.signalAttention,
                  supporting:
                      sedentary?.normalMin != null &&
                          sedentary?.normalMax != null
                      ? l.activitySedentaryNormalRange(
                          formatSedentaryMinutes(sedentary!.normalMin),
                          formatSedentaryMinutes(sedentary!.normalMax),
                        )
                      : sedentary?.totalMinutes == null
                      ? l.activityMetricDetailMissing
                      : null,
                  detail: l.activitySedentaryNoSource,
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ActivitySedentaryDetailPage(initialDay: day),
                      ),
                    );
                    if (context.mounted) onReturn();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static int? _goalProgress(int? value, int? goal) =>
      value == null || goal == null || goal <= 0
      ? null
      : ((value * 100) / goal).round().clamp(0, 999);

  static String? _goalRemaining(AppLocalizations l, int? value, int? goal) {
    if (value == null || goal == null || goal <= 0) return null;
    final remaining = (goal - value).clamp(0, goal);
    return remaining == 0
        ? l.activityGoalReached
        : l.activityGoalRemaining(_number(remaining, l.localeName));
  }

  static String _number(int? value, String locale) {
    if (value == null) return '—';
    return NumberFormat.decimalPattern(locale).format(value);
  }
}

class _RealMetricCard extends StatelessWidget {
  const _RealMetricCard({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    this.progress,
    this.supporting,
    this.status,
    this.statusColor,
    this.onTap,
    required this.detail,
    super.key,
  });
  final double width;
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final int? progress;
  final String? supporting;
  final String? status;
  final Color? statusColor;
  final VoidCallback? onTap;
  final String detail;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$label, $value ${unit.isEmpty ? '' : unit}',
    child: InkWell(
      borderRadius: BorderRadius.circular(AppHomeStyle.radius),
      onTap:
          onTap ??
          () => showModalBottomSheet<void>(
            context: context,
            backgroundColor: const Color(0xFF20272D),
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTypography.homeTitle),
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        text: value,
                        style: AppTypography.hero.copyWith(fontSize: 42),
                        children: [
                          if (unit.isNotEmpty)
                            TextSpan(
                              text: ' $unit',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(detail, style: AppTypography.homeBody),
                  ],
                ),
              ),
            ),
          ),
      child: Container(
        width: width,
        height: 142,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF1E252B),
          borderRadius: BorderRadius.circular(AppHomeStyle.radius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppHomeStyle.label,
                  ),
                ),
                Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
              ],
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  text: value,
                  style: AppHomeStyle.title.copyWith(fontSize: 30, height: 1),
                  children: [
                    if (unit.isNotEmpty)
                      TextSpan(
                        text: ' $unit',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),
            if (status != null)
              Text(
                status!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppHomeStyle.kicker.copyWith(
                  color: statusColor ?? AppColors.sage,
                ),
              ),
            if (progress != null)
              Text(
                context.l10n.activityGoalProgress(progress!),
                style: AppHomeStyle.kicker.copyWith(
                  color: progress! >= 100
                      ? AppColors.sage
                      : AppColors.signalAttention,
                ),
              )
            else if (supporting != null)
              Text(
                supporting!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppHomeStyle.label.copyWith(color: AppColors.textMuted),
              ),
            if (supporting != null && progress != null)
              Text(
                supporting!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppHomeStyle.label.copyWith(color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    ),
  );
}

class _RecentActivityTypes extends StatelessWidget {
  const _RecentActivityTypes({required this.types, required this.onSelect});
  final List<ActivityType> types;
  final ValueChanged<ActivityType> onSelect;

  @override
  Widget build(BuildContext context) {
    final featured = _featured(types);
    if (featured.isEmpty) {
      return Text(
        context.l10n.recentModalitiesUnavailable,
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        // The section title follows the page inset; the modality cards sit
        // closer to the viewport edge in the design.
        final rowWidth = constraints.maxWidth + 36;
        return SizedBox(
          height: 112,
          child: OverflowBox(
            alignment: Alignment.center,
            minWidth: rowWidth,
            maxWidth: rowWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < featured.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => onSelect(featured[i]),
                      child: Container(
                        height: 112,
                        padding: const EdgeInsets.fromLTRB(16, 20, 12, 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E2428),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ActivityTypeIcon(
                              type: featured[i],
                              fallback: _activityIconForKey(
                                featured[i].iconKey ?? '',
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activityTypeLocalizedName(
                                    featured[i],
                                    context.l10n,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.label,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _description(featured[i], context.l10n),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  List<ActivityType> _featured(List<ActivityType> all) {
    if (all.isEmpty) return const [];
    final strength =
        all.where((t) => t.id == 'musculacao').firstOrNull ??
        all
            .where(
              (t) =>
                  t.usesStrengthSets || t.category == ActivityCategory.strength,
            )
            .firstOrNull;
    final run =
        all.where((t) => t.id == 'corrida').firstOrNull ??
        all
            .where((t) => _matches(t, const ['run', 'corrida', 'jog']))
            .firstOrNull;
    final walk =
        all.where((t) => t.id == 'caminhada').firstOrNull ??
        all.where((t) => _matches(t, const ['walk', 'caminh'])).firstOrNull;
    final result = <ActivityType>[];
    for (final type in [strength, run, walk, ...all]) {
      if (type != null && !result.any((item) => item.id == type.id)) {
        result.add(type);
      }
      if (result.length == 3) break;
    }
    return result;
  }

  bool _matches(ActivityType type, List<String> terms) {
    final text =
        '${type.id} ${type.displayName ?? ''} ${type.searchAliases.join(' ')}'
            .toLowerCase();
    return terms.any(text.contains);
  }

  String _description(ActivityType type, AppLocalizations strings) {
    if (type.usesStrengthSets || type.category == ActivityCategory.strength) {
      return strings.activityDemoSetsAndWeight;
    }
    if (type.hasRouteToggle ||
        type.livePageFamily == ActivityLivePageFamily.map) {
      return strings.activityDemoWithGps;
    }
    return type.description ?? activityTypeLocalizedName(type, strings);
  }

  IconData _activityIconForKey(String key) => switch (key) {
    'runner' => Icons.directions_run,
    'walking' => Icons.directions_walk,
    'bike' => Icons.directions_bike,
    'mountain' => Icons.terrain,
    'elliptical' => Icons.sports_gymnastics,
    'ball' => Icons.sports_volleyball,
    'glove' => Icons.sports_mma,
    'racket' => Icons.sports_tennis,
    'home' => Icons.home_outlined,
    'rowing' => Icons.rowing,
    'surfboard' || 'waves' => Icons.surfing,
    'snow' || 'ice' => Icons.ac_unit,
    'pulse' => Icons.monitor_heart_outlined,
    'kettlebell' || 'dumbbell' => Icons.fitness_center,
    'functional' => Icons.sports_gymnastics,
    'flame' => Icons.local_fire_department_outlined,
    'swimming' => Icons.pool,
    'dance' => Icons.music_note,
    'lotus' || 'stretch' => Icons.self_improvement,
    _ => Icons.sports,
  };
}

class _OverviewActivityRow extends StatelessWidget {
  const _OverviewActivityRow({required this.entry, required this.onTap});
  final _OverviewEntry entry;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final type = resolveActivityType(entry.activityId);
    final title = entry.local?['activityName'] is String
        ? entry.local!['activityName'] as String
        : type == null
        ? entry.activityId
        : activityTypeLocalizedName(type, context.l10n);
    final date = entry.startedAt.toLocal();
    final averageHeartRate = entry.averageHeartRate;
    final load = entry.load;
    final secondary = [
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
      '${entry.seconds ~/ 60} min',
      if (averageHeartRate != null) '$averageHeartRate bpm',
    ].join('  ·  ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: type == null
                  ? const Icon(
                      Icons.fitness_center,
                      color: AppColors.textSecondary,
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
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    secondary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (load != null) ...[
              const SizedBox(width: 8),
              Text('$load', style: AppTypography.label),
              const SizedBox(width: 4),
              Text(
                context.l10n.activityLoadUnit,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OverviewSectionTitle extends StatelessWidget {
  const _OverviewSectionTitle(
    this.label, {
    required this.icon,
    this.actionLabel,
    this.onAction,
    this.trailingLabel,
  });

  final String label;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final summaryWidth = trailingLabel == null
            ? 0.0
            : (constraints.maxWidth * .36).clamp(108.0, 132.0).toDouble();
        return Row(
          crossAxisAlignment: trailingLabel == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: trailingLabel == null ? 0 : 3),
              child: Icon(icon, size: 19, color: AppColors.textSecondary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: trailingLabel == null ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.section.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            if (trailingLabel != null) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: summaryWidth,
                child: Text(
                  trailingLabel!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                    height: 1.25,
                  ),
                ),
              ),
            ],
            if (actionLabel != null && onAction != null)
              TextButton.icon(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.chevron_right, size: 18),
                label: Text(actionLabel!),
              ),
          ],
        );
      },
    ),
  );
}

/// 仅用于还原网页原型的静态演示数据，不代表设备同步结果或正式算法输出。
class _ActivityActions extends StatelessWidget {
  const _ActivityActions({required this.onStart, required this.onRegister});

  final VoidCallback onStart;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    const actionRadius = BorderRadius.all(Radius.circular(999));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.wb_sunny_outlined,
              size: 19,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                context.l10n.todayPlanPrompt,
                style: AppTypography.section.copyWith(letterSpacing: -.24),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final actionsWidth = constraints.maxWidth
                .clamp(0.0, 328.0)
                .toDouble();
            return Center(
              child: SizedBox(
                key: const ValueKey('activity-overview-action-row'),
                width: actionsWidth,
                height: 48,
                child: Row(
                  children: [
                    Expanded(
                      child: AppFrostedSurface(
                        key: const ValueKey(
                          'activity-overview-register-surface',
                        ),
                        borderRadius: actionRadius,
                        blurSigma: 14,
                        saturation: 1.5,
                        tintColor: AppColors.sheetGlassTint,
                        child: DecoratedBox(
                          key: const ValueKey(
                            'activity-overview-register-highlight',
                          ),
                          // 原型按钮没有整圈描边，只保留顶部的内侧高光线。
                          decoration: BoxDecoration(
                            borderRadius: actionRadius,
                            border: Border(
                              top: BorderSide(
                                color: AppColors.sheetGlassBorder,
                              ),
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: const ValueKey(
                                'activity-overview-register-button',
                              ),
                              onTap: onRegister,
                              borderRadius: actionRadius,
                              child: Center(
                                child: Text(
                                  context.l10n.register,
                                  style: AppTypography.label.copyWith(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('activity-overview-start-button'),
                        onPressed: onStart,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.textPrimary,
                          foregroundColor: AppColors.onAction,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: const StadiumBorder(),
                          textStyle: AppTypography.label.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                          ),
                        ),
                        child: Text(context.l10n.startActivityTitle),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
