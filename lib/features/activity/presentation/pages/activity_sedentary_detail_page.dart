import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../../shared/navigation/app_tab_navigation.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../data/activity_sedentary_service.dart';
import '../widgets/activity_sedentary_chart.dart';

class ActivitySedentaryDetailPage extends StatefulWidget {
  const ActivitySedentaryDetailPage({
    this.initialDay = 0,
    this.service,
    super.key,
  });
  final int initialDay;
  final ActivitySedentaryService? service;

  @override
  State<ActivitySedentaryDetailPage> createState() =>
      _ActivitySedentaryDetailPageState();
}

class _ActivitySedentaryDetailPageState
    extends State<ActivitySedentaryDetailPage> {
  final _moreKey = GlobalKey();
  late final _service = widget.service ?? ActivitySedentaryService();
  late int _day = widget.initialDay;
  late Future<ActivitySedentaryData> _data = _service.load(_date);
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
                      l.activityMetricRestingTime,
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
                    child: FutureBuilder<ActivitySedentaryData>(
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
              pageKey: 'activity-sedentary',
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

  Widget _content(ActivitySedentaryData data) {
    final l = context.l10n;
    final total = formatSedentaryMinutes(data.totalMinutes);
    final status = switch (data.evaluatedStatus) {
      'stable' => l.activitySedentaryStable,
      'below' => l.activitySedentaryBelow,
      'above' => l.activitySedentaryAbove,
      _ => null,
    };
    final needsAccess =
        data.error is ApiException &&
        ((data.error as ApiException).statusCode == 401 ||
            (data.error as ApiException).statusCode == 403);
    final analysis = needsAccess
        ? l.activityStepsAccessRequired
        : data.error != null
        ? l.vitalityLoadingFailed
        : data.totalMinutes == null
        ? l.activitySedentaryNoSource
        : data.analysis != null && data.analysis!.isNotEmpty
        ? data.analysis!
        : data.normalMin != null && data.normalMax != null
        ? l.activitySedentaryAnalysis(
            total,
            formatSedentaryMinutes(data.normalMin),
            formatSedentaryMinutes(data.normalMax),
          )
        : l.activitySedentaryAnalysisNoRange(total);
    final canExpand = analysis.length > 130;
    String clock(DateTime instant) {
      final local = instant.toLocal();
      return '${local.hour.toString().padLeft(2, '0')}:'
          '${local.minute.toString().padLeft(2, '0')}';
    }

    return RefreshIndicator(
      onRefresh: () async {
        _refresh();
        await _data;
      },
      child: ListView(
        key: const ValueKey('activity-sedentary-scroll'),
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
                    total,
                    key: const ValueKey('activity-sedentary-total'),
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
                      l.activitySedentaryUnit,
                      style: AppTypography.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (status != null)
                      Text(
                        status,
                        style: AppTypography.kicker.copyWith(
                          color: AppColors.signalAttention,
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
          if (data.error != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _refresh,
                child: Text(l.workoutHistoryRetry),
              ),
            ),
          const SizedBox(height: 48),
          if (data.buckets.isEmpty)
            SizedBox(
              height: 320,
              child: Center(
                child: Text(
                  l.activitySedentaryChartMissing,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            )
          else
            ActivitySedentaryChart(
              key: ValueKey('sedentary-chart-$_day'),
              buckets: data.buckets,
              unit: l.activitySedentaryUnit,
            ),
          const SizedBox(height: 50),
          Row(
            children: [
              const Icon(
                Icons.event_seat_outlined,
                size: 20,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l.activitySedentaryPeriods,
                  style: AppTypography.homeTitle.copyWith(fontSize: 24),
                ),
              ),
              if (data.periodsTotalMinutes != null)
                Text(
                  l.activitySedentaryPeriodsTotal(
                    formatSedentaryMinutes(data.periodsTotalMinutes),
                  ),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (data.periods.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                l.activitySedentaryPeriodsMissing,
                style: AppTypography.body.copyWith(color: AppColors.textMuted),
              ),
            ),
          for (final period in data.periods) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            Text(
                              '${clock(period.start)} – '
                              '${clock(period.end)}',
                              style: AppTypography.body,
                            ),
                            if (period.isLong)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x333D3828),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  l.activitySedentaryLong,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.signalAttention,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Text(
                          l.activitySedentaryEndedAt(clock(period.end)),
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatSedentaryMinutes(period.durationMinutes),
                    style: AppTypography.body,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0x2639434B)),
          ],
        ],
      ),
    );
  }
}
