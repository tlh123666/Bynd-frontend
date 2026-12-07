import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../design_system/design_system.dart';
import '../../../design_system/tokens/app_steps_style.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../shared/widgets/day_strip.dart';
import '../../atlas/presentation/pages/atlas_chat_page.dart';
import '../../device/application/device_scope.dart';
import '../../device/data/device_gateways.dart';
import '../../device/domain/device_models.dart';
import '../domain/steps_snapshot.dart';
import 'steps_intraday_chart.dart';

class StepsPage extends StatefulWidget {
  const StepsPage({
    required this.initialDay,
    required this.now,
    required this.load,
    this.sync,
    this.onDestinationSelected,
    this.demo = false,
    super.key,
  });

  final int initialDay;
  final DateTime Function() now;
  final Future<StepsSnapshot> Function(DateTime) load;
  final Future<int> Function(DeviceSnapshot)? sync;
  final ValueChanged<int>? onDestinationSelected;
  final bool demo;

  @override
  State<StepsPage> createState() => _StepsPageState();
}

class _StepsPageState extends State<StepsPage> {
  late int _day = widget.initialDay.clamp(0, 29);
  late Future<StepsSnapshot> _result;
  DateTime? _loadedDate;
  int? _revision;
  bool _expanded = false;
  bool _refreshing = false;
  final _moreKey = GlobalKey();
  Rect? _moreOrigin;

  DateTime get _date {
    final now = widget.now();
    return DateTime(now.year, now.month, now.day - _day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final revision = DeviceScope.maybeOf(context)?.healthHistoryRevision;
    if (_loadedDate != _date || (_revision != revision && !_refreshing)) {
      _load();
    }
    _revision = revision;
  }

  void _load() {
    _loadedDate = _date;
    _result = widget.load(_date);
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    final devices = DeviceScope.maybeOf(context);
    final sync = widget.sync;
    final l = context.l10n;
    try {
      if (supportsNativeBand &&
          sync != null &&
          devices?.device?.transportId != null &&
          !devices!.isDemo &&
          !devices.busy &&
          !devices.loading) {
        if (devices.device?.connected != true) {
          await devices.refresh(throwOnFailure: true);
        }
        if (mounted && devices.device?.connected == true && !devices.busy) {
          await devices.syncHealthHistory(l.stepsSyncing, sync);
        }
      }
    } catch (_) {
      if (mounted) AppNotice.error(context, l.stepsSyncFailed);
    } finally {
      _refreshing = false;
      if (mounted) setState(_load);
    }
    if (mounted) {
      try {
        await _result;
      } catch (_) {
        // FutureBuilder shows an error without replacing it with zero steps.
      }
    }
  }

  void _select(int day) {
    if (_day == day) return;
    setState(() {
      _day = day;
      _expanded = false;
      _load();
    });
  }

  void _more() {
    final box = _moreKey.currentContext?.findRenderObject();
    if (box is RenderBox) {
      setState(() => _moreOrigin = box.localToGlobal(Offset.zero) & box.size);
    }
  }

  void _navigate(int index) {
    if (widget.onDestinationSelected case final select?) {
      select(index);
    } else if (index == 1) {
      AtlasOverlayScope.show(context);
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final origin = _moreOrigin;
    return PopScope(
      canPop: origin == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _moreOrigin != null) setState(() => _moreOrigin = null);
      },
      child: Stack(
        children: [
          Scaffold(
            extendBody: true,
            backgroundColor: AppStepsStyle.canvas,
            body: SafeArea(
              bottom: false,
              child: AppGlassScrollHeader(
                height: 96,
                header: Column(
                  children: [
                    AppPageHeader(
                      height: 50,
                      title: Text(
                        l.stepsTitle,
                        style: AppHealthStyle.body.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      leading: IconButton(
                        tooltip: l.back,
                        icon: const AppSvgIcon(AppSvgAssets.back, size: 22),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                    DayStrip(
                      day: _day,
                      onDayChanged: _select,
                      showCalendarIcon: true,
                    ),
                  ],
                ),
                body: (inset) => RefreshIndicator(
                  onRefresh: _refresh,
                  edgeOffset: inset,
                  child: FutureBuilder<StepsSnapshot>(
                    future: _result,
                    builder: (context, state) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(18, inset + 20, 18, 108),
                      children: [
                        if (state.connectionState != ConnectionState.done)
                          const Padding(
                            padding: EdgeInsets.only(top: 72),
                            child: Center(child: AppLoadingIndicator()),
                          )
                        else if (state.hasError) ...[
                          Text(l.homeHistoryError, style: AppHealthStyle.body),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AppGlassPill(
                              label: l.homeRetry,
                              onPressed: () => setState(_load),
                            ),
                          ),
                        ] else if (state.data case final snapshot?)
                          ..._details(snapshot),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: AppBottomNav(
              selectedIndex: null,
              moreButtonKey: _moreKey,
              moreOpen: origin != null,
              onDestinationSelected: _navigate,
              onMorePressed: _more,
            ),
          ),
          if (origin != null)
            Positioned.fill(
              child: AppQuickActionsOverlay(
                origin: origin,
                onClose: () => setState(() => _moreOrigin = null),
                onActionSelected: (action) {
                  if (AppQuickActionNavigation.open(
                    context,
                    action,
                    demo: widget.demo,
                    date: _date,
                    onDestinationSelected: widget.onDestinationSelected,
                  )) {
                    setState(() => _moreOrigin = null);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _details(StepsSnapshot data) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat.decimalPattern(locale);
    final total = data.total;
    final goal = data.goal;
    final reached = total != null && total >= goal;
    final percent = total == null ? null : total * 100 ~/ goal;
    final points = data.cumulative;
    final average = data.average;
    final goalText = total == null
        ? l.homeNoMeasurement
        : reached
        ? l.stepsMetGoal(number.format(goal))
        : _day == 0
        ? l.stepsGoalRemaining(
            percent!,
            number.format(goal),
            number.format(goal - total),
          )
        : l.stepsGoalProgress(percent!, number.format(goal));
    final summary = total == null
        ? goalText
        : '$goalText ${_day == 0 ? l.stepsTodayTotal(number.format(total)) : l.stepsDayTotal(number.format(total))} ${l.stepsCountAllDay}';
    return [
      Wrap(
        spacing: 10,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          Text(
            total == null ? '—' : number.format(total),
            style: AppStepsStyle.hero,
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.stepsUnit, style: AppStepsStyle.unit),
                if (percent != null)
                  Text(
                    (reached ? l.stepsOnGoal : l.homeGoalPercent(percent))
                        .toUpperCase(),
                    style: AppStepsStyle.status.copyWith(
                      color: reached
                          ? AppHealthStyle.positive
                          : AppStepsStyle.targetPending,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      AnimatedSize(
        duration: AppMotion.enabled(context) ? AppMotion.page : Duration.zero,
        alignment: Alignment.topLeft,
        child: Text(
          summary,
          maxLines: _expanded ? null : 3,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: AppHealthStyle.body,
        ),
      ),
      if (_expanded && average != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            l.stepsDailyAverage(
              number.format(average),
              data.dailyTotals.length,
            ),
            style: AppHealthStyle.body,
          ),
        ),
      if (total != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _expanded = !_expanded),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              padding: EdgeInsets.zero,
            ),
            iconAlignment: IconAlignment.end,
            icon: Icon(
              _expanded ? Icons.expand_less : Icons.expand_more,
              size: 16,
            ),
            label: Text(_expanded ? l.homeShowLess : l.homeShowMore),
          ),
        ),
      const SizedBox(height: 12),
      if (points.isNotEmpty) ...[
        StepsIntradayChart(
          key: ValueKey((_loadedDate, _result)),
          points: points,
        ),
        if (total == null || points.values.last != total)
          Text(l.stepsPartialChart, style: AppHealthStyle.small),
      ] else
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 46),
          child: Text(
            l.stepsNoIntervals,
            textAlign: TextAlign.center,
            style: AppHealthStyle.small,
          ),
        ),
    ];
  }
}
