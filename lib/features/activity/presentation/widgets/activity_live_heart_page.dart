part of 'activity_live_dashboard.dart';

class _HeartPage extends StatelessWidget {
  const _HeartPage({
    required this.time,
    required this.recordRoute,
    required this.location,
  });
  final String time;
  final bool recordRoute;
  final ActivityLocationController location;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CaptionValue(s.liveAverage, '—'),
                    _CaptionValue(
                      s.liveMaximum,
                      '—',
                      align: CrossAxisAlignment.end,
                    ),
                  ],
                ),
                SizedBox(
                  height: math.min(260, constraints.maxHeight * .52),
                  child: const ActivityPreparationHeartRate(),
                ),
                Container(
                  height: 5,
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
                    (i) => Column(
                      children: [
                        Text('$i', style: AppTypography.caption),
                        const SizedBox(height: 4),
                        Container(
                          width: 15,
                          height: 2,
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
                        Text('—', style: AppTypography.caption),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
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
                        (s.liveLoad, '—'),
                      (s.liveTime, time),
                      (s.liveCalories, '—'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
