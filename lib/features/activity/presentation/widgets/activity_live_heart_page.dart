part of 'activity_live_dashboard.dart';

class _HeartPage extends StatelessWidget {
  const _HeartPage({
    required this.pulse,
    required this.recordRoute,
    required this.location,
    required this.elapsed,
    required this.activity,
  });
  final bool recordRoute;
  final _LivePulse pulse;
  final ActivityLocationController location;
  final Duration elapsed;
  final ActivityType? activity;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final z = pulse.zone;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final total = pulse.durations.reduce((a, b) => a + b);
    return LayoutBuilder(
      builder: (context, c) {
        final width = math.min(320.0, c.maxWidth - 40);
        final ring = math.min(
          width,
          math.max(218.0, (c.maxHeight - 232 * scale) * 320 / 300),
        );
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CaptionValue(
                      s.liveAverage,
                      pulse.stats.average?.toString() ?? '—',
                    ),
                    _CaptionValue(
                      s.liveMaximum,
                      pulse.stats.maximum?.toString() ?? '—',
                      align: CrossAxisAlignment.end,
                    ),
                  ],
                ),
                SizedBox(
                  width: ring,
                  height: ring * 300 / 320,
                  child: FittedBox(
                    child: CustomPaint(
                      key: const ValueKey('live-heart-dial'),
                      painter: HeartRateRingPainter(
                        progress: z == null
                            ? null
                            : (pulse.bpm! - 50) / (pulse.limit! - 50),
                        marker: pulse.color,
                      ),
                      child: SizedBox(
                        width: 320,
                        height: 300,
                        child: Center(
                          child: SizedBox(
                            width: 230,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.favorite_border,
                                        size: 13,
                                        color: pulse.color,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        z == null
                                            ? s.liveHeart.toUpperCase()
                                            : '${s.liveZone} ${pulse.label(z)}',
                                        style: AppTypography.kicker.copyWith(
                                          color: pulse.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    pulse.bpm?.toString() ?? '—',
                                    style: AppTypography.signalValue.copyWith(
                                      fontFamily: AppFontFamilies.urbanist,
                                      fontSize: 100,
                                      height: 1.06,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    z != null
                                        ? pulse.range(context)
                                        : pulse.bpm == null
                                        ? s.liveNoSensor
                                        : 'bpm',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: SizedBox(
                    width: double.infinity,
                    height: 8,
                    child: total == 0
                        ? const ColoredBox(color: AppColors.glassBorderStrong)
                        : Row(
                            children: [
                              for (var i = 0; i < pulse.count; i++)
                                if (pulse.durations[i] > 0)
                                  Expanded(
                                    flex: pulse.durations[i],
                                    child: ColoredBox(
                                      color: _bandColors[pulse.scale(i)],
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 0; i < pulse.count; i++)
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            children: [
                              Text(
                                '${pulse.label(i)}',
                                style: AppTypography.body.copyWith(
                                  color: z == i
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                width: 18,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: _bandColors[pulse.scale(i)],
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                total == 0
                                    ? '—'
                                    : '${pulse.durations[i] ~/ 60000}:${(pulse.durations[i] ~/ 1000 % 60).toString().padLeft(2, '0')}',
                                style: AppTypography.caption.copyWith(
                                  color: z == i
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: c.maxHeight > 520 ? 34 : 16),
                if (recordRoute)
                  _GpsMetrics(
                    location: location,
                    activity: activity,
                    elapsed: elapsed,
                  )
                else
                  _Metrics(
                    items: [
                      (s.liveLoadShort, pulse.load?.toString() ?? '—'),
                      (s.liveTime, _formatActivityTime(elapsed)),
                      (s.liveCalories, '—'),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
