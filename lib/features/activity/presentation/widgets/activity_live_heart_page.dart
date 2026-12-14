part of 'activity_live_dashboard.dart';

class _HeartPage extends StatelessWidget {
  const _HeartPage({
    required this.time,
    required this.recordRoute,
    required this.location,
    required this.samples,
  });
  final String time;
  final bool recordRoute;
  final ActivityLocationController location;
  final List<ActivityWorkoutHeartRateSample> samples;
  @override
  Widget build(BuildContext context) {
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
            560 * MediaQuery.textScalerOf(context).scale(1),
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
                    child: ActivityHeartRateChart(
                      samples: points,
                      now: now,
                      maxGap: const Duration(minutes: 6),
                    ),
                  ),
                ],
                const Spacer(flex: 2),
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    6,
                    (i) => Expanded(
                      child: Column(
                        children: [
                          Text(
                            '$i',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 18,
                            height: 3,
                            color: const [
                              Color(0xffa3a8b0),
                              Color(0xff8fc4f0),
                              Color(0xff8fd6ab),
                              Color(0xfff1d98c),
                              Color(0xfff3b98b),
                              Color(0xffef9a98),
                            ][i],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '—',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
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
