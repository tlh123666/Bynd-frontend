import '../../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../../shared/navigation/app_tab_navigation.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../core/auth/auth_scope.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../../../shared/widgets/day_calendar.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../activity_selection_flow.dart';
import '../../data/activity_workout_history_service.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/activity_type_directory_service.dart';
import '../../domain/services/activity_training_scope.dart';
import '../localization/activity_type_localizations.dart';
import '../widgets/activity_type_icon.dart';
import 'activity_history_page.dart';
import '../widgets/activity_registration_sheet.dart';

/// 活动总览页：对应网页原型的 `exercicio` 页面。
class ActivityOverviewPage extends StatefulWidget {
  const ActivityOverviewPage({super.key});

  @override
  State<ActivityOverviewPage> createState() => _ActivityOverviewPageState();
}

class _ActivityOverviewPageState extends State<ActivityOverviewPage> {
  final GlobalKey _moreButtonKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  bool _quickActionsOpen = false;
  Rect? _quickActionOrigin;
  int _selectedDay = 0;
  int _summaryRevision = 0;

  void _refreshSummary() {
    if (mounted) setState(() => _summaryRevision++);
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
          backgroundColor: const Color(0xFF100F0F),
          body: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF2A1C16),
                      Color(0xFF17110F),
                      Color(0xFF0D0B0A),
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
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        // 正文从固定头部下方开始，但滚动视口覆盖头部，内容可从头部后方经过。
                        padding: const EdgeInsets.fromLTRB(
                          24,
                          headerContentHeight + 74,
                          24,
                          128,
                        ),
                        child: _DailySummary(
                          key: ValueKey((_selectedDay, _summaryRevision)),
                          initialDay: _selectedDay,
                          onStart: () => openActivitySelection(context),
                          onRegister: () => ActivityRegistrationSheet.show(
                            context,
                            initialDay: _selectedDay,
                            onSaved: _refreshSummary,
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
                          ),
                          DayStrip(
                            day: _selectedDay,
                            tone: DayStripTone.ember,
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
        stops: [0, .66, 1],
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
                  Color(0x591A1614),
                  Color(0x1A1A1614),
                  Color(0x401A1614),
                  Color(0xBF1A1614),
                  Color(0x001A1614),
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
  const _ActivityHeader({required this.onBack});

  final VoidCallback onBack;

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
            if (!context.mounted || destination == null) return;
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
  late Future<_OverviewData> _data;
  String? _ownerId;
  String? _locale;
  bool _initialized = false;

  Future<_OverviewData> _load(String? ownerId, String locale) async {
    final selected = DateTime.now().subtract(Duration(days: widget.initialDay));
    final dayStart = DateTime(selected.year, selected.month, selected.day);
    final results = await Future.wait<Object?>(
      [
        _history.fetchPage(startDate: dayStart, endDate: dayStart),
        _history.fetchRecentActivities(locale: locale),
        LocalActivitySessionStore(ownerId).load(),
        // Warm the shared directory so operator renames and isTraining edits
        // reach the counters below on the first frame, not after the picker
        // has been opened once.
        ActivityDirectoryStore.instance.ensureLoaded(locale: locale),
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
    final recent = results[1] is List<ActivityRecentWorkoutType>
        ? results[1] as List<ActivityRecentWorkoutType>
        : const <ActivityRecentWorkoutType>[];
    final sessions = results[2] is List<Map<String, dynamic>>
        ? results[2] as List<Map<String, dynamic>>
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
      recentActivityTypes: recent,
      historyError: results[0] is! ActivityWorkoutHistoryPage
          ? results[0]
          : null,
      recentError: results[1] is List<ActivityRecentWorkoutType>
          ? null
          : results[1],
      localError: results[2] is List<Map<String, dynamic>> ? null : results[2],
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
        final entries = <_OverviewEntry>[
          ...?data?.workouts.map((item) => _OverviewEntry.remote(item)),
          ...?data?.localSessions.map((item) => _OverviewEntry.local(item)),
        ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$count', style: AppTypography.hero.copyWith(fontSize: 68)),
            const SizedBox(height: 3),
            Text(
              strings.workoutHistorySessions,
              style: AppTypography.kicker.copyWith(
                color: AppColors.sage,
                fontSize: 12,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              strings.workoutHistoryTotalActiveMinutes(minutes),
              style: AppTypography.homeTitle.copyWith(
                fontSize: 34,
                fontWeight: FontWeight.w400,
                height: 1.12,
              ),
            ),
            const SizedBox(height: 8),
            if (snapshot.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator(minHeight: 2)
            else if (data?.historyError != null ||
                data?.localError != null ||
                data?.recentError != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.workoutHistoryLoadError,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => _data = _load(
                        _ownerId,
                        _locale ?? context.l10n.localeName,
                      ),
                    ),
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
              // These cards follow the training scope: recovery/daily activities
              // are excluded, so the title must say "training" rather than imply
              // every activity of the day.
              strings.trainingDayNumbers,
              icon: Icons.bolt_outlined,
            ),
            _RealActivityMetrics(
              workouts: trainingWorkouts,
              local: trainingLocal,
            ),
            const SizedBox(height: 36),
            _OverviewSectionTitle(
              strings.modalities,
              icon: Icons.apps_outlined,
              actionLabel: strings.viewAll,
              onAction: () => openActivitySelection(context),
            ),
            _RecentActivityTypes(types: data?.recentActivityTypes ?? const []),
            const SizedBox(height: 36),
            _OverviewSectionTitle(
              strings.activities,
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
              for (final entry in entries) _OverviewActivityRow(entry: entry),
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
    required this.recentActivityTypes,
    this.historyError,
    this.recentError,
    this.localError,
  });
  final List<ActivityWorkoutSummary> workouts;
  final List<Map<String, dynamic>> localSessions;
  final List<ActivityRecentWorkoutType> recentActivityTypes;
  final Object? historyError;
  final Object? recentError;
  final Object? localError;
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
  int get seconds =>
      remote?.activeSeconds ??
      ((local?['durationMilliseconds'] as num?)?.toInt() ?? 0) ~/ 1000;
}

class _RealActivityMetrics extends StatelessWidget {
  const _RealActivityMetrics({required this.workouts, required this.local});
  final List<ActivityWorkoutSummary> workouts;
  final List<Map<String, dynamic>> local;
  @override
  Widget build(BuildContext context) {
    final distance =
        workouts.fold<int>(0, (sum, item) => sum + (item.distanceMeters ?? 0)) +
        local.fold<int>(
          0,
          (sum, item) => sum + ((item['distanceMeters'] as num?)?.round() ?? 0),
        );
    final calories = workouts.fold<int>(
      0,
      (sum, item) => sum + (item.calories ?? 0),
    );
    final hasCalories = workouts.any((item) => item.calories != null);
    final hasDistance = distance > 0;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _RealMetricCard(
          icon: Icons.timer_outlined,
          label: context.l10n.workoutHistoryActiveTime,
          value:
              '${(workouts.fold<int>(0, (sum, item) => sum + item.activeSeconds) + local.fold<int>(0, (sum, item) => sum + ((item['durationMilliseconds'] as num?)?.toInt() ?? 0) ~/ 1000)) ~/ 60}',
          unit: 'min',
        ),
        _RealMetricCard(
          icon: Icons.fitness_center,
          label: context.l10n.workoutHistorySessions,
          value: '${workouts.length + local.length}',
          unit: '',
        ),
        _RealMetricCard(
          icon: Icons.local_fire_department_outlined,
          label: context.l10n.activityMetricActiveCalories,
          value: hasCalories ? '$calories' : '—',
          unit: hasCalories ? 'kcal' : '',
        ),
        _RealMetricCard(
          icon: Icons.route_outlined,
          label: context.l10n.workoutHistoryDistance,
          value: hasDistance ? (distance / 1000).toStringAsFixed(1) : '—',
          unit: hasDistance ? 'km' : '',
        ),
      ],
    );
  }
}

class _RealMetricCard extends StatelessWidget {
  const _RealMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
  });
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  @override
  Widget build(BuildContext context) => Container(
    width: (MediaQuery.sizeOf(context).width - 54) / 2,
    height: 112,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFF1F1B19),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        Text.rich(
          TextSpan(
            text: value,
            style: AppTypography.signalValue.copyWith(fontSize: 30),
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
      ],
    ),
  );
}

class _RecentActivityTypes extends StatelessWidget {
  const _RecentActivityTypes({required this.types});
  final List<ActivityRecentWorkoutType> types;
  @override
  Widget build(BuildContext context) {
    if (types.isEmpty) {
      return Text(
        context.l10n.workoutHistoryEmpty,
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      );
    }
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: types.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final type = types[index];
          return Container(
            width: 118,
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 13),
            decoration: BoxDecoration(
              color: const Color(0xFF1F1B19),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  _activityIconForKey(type.iconKey),
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                Text(
                  type.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label,
                ),
              ],
            ),
          );
        },
      ),
    );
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
  const _OverviewActivityRow({required this.entry});
  final _OverviewEntry entry;
  @override
  Widget build(BuildContext context) {
    final type = resolveActivityType(entry.activityId);
    final title = entry.local?['activityName'] is String
        ? entry.local!['activityName'] as String
        : type == null
        ? entry.activityId
        : activityTypeLocalizedName(type, context.l10n);
    final date = entry.startedAt.toLocal();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: type == null
          ? const Icon(Icons.fitness_center)
          : ActivityTypeIcon(type: type, fallback: Icons.fitness_center),
      title: Text(title, style: AppTypography.label),
      subtitle: Text(
        '${date.month}/${date.day} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} · ${entry.seconds ~/ 60} min',
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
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
