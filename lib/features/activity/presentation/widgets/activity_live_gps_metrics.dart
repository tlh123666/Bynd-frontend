part of 'activity_live_dashboard.dart';

// The prototype's six live bands use percentages of the individual's maximum.
// These are display estimates only. Saved workout zones remain server-owned.
const _bands = [0, .50, .60, .70, .80, .90];
final _bandColors = [
  AppColors.textSecondary,
  ActivityEffortScale.colors[0],
  ActivityEffortScale.colors[2],
  AppColors.signalAttention,
  ActivityEffortScale.colors[6],
  AppColors.menuExit,
];

class _GpsPulse {
  _GpsPulse(
    List<ActivityWorkoutHeartRateSample> samples,
    this.limit,
    List<DateTime> ends,
    bool running,
    this.now,
  ) : stats = SessionPulse(samples) {
    final latest = stats.latest;
    if (latest == null) return;
    if (!running && ends.isNotEmpty) now = ends.last;
    final age = now.difference(latest.measuredAt);
    if (!age.isNegative &&
        age <= const Duration(seconds: 10) &&
        (!running || ends.isEmpty || !latest.measuredAt.isBefore(ends.last))) {
      bpm = latest.bpm;
    }
    final start = now.subtract(ActivityHeartRateChart.window);
    var period = 0;
    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final t = sample.measuredAt;
      if (t.isAfter(now)) break;
      final previousPeriod = period;
      while (period < ends.length && !t.isBefore(ends[period])) {
        period++;
      }
      if (!t.isBefore(start)) {
        trace.add(ActivityHeartRateSample(t, sample.bpm.toDouble()));
      }
      if (limit == null) continue;
      var end = i + 1 < samples.length ? samples[i + 1].measuredAt : now;
      if (end.isAfter(now)) end = now;
      if (period < ends.length && end.isAfter(ends[period])) end = ends[period];
      final span = end.difference(t).inMilliseconds.clamp(0, 10000);
      final index = zoneFor(sample.bpm);
      durations[index] += span;
      if (index != lastZone ||
          previousPeriod != period ||
          (i > 0 &&
              t.difference(samples[i - 1].measuredAt) >
                  const Duration(seconds: 10))) {
        streak = 0;
      }
      streak += span;
      lastZone = index;
    }
    if (limit != null && bpm != null) zone = zoneFor(bpm!);
  }
  final SessionPulse stats;
  final int? limit;
  DateTime now;
  final trace = <ActivityHeartRateSample>[];
  int? bpm, zone, lastZone;
  int streak = 0;
  final durations = List<int>.filled(6, 0);
  int zoneFor(int value) =>
      _bands.lastIndexWhere((ratio) => value >= (ratio * limit!).round());
  Color get color => zone == null ? AppColors.textMuted : _bandColors[zone!];
  int? get load {
    if (!durations.any((v) => v > 0)) return null;
    const weights = [.3, 1, 2, 3, 4.2, 5.5];
    double accumulated = 0;
    for (var i = 0; i < 6; i++) {
      accumulated += weights[i] * durations[i] / 60000;
    }
    return (100 * (1 - math.exp(-accumulated / 114))).round();
  }

  String name(BuildContext context) {
    final s = context.l10n;
    return [
      s.activityDetailZoneRest,
      s.activityDetailZoneVeryLight,
      s.activityDetailZoneLight,
      s.activityDetailZoneModerate,
      s.activityDetailZoneHard,
      s.activityDetailZoneMaximum,
    ][zone!];
  }

  String range(BuildContext context) {
    final z = zone!;
    final low = (_bands[z] * limit!).round();
    final high = z == 5 ? null : (_bands[z + 1] * limit!).round() - 1;
    final value = z == 5
        ? '$low+'
        : z == 0
        ? '≤ $high'
        : '$low–$high';
    return '${name(context)} · $value bpm';
  }
}

class _GpsHeartPage extends StatelessWidget {
  const _GpsHeartPage({
    required this.pulse,
    required this.location,
    required this.elapsed,
    required this.activity,
  });
  final _GpsPulse pulse;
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
                                            : '${s.liveZone} $z',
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
                                      fontFamily: 'Urbanist',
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
                    height: 8,
                    child: total == 0
                        ? const ColoredBox(color: AppColors.glassBorderStrong)
                        : Row(
                            children: [
                              for (var i = 0; i < 6; i++)
                                if (pulse.durations[i] > 0)
                                  Expanded(
                                    flex: pulse.durations[i],
                                    child: ColoredBox(
                                      color: _bandColors[i],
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
                    for (var i = 0; i < 6; i++)
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            children: [
                              Text(
                                '$i',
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
                                  color: _bandColors[i],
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
                _GpsMetrics(
                  location: location,
                  activity: activity,
                  elapsed: elapsed,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GpsMetrics extends StatelessWidget {
  const _GpsMetrics({
    required this.location,
    required this.activity,
    required this.elapsed,
  });
  final ActivityLocationController location;
  final ActivityType? activity;
  final Duration elapsed;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: location,
    builder: (context, _) => _Metrics(
      items: [
        (
          context.l10n.activityDistance,
          _formatActivityDistance(context, location.distanceMeters, digits: 1),
        ),
        routeRate(
          context,
          activity?.id,
          elapsed,
          location.distanceMeters,
          speedDisplay: activity?.speedDisplay,
        ),
        (context.l10n.liveCalories, '—'),
      ],
    ),
  );
}
