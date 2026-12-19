part of 'activity_live_dashboard.dart';

// Fallback for a maximum without resolved account settings.
const _bands = [0, .50, .60, .70, .80, .90];
final _bandColors = [
  AppColors.textSecondary,
  ActivityEffortScale.colors[0],
  ActivityEffortScale.colors[2],
  AppColors.signalAttention,
  ActivityEffortScale.colors[6],
  AppColors.menuExit,
];

class _LivePulse {
  _LivePulse(
    List<ActivityWorkoutHeartRateSample> samples,
    this.limit,
    this.minimums,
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
    if (bpm == null) stats.latest = null;
    final start = now.subtract(ActivityHeartRateChart.window);
    var period = 0;
    var covered = 0;
    var weighted = 0;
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

      var end = i + 1 < samples.length ? samples[i + 1].measuredAt : now;
      if (end.isAfter(now)) end = now;
      if (period < ends.length && end.isAfter(ends[period])) end = ends[period];
      final span = end.difference(t).inMilliseconds.clamp(0, 30000);
      covered += span;
      weighted += sample.bpm * span;
      if (limit == null) continue;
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
    if (covered > 0) stats.average = (weighted / covered).round();
    if (limit != null && bpm != null) zone = zoneFor(bpm!);
  }
  final SessionPulse stats;
  final int? limit;
  DateTime now;
  final trace = <ActivityHeartRateSample>[];
  int? bpm, zone, lastZone;
  int streak = 0;
  final List<int>? minimums;
  int get count => minimums?.length ?? _bands.length;
  late final durations = List<int>.filled(count, 0);
  int label(int index) => minimums == null ? index : index + 1;
  int scale(int index) => (index * 5 / (count - 1)).round();
  int minimum(int index) =>
      minimums?[index] ?? (_bands[index] * limit!).round();
  int zoneFor(int value) {
    for (var i = count - 1; i > 0; i--) {
      if (value >= minimum(i)) return i;
    }
    return 0;
  }

  Color get color =>
      zone == null ? AppColors.textMuted : _bandColors[scale(zone!)];
  int? get load {
    if (!durations.any((v) => v > 0)) return null;
    const weights = [.3, 1, 2, 3, 4.2, 5.5];
    double accumulated = 0;
    for (var i = 0; i < count; i++) {
      accumulated += weights[scale(i)] * durations[i] / 60000;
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
    ][scale(zone!)];
  }

  String range(BuildContext context) {
    final z = zone!;
    final low = minimum(z);
    final high = z == count - 1 ? null : minimum(z + 1) - 1;
    final value = high == null
        ? '$low+'
        : z == 0
        ? '≤ $high'
        : '$low–$high';
    return '${name(context)} · $value bpm';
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
