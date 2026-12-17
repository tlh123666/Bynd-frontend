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

class _LivePulse {
  _LivePulse(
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
