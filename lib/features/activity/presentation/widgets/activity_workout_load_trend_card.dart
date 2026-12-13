import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../data/activity_workout_history_service.dart';

/// 服务端要求基线期至少有这么多个"可用日"才给个人区间。
///
/// 与后端 `logic.workoutLoadMinimumValidBaselineDays` 是同一个数：改了一边
/// 必须改另一边，否则这里会把"天数还不够"误报成"缺评分"（两句提示让用户
/// 做的事完全不同）。后端另有 `workoutLoadMinimumScoredBaselineDays = 7`，
/// 对应下面"请给训练打分"那句，前端不需要它——过了 14 天还没区间就一定是
/// 评分天数不够。
const _minimumValidBaselineDays = 14;

class ActivityWorkoutLoadTrendCard extends StatelessWidget {
  const ActivityWorkoutLoadTrendCard({
    required this.trend,
    required this.loading,
    required this.unavailable,
    required this.onRetry,
    super.key,
  });

  final ActivityWorkoutLoadTrend? trend;
  final bool loading;
  final bool unavailable;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final data = trend;
    final hasNormalRange = data?.normalLow != null && data?.normalHigh != null;
    final formatter = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final maximum = math.max(
      1,
      [
        ...?data?.items.map((item) => item.load),
        ?data?.normalHigh,
      ].fold<int>(0, math.max),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0x121f2a2a),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.workoutLoadTrendTitle,
                      style: AppTypography.section,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.workoutLoadTrendMethod,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (data?.normalLow != null && data?.normalHigh != null)
                Text(
                  '${formatter.format(data!.normalLow!)}–${formatter.format(data.normalHigh!)}',
                  style: AppTypography.label.copyWith(color: AppColors.sage),
                ),
            ],
          ),
          if (hasNormalRange) ...[
            const SizedBox(height: 3),
            Text(
              strings.workoutLoadTrendNormal,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 18),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if (unavailable)
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.workoutLoadTrendUnavailable,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onRetry,
                  child: Text(strings.workoutHistoryRetry),
                ),
              ],
            )
          else if (data == null || data.items.isEmpty)
            Text(
              strings.workoutLoadTrendBaselineBuilding,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            )
          else ...[
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in data.items)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              formatter.format(item.load),
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: AppTypography.caption.copyWith(
                                fontSize: 9,
                                color: item.unscoredSessions > 0
                                    ? AppColors.textMuted
                                    : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final chartHeight = constraints.maxHeight;
                                  final low = data.normalLow ?? 0;
                                  final high = data.normalHigh ?? 0;
                                  final bandBottom =
                                      chartHeight * low / maximum;
                                  final bandHeight = math.max(
                                    2.0,
                                    chartHeight * (high - low) / maximum,
                                  );
                                  final barHeight = item.load == 0
                                      ? 0.0
                                      : math.max(
                                          2.0,
                                          chartHeight * item.load / maximum,
                                        );
                                  return Stack(
                                    alignment: Alignment.bottomCenter,
                                    children: [
                                      if (hasNormalRange)
                                        Positioned(
                                          left: 1,
                                          right: 1,
                                          bottom: bandBottom,
                                          height: bandHeight,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: AppColors.sage.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                            ),
                                          ),
                                        ),
                                      if (barHeight > 0)
                                        Container(
                                          width: 12,
                                          height: barHeight,
                                          decoration: BoxDecoration(
                                            color: item.unscoredSessions > 0
                                                ? AppColors.sage.withValues(
                                                    alpha: 0.38,
                                                  )
                                                : AppColors.sage,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                                  top: Radius.circular(5),
                                                ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              item.date.length >= 10
                                  ? item.date.substring(5)
                                  : item.date,
                              maxLines: 1,
                              style: AppTypography.caption.copyWith(
                                fontSize: 9,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (!hasNormalRange) ...[
              const SizedBox(height: 12),
              Text(
                data.baselineValidDays < _minimumValidBaselineDays
                    ? '${strings.workoutLoadTrendBaselineBuilding} (${data.baselineValidDays}/${data.baselineDays})'
                    : strings.workoutLoadTrendMoreRatedDays,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
            if (data.items.any((item) => item.unscoredSessions > 0)) ...[
              const SizedBox(height: 8),
              Text(
                strings.workoutLoadTrendUnscored,
                style: AppTypography.caption.copyWith(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
