part of 'activity_live_dashboard.dart';

/// 地图、导航和底栏共享同一会话；底栏高度变化后再调整内容避让。
/// 保持地图实例，滑动切页不重置相机或重新连接定位流。
class _RunningMapPage extends StatefulWidget {
  const _RunningMapPage({
    required this.location,
    required this.time,
    required this.footerHeight,
  });
  final ActivityLocationController location;
  final String time;
  final double footerHeight;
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
        Positioned.fill(child: ActivityRouteMap(location: widget.location)),
        Positioned(
          left: 0,
          right: 0,
          bottom: widget.footerHeight + 16,
          child: IgnorePointer(
            child: Text(
              widget.time,
              textAlign: TextAlign.center,
              style: AppTypography.signalValue.copyWith(
                fontSize: 44,
                fontWeight: FontWeight.w300,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 心率、热量未接入会话数据源时保持空态，距离与配速使用现有定位数据。
class _RunningSummary extends StatelessWidget {
  const _RunningSummary({required this.location, required this.elapsed});
  final ActivityLocationController location;
  final Duration elapsed;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.textMuted,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xff252a30),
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
                    Text('— bpm', style: AppTypography.body),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.liveNoSensor,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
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
                        margin: EdgeInsets.only(right: index == 4 ? 0 : 4),
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.liveNoSensor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${s.liveAverage} — · ${s.liveMaximum} —',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: location,
                  builder: (context, _) {
                    final km = location.distanceMeters / 1000;
                    final seconds = km > .05 ? elapsed.inSeconds / km : 0.0;
                    final pace = seconds > 0
                        ? '${seconds ~/ 60}:${(seconds.toInt() % 60).toString().padLeft(2, '0')} /km'
                        : '—';
                    return _Metrics(
                      items: [
                        (
                          s.activityDistance,
                          _formatActivityDistance(
                            context,
                            location.distanceMeters,
                          ),
                        ),
                        (s.livePace, pace),
                        (s.liveCalories, '—'),
                      ],
                    );
                  },
                ),
                ListenableBuilder(
                  listenable: location,
                  builder: (context, _) =>
                      location.status == ActivityGpsStatus.ready ||
                          location.status == ActivityGpsStatus.locating
                      ? const SizedBox.shrink()
                      : TextButton(
                          onPressed: location.enable,
                          child: Text(activityGpsLabel(s, location.status)),
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}
