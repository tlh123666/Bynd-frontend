import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_location_controller.dart';
import '../../domain/models/activity_type.dart';
import '../localization/activity_gps_localizations.dart';
import 'activity_preparation_heart_rate.dart';
import 'activity_route_map.dart';

part 'activity_live_heart_page.dart';
part 'activity_live_load_page.dart';
part 'activity_live_third_page.dart';

/// 活动时长统一显示：一小时内为分秒，超过一小时保留小时。
String _formatActivityTime(Duration value) {
  final total = value.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total ~/ 60 % 60).toString().padLeft(2, '0');
  final seconds = (total % 60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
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
    required this.location,
    required this.recordRoute,
    required this.elapsed,
    required this.running,
    required this.pausedInBackground,
    required this.onFinish,
    required this.onPause,
    super.key,
  });
  final String activityName;
  final ActivityType? activity;
  final ActivityLocationController location;
  final bool recordRoute;
  final Duration elapsed;
  final bool running;
  final bool pausedInBackground;
  final VoidCallback onFinish;
  final VoidCallback onPause;

  @override
  State<ActivityLiveDashboard> createState() => _ActivityLiveDashboardState();
}

class _ActivityLiveDashboardState extends State<ActivityLiveDashboard> {
  final PageController _pages = PageController();
  int _page = 0;
  static const _roundActivities = {
    'muay-thai',
    'mma',
    'karate',
    'taekwondo',
    'judo',
    'boxe',
    'kickboxing',
    'jiu-jitsu',
    'luta-olimpica',
    'artes-marciais',
    'box-fitness',
  };
  bool get _map =>
      widget.activity?.resolveLivePageFamily(
            routeRecordingEnabled: widget.recordRoute,
          ) ==
          ActivityLivePageFamily.map &&
      widget.recordRoute;
  bool get _rounds => _roundActivities.contains(widget.activity?.id);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final time = _formatActivityTime(widget.elapsed);
    final titles = [
      s.liveHeart,
      s.liveLoad,
      _map
          ? s.liveMap
          : _rounds
          ? s.liveRounds
          : s.liveOverview,
    ];
    return Scaffold(
      backgroundColor: const Color(0xff10181d),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff22313b), Color(0xff10171b)],
            stops: [0, .55],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 58,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 100),
                      child: Text(
                        widget.activityName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(fontSize: 17),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      child: IconButton(
                        tooltip: s.preparationClose,
                        onPressed: widget.onFinish,
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.running
                                  ? const Color(0xffed8881)
                                  : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.running ? s.liveNow : s.livePaused,
                            style: AppTypography.kicker.copyWith(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                    ),
                    _LoadPage(time: time),
                    _ThirdPage(
                      activity: widget.activity,
                      name: widget.activityName,
                      rounds: _rounds,
                      showMap: _map,
                      time: time,
                      elapsed: widget.elapsed,
                      location: widget.location,
                    ),
                  ],
                ),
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
                                : AppColors.textMuted.withValues(alpha: .45),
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
    );
  }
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
      Text(value, style: AppTypography.page.copyWith(fontSize: 24)),
    ],
  );
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.items});
  final List<(String, String)> items;
  @override
  Widget build(BuildContext context) => Row(
    children: items
        .map(
          (item) => Expanded(
            child: Column(
              children: [
                Text(
                  item.$1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.$2,
                    style: AppTypography.page.copyWith(fontSize: 20),
                  ),
                ),
              ],
            ),
          ),
        )
        .toList(),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Colors.white12)),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppTypography.body)),
        Text(value, style: AppTypography.body),
      ],
    ),
  );
}
