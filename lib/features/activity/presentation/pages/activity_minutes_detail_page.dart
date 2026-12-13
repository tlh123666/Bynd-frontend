import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../core/network/api_client.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../../shared/navigation/app_tab_navigation.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../data/activity_minutes_service.dart';
import '../widgets/activity_cumulative_chart.dart';

class ActivityMinutesDetailPage extends StatefulWidget {
  const ActivityMinutesDetailPage({
    this.initialDay = 0,
    this.service,
    super.key,
  });
  final int initialDay;
  final ActivityMinutesService? service;

  @override
  State<ActivityMinutesDetailPage> createState() =>
      _ActivityMinutesDetailPageState();
}

class _ActivityMinutesDetailPageState extends State<ActivityMinutesDetailPage> {
  final _moreKey = GlobalKey();
  late final _service = widget.service ?? ActivityMinutesService();
  late int _day = widget.initialDay;
  late Future<ActivityMinutesData> _data = _service.load(_date);
  bool _expanded = false;
  bool _moreOpen = false;
  Rect? _moreOrigin;

  DateTime get _date {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - _day);
  }

  void _refresh() => setState(() => _data = _service.load(_date));

  void _openMore() {
    final box = _moreKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    setState(() {
      _moreOrigin = box.localToGlobal(Offset.zero) & box.size;
      _moreOpen = true;
    });
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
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
                      l.activityMetricActiveMinutes,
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
                      _data = _service.load(_date);
                    }),
                  ),
                  Expanded(
                    child: FutureBuilder<ActivityMinutesData>(
                      future: _data,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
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
                        return _content(snapshot.data!);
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
              pageKey: 'activity-minutes',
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
                    message: l.comingSoon(
                      action.localizedLabel(l).replaceAll('\n', ' '),
                    ),
                  );
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _content(ActivityMinutesData data) {
    final l = context.l10n;
    final total = data.total;
    final goal = data.goal;
    final percent = data.percent;
    final remaining = data.remaining;
    final summaryFailure = data.summaryError;
    final needsAccess =
        summaryFailure is ApiException &&
        (summaryFailure.statusCode == 401 || summaryFailure.statusCode == 403);
    final analysis = total == null
        ? needsAccess
              ? l.activityMinutesAccessRequired
              : summaryFailure != null
              ? l.vitalityLoadingFailed
              : l.activityMinutesNoSyncedData
        : goal == null || goal <= 0
        ? l.activityMinutesAnalysisNoGoal(total)
        : remaining == 0
        ? l.activityMinutesAnalysisReached(goal, total)
        : l.activityMinutesAnalysisGoal(percent!, goal, remaining!, total);
    final fullAnalysis = total == null
        ? analysis
        : '$analysis ${l.activityMinutesGeneralAdvice}';
    final partial =
        data.summaryError != null ||
        data.goalError != null ||
        data.readingsError != null;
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
                key: const ValueKey('activity-minutes-total'),
                style: AppTypography.hero.copyWith(fontSize: 64, height: 1),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'min',
                      style: AppTypography.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (percent != null)
                      Text(
                        l.activityGoalProgress(percent).toUpperCase(),
                        style: AppTypography.kicker.copyWith(
                          color: percent >= 100
                              ? AppColors.sage
                              : AppColors.signalAttention,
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
              fullAnalysis,
              maxLines: _expanded ? null : 3,
              overflow: _expanded ? null : TextOverflow.fade,
              style: AppTypography.homeBody.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
                fontSize: 15,
              ),
            ),
          ),
          if (total != null)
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
          if (goal == null || goal <= 0)
            Text(l.activityMinutesNoGoal, style: AppTypography.caption),
          if (partial)
            Row(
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
          const SizedBox(height: 48),
          if (data.points.isEmpty)
            SizedBox(
              height: 300,
              child: Center(
                child: Text(
                  l.activityMinutesChartMissing,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            )
          else ...[
            ActivityCumulativeChart(
              key: ValueKey('minutes-chart-$_day'),
              points: [
                for (final p in data.points)
                  ActivityCumulativePoint(
                    p.at.hour * 60 + p.at.minute,
                    p.total,
                  ),
              ],
              goal: goal,
              unit: 'min',
              locale: l.localeName,
            ),
            const SizedBox(height: 10),
            Text(
              l.activityMinutesChartPartial,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 52),
          Row(
            children: [
              const Icon(
                Icons.bolt_outlined,
                color: AppColors.textSecondary,
                size: 22,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  l.activityMinutesIntensity,
                  style: AppTypography.section.copyWith(fontSize: 20),
                ),
              ),
              if (total != null)
                Text(
                  l.activityCaloriesTotalMinutes(total),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _intensityRow(
            l.activityMinutesVigorous,
            l.activityMinutesVigorousHint,
            data.intensity['vigorous'],
          ),
          _intensityRow(
            l.activityMinutesModerate,
            l.activityMinutesModerateHint,
            data.intensity['moderate'],
          ),
          _intensityRow(
            l.activityMinutesLight,
            l.activityMinutesLightHint,
            data.intensity['light'],
          ),
          const SizedBox(height: 12),
          Text(
            data.intensity.isEmpty
                ? l.activityMinutesIntensityMissing
                : l.activityMinutesIntensityPartial,
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _intensityRow(String title, String hint, int? minutes) => Container(
    padding: const EdgeInsets.symmetric(vertical: 17),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0x22FFFFFF))),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.body),
              Text(
                hint,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        Text(minutes?.toString() ?? '—', style: AppTypography.section),
        const SizedBox(width: 4),
        Text(
          'min',
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
      ],
    ),
  );
}
