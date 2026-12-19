part of 'activity_live_dashboard.dart';

/// 地图、导航和底栏共享同一会话；底栏高度变化后再调整内容避让。
/// 保持地图实例，滑动切页不重置相机或重新连接定位流。
class _RunningMapPage extends StatefulWidget {
  const _RunningMapPage({
    required this.location,
    required this.time,
    required this.controlsTop,
    required this.footerHeight,
  });
  final ActivityLocationController location;
  final String time;
  final double footerHeight;
  final double controlsTop;
  @override
  State<_RunningMapPage> createState() => _RunningMapPageState();
}

class _RunningMapPageState extends State<_RunningMapPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Stack(
      children: [
        Positioned.fill(
          child: ActivityRouteMap(
            location: widget.location,
            footerHeight: widget.footerHeight,
            controlsTop: widget.controlsTop,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: widget.footerHeight + 22,
          height: 52,
          child: IgnorePointer(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.time,
                textAlign: TextAlign.center,
                style: AppTypography.signalValue.copyWith(
                  fontSize: 48,
                  fontWeight: FontWeight.w300,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RunningSummary extends StatelessWidget {
  final _LivePulse pulse;
  final ActivityType? activity;
  const _RunningSummary({
    required this.maxFooter,
    required this.pulse,
    required this.activity,
    required this.location,
    required this.elapsed,
  });
  final ActivityLocationController location;
  final Duration elapsed;
  final double maxFooter;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return _LivePanel(
      label: s.liveOverview,
      handleKey: const ValueKey('map-panel-handle'),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: math.max(
            0,
            maxFooter - MediaQuery.paddingOf(context).bottom - 146,
          ),
        ),
        child: SingleChildScrollView(
          primary: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.glass,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite_border,
                        color: Color(0xffdb8f82),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${pulse.bpm ?? '—'}',
                        style: AppTypography.signalValue.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'bpm',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          pulse.zone == null
                              ? (pulse.bpm == null
                                    ? s.liveNoSensor
                                    : s.activityEndZoneUnavailable)
                              : '${s.activityDetailZone} ${pulse.label(pulse.zone!)} · ${pulse.name(context)}',
                          textAlign: TextAlign.end,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: pulse.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      for (
                        var i = pulse.minimums == null ? 1 : 0;
                        i < pulse.count;
                        i++
                      ) ...[
                        if (i > (pulse.minimums == null ? 1 : 0))
                          const SizedBox(width: 4),
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: (pulse.zone ?? -1) >= i
                                  ? _bandColors[pulse.scale(i)]
                                  : AppColors.glassBorderStrong,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      if (pulse.zone != null)
                        Expanded(
                          child: FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Text(
                              s.liveZoneDuration(
                                pulse.streak ~/ 1000,
                                pulse.label(pulse.zone!),
                              ),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerRight,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            pulse.stats.stats(context).toLowerCase(),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _GpsMetrics(
                    location: location,
                    activity: activity,
                    elapsed: elapsed,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
