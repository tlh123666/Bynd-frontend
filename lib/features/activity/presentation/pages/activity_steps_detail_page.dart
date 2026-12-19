import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../../shared/navigation/app_tab_navigation.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../../device/application/device_scope.dart';
import '../../../device/data/device_gateways.dart';
import '../../../steps/data/band_steps_sync.dart';
import '../../data/activity_steps_service.dart';
import '../widgets/activity_cumulative_chart.dart';

class ActivityStepsDetailPage extends StatefulWidget {
  const ActivityStepsDetailPage({this.initialDay = 0, this.service, super.key});
  final int initialDay;
  final ActivityStepsService? service;

  @override
  State<ActivityStepsDetailPage> createState() =>
      _ActivityStepsDetailPageState();
}

class _ActivityStepsDetailPageState extends State<ActivityStepsDetailPage> {
  final _moreKey = GlobalKey();
  late final _service = widget.service ?? ActivityStepsService();
  late int _day = widget.initialDay;
  late Future<ActivityStepsData> _data = _service.load(_date);
  bool _expanded = false;
  bool _moreOpen = false;
  bool _refreshing = false;
  int? _healthRevision;
  Rect? _moreOrigin;

  DateTime get _date {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - _day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final revision = DeviceScope.maybeOf(context)?.healthHistoryRevision;
    if (_healthRevision != null &&
        _healthRevision != revision &&
        !_refreshing) {
      _data = _service.load(_date);
    }
    _healthRevision = revision;
  }

  void _refresh() => setState(() => _data = _service.load(_date));

  Future<void> _syncAndRefresh() async {
    if (_refreshing) return;
    _refreshing = true;
    final devices = DeviceScope.maybeOf(context);
    try {
      if (supportsNativeBand &&
          devices != null &&
          devices.device?.transportId != null &&
          !devices.isDemo &&
          !devices.busy &&
          !devices.loading) {
        if (devices.device?.connected != true) {
          await devices.refresh(throwOnFailure: true);
        }
        if (mounted && devices.device?.connected == true && !devices.busy) {
          final client = ApiClient.configured();
          try {
            await devices.syncHealthHistory(
              context.l10n.stepsSyncing,
              BandStepsSync(client).sync,
            );
          } finally {
            client.close();
          }
        }
      }
    } catch (_) {
      if (mounted) AppNotice.error(context, context.l10n.stepsSyncFailed);
    } finally {
      _refreshing = false;
      if (mounted) _refresh();
    }
    try {
      await _data;
    } catch (_) {
      /* The page renders request errors. */
    }
  }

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
                      l.activityMetricSteps,
                      style: AppTypography.title,
                    ),
                    leading: IconButton(
                      tooltip: l.back,
                      onPressed: () => Navigator.maybePop(context),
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
                    child: FutureBuilder<ActivityStepsData>(
                      future: _data,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Center(
                            child: TextButton(
                              onPressed: _refresh,
                              child: Text(l.workoutHistoryRetry),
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
              pageKey: 'activity-steps',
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

  Widget _content(ActivityStepsData data) {
    final l = context.l10n;
    final number = NumberFormat.decimalPattern(l.localeName);
    final total = data.total;
    final goal = data.goal;
    final percent = data.percent;
    final remaining = data.remaining;
    final needsAccess =
        data.error is ApiException &&
        (((data.error as ApiException).statusCode == 401) ||
            ((data.error as ApiException).statusCode == 403));
    final analysis = total == null
        ? needsAccess
              ? l.activityStepsAccessRequired
              : data.error != null
              ? l.vitalityLoadingFailed
              : kIsWeb
              ? l.activityStepsWebNoData
              : l.activityStepsNoSyncedData
        : goal == null || goal <= 0
        ? l.activityStepsAnalysisNoGoal(number.format(total))
        : remaining == 0
        ? l.activityStepsAnalysisReached(
            number.format(goal),
            number.format(total),
          )
        : l.activityStepsAnalysisGoal(
            percent!,
            number.format(goal),
            number.format(remaining!),
            number.format(total),
          );
    String? comparison;
    if (data.changePercentage != null &&
        data.normalMin != null &&
        data.normalMax != null) {
      final change = data.changePercentage!;
      final low = number.format(data.normalMin);
      final high = number.format(data.normalMax);
      comparison = change > 0
          ? l.activityStepsComparedAbove(change, low, high)
          : change < 0
          ? l.activityStepsComparedBelow(-change, low, high)
          : l.activityStepsComparedEqual(low, high);
    }
    final fullAnalysis = [
      analysis,
      ?comparison,
      if (data.points.isNotEmpty) l.activityStepsAnalysisAdvice,
    ].join(' ');
    final canExpand = total != null && fullAnalysis.length > 130;
    return RefreshIndicator(
      onRefresh: _syncAndRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 34, 24, 150),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    total == null ? '—' : number.format(total),
                    key: const ValueKey('activity-steps-total'),
                    style: AppTypography.hero.copyWith(fontSize: 64, height: 1),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.stepsUnit,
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
              maxLines: canExpand && !_expanded ? 3 : null,
              overflow: canExpand && !_expanded ? TextOverflow.fade : null,
              style: AppTypography.homeBody.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
                fontSize: 15,
              ),
            ),
          ),
          if (canExpand)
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
          if (total != null && (goal == null || goal <= 0))
            Text(l.activityStepsNoGoal, style: AppTypography.caption),
          if (data.error != null && !needsAccess)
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
          if (total == null && data.error == null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _syncAndRefresh,
                child: Text(l.workoutHistoryRetry),
              ),
            ),
          const SizedBox(height: 48),
          if (data.points.isEmpty)
            SizedBox(
              height: 320,
              child: Center(
                child: Text(
                  data.incompleteTimeline
                      ? l.activityStepsChartIncomplete
                      : l.activityStepsChartMissing,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            )
          else
            ActivityCumulativeChart(
              key: ValueKey('steps-chart-$_day'),
              points: [
                for (final p in data.points)
                  ActivityCumulativePoint(p.minute, p.total),
              ],
              goal: goal,
              locale: l.localeName,
              unit: l.activityStepsUntilHere,
              zoomToLatest: true,
              stepped: false,
            ),
        ],
      ),
    );
  }
}
