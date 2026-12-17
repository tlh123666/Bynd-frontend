part of 'activity_live_dashboard.dart';

class _HeartPage extends StatelessWidget {
  final ActivityType? activity;
  final Duration elapsed;
  const _HeartPage({
    required this.activity,
    required this.elapsed,
    required this.time,
    required this.recordRoute,
    required this.location,
    required this.samples,
    this.gps,
  });
  final _GpsPulse? gps;
  final String time;
  final bool recordRoute;
  final ActivityLocationController location;
  final List<ActivityWorkoutHeartRateSample> samples;
  @override
  Widget build(BuildContext context) {
    if (gps != null) {
      return _GpsHeartPage(
        pulse: gps!,
        location: location,
        activity: activity,
        elapsed: elapsed,
      );
    }
    final s = context.l10n;
    final now = DateTime.now();
    final start = now.subtract(ActivityHeartRateChart.window);
    ActivityWorkoutHeartRateSample? latest;
    int total = 0;
    int? maximum;
    final points = <ActivityHeartRateSample>[];
    for (final sample in samples) {
      if (latest == null || sample.measuredAt.isAfter(latest.measuredAt)) {
        latest = sample;
      }
      total += sample.bpm;
      maximum = math.max(maximum ?? 0, sample.bpm);
      if (!sample.measuredAt.isBefore(start)) {
        points.add(
          ActivityHeartRateSample(sample.measuredAt, sample.bpm.toDouble()),
        );
      }
    }
    final average = samples.isEmpty ? null : (total / samples.length).round();
    final current = latest;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: SizedBox(
          height: math.max(
            constraints.maxHeight,
            480 * MediaQuery.textScalerOf(context).scale(1),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CaptionValue(
                      s.liveAverage,
                      average == null ? '—' : '$average bpm',
                    ),
                    _CaptionValue(
                      s.liveMaximum,
                      maximum == null ? '—' : '$maximum bpm',
                      align: CrossAxisAlignment.end,
                    ),
                  ],
                ),
                const Spacer(flex: 2),
                if (current == null)
                  SizedBox(
                    height: math.min(320, constraints.maxWidth * .86),
                    child: const ActivityPreparationHeartRate(
                      compactUnavailable: true,
                    ),
                  )
                else ...[
                  Text(
                    '${current.bpm} bpm',
                    style: AppTypography.page.copyWith(fontSize: 42),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: math.min(260, constraints.maxWidth * .7),
                    child: ActivityHeartRateChart(samples: points, now: now),
                  ),
                ],
                const Spacer(flex: 2),
                ListenableBuilder(
                  listenable: location,
                  builder: (context, _) => _Metrics(
                    items: [
                      if (recordRoute)
                        (
                          s.activityDistance,
                          _formatActivityDistance(
                            context,
                            location.distanceMeters,
                          ),
                        )
                      else
                        (s.liveLoadShort, '—'),
                      if (recordRoute)
                        routeRate(
                          context,
                          activity?.id,
                          elapsed,
                          location.distanceMeters,
                          speedDisplay: activity?.speedDisplay,
                        )
                      else
                        (s.liveTime, time),
                      (s.liveCalories, '—'),
                    ],
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
