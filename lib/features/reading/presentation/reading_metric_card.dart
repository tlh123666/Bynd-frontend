import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../domain/reading_article.dart';
import '../domain/reading_trend.dart';
import 'reading_style.dart';

typedef ReadingMetricLoader = Future<ReadingTrend?> Function(ReadingMetric);

class ReadingMetricCard extends StatefulWidget {
  const ReadingMetricCard({
    required this.metric,
    required this.load,
    super.key,
  });

  final ReadingMetric metric;
  final ReadingMetricLoader load;

  @override
  State<ReadingMetricCard> createState() => _ReadingMetricCardState();
}

class _ReadingMetricCardState extends State<ReadingMetricCard> {
  late final _result = widget.load(widget.metric);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (name, unit) = switch (widget.metric) {
      ReadingMetric.activeMinutes => (
        l.readingMetricActive,
        l.readingMinutesPerDay,
      ),
      ReadingMetric.recovery => (
        l.readingMetricRecovery,
        l.readingOutOfHundred,
      ),
      ReadingMetric.hrv => (l.readingMetricHrv, 'ms'),
      ReadingMetric.deepSleep => (l.readingMetricDeepSleep, l.readingPerNight),
      ReadingMetric.regularity => (
        l.readingMetricRegularity,
        l.readingOutOfHundred,
      ),
      ReadingMetric.restingHeartRate => (l.readingMetricRestingHr, 'bpm'),
      ReadingMetric.stress => (l.readingMetricStress, l.readingOutOfHundred),
      ReadingMetric.workouts => (
        l.readingMetricWorkouts,
        l.readingSavedOnDevice,
      ),
    };
    final format = NumberFormat.decimalPattern(l.localeName);
    String value(num number) {
      final rounded = number.round();
      return widget.metric == ReadingMetric.deepSleep
          ? '${rounded ~/ 60}h${(rounded % 60).toString().padLeft(2, '0')}'
          : format.format(rounded);
    }

    return AppFrostedSurface(
      fit: StackFit.loose,
      borderRadius: ReadingStyle.cardRadius,
      tintColor: AppColors.sheetGlassTint,
      blurSigma: 14,
      saturation: 1.5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: FutureBuilder<ReadingTrend?>(
          future: _result,
          builder: (context, snapshot) {
            final data = snapshot.data;
            final week = data?.week;
            final month = data?.month;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.readingLastSevenDays(name).toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.geist,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.54,
                    color: AppColors.textHalf,
                  ),
                ),
                const SizedBox(height: 8),
                if (week != null) ...[
                  Text.rich(
                    TextSpan(
                      text: value(week),
                      style: ReadingStyle.number,
                      children: [
                        TextSpan(
                          text: '  $unit',
                          style: ReadingStyle.small.copyWith(letterSpacing: 0),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _TrendBars(values: data!.bars),
                  const SizedBox(height: 12),
                  Text(
                    month != null && !data.total
                        ? l.readingThirtyDayAverage(value(month))
                        : data.total
                        ? l.readingSavedOnDevice
                        : l.readingMeasuredDays(data.measuredDays),
                    style: ReadingStyle.small,
                  ),
                ] else
                  Text(
                    snapshot.connectionState == ConnectionState.waiting
                        ? l.readingMetricLoading
                        : l.readingMetricUnavailable,
                    style: ReadingStyle.small,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TrendBars extends StatelessWidget {
  const _TrendBars({required this.values});
  final List<num?> values;

  @override
  Widget build(BuildContext context) {
    final max = values.whereType<num>().fold<num>(1, math.max);
    final latest = values.lastIndexWhere((value) => value != null);
    return ExcludeSemantics(
      child: SizedBox(
        height: 44,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (index, value) in values.indexed)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == values.length - 1 ? 0 : 5,
                  ),
                  child: value == null
                      ? const SizedBox.shrink()
                      : Container(
                          height: math.max(2.64, value / max * 44),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: index == latest
                                ? AppColors.textPrimary
                                : const Color(0x2EF4F5F7),
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
