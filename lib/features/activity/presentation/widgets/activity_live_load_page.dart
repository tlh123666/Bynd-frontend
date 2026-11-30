part of 'activity_live_dashboard.dart';

class _LoadPage extends StatelessWidget {
  const _LoadPage({required this.time});
  final String time;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.liveLoad.toUpperCase(),
                    style: AppTypography.kicker.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('—', style: AppTypography.page.copyWith(fontSize: 48)),
                  Text(
                    s.liveNoLoad,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '0',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '—',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '100',
                          textAlign: TextAlign.right,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // 实时采样尚未接入；空列表只绘制网格与缺失提示。
                  ActivityHeartRateChart(
                    samples: const [],
                    now: DateTime.now(),
                  ),
                  const Spacer(),
                  _ActivityMetricRow(
                    label: s.liveDayLoad,
                    subtitle: s.liveWithWorkout,
                    value: '—',
                  ),
                  _ActivityMetricRow(
                    label: s.liveDayTarget,
                    subtitle: s.liveTargetUnavailable,
                    value: '—',
                  ),
                  _ActivityMetricRow(
                    label: s.liveTime,
                    subtitle: s.liveWorkoutDuration,
                    value: time,
                    showDivider: false,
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

/// 统计行的副标题和缺失值与页面所需的业务数据保持独立。
class _ActivityMetricRow extends StatelessWidget {
  const _ActivityMetricRow({
    required this.label,
    required this.subtitle,
    required this.value,
    this.showDivider = true,
  });
  final String label, subtitle, value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 70),
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: showDivider
          ? const Border(bottom: BorderSide(color: Colors.white12))
          : null,
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: AppTypography.body.copyWith(fontSize: 15)),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: AppTypography.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: AppTypography.page.copyWith(
            fontSize: 18,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}
