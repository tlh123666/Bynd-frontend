import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../format_activity_time.dart';
import '../../domain/models/activity_workout_heart_rate_sample.dart';
import 'activity_effort_scale.dart';
import 'activity_frosted_sheet_header.dart';

/// Lets the user save or discard a finished activity.
class ActivityEndSessionSheet extends StatefulWidget {
  const ActivityEndSessionSheet({
    required this.onSave,
    this.isTraining = true,
    this.elapsed = Duration.zero,
    this.distanceMeters,
    this.heartRateSamples = const [],
    super.key,
  });
  final Future<void> Function(int?) onSave;
  final bool isTraining;
  final Duration elapsed;
  final double? distanceMeters;
  final List<ActivityWorkoutHeartRateSample> heartRateSamples;

  static Future<bool?> show(
    BuildContext context, {
    required Future<void> Function(int?) onSave,
    required bool isTraining,
    required Duration elapsed,
    double? distanceMeters,
    List<ActivityWorkoutHeartRateSample> heartRateSamples = const [],
  }) => AppFrostedModalSheet.show<bool>(
    context,
    showHandle: false,
    enableDrag: false,
    barrierDismissible: false,
    waitForExit: true,
    builder: (_) => ActivityEndSessionSheet(
      onSave: onSave,
      isTraining: isTraining,
      elapsed: elapsed,
      distanceMeters: distanceMeters,
      heartRateSamples: heartRateSamples,
    ),
  );

  @override
  State<ActivityEndSessionSheet> createState() =>
      _ActivityEndSessionSheetState();
}

class _ActivityEndSessionSheetState extends State<ActivityEndSessionSheet> {
  int _effort = 6;
  bool _saving = false;
  bool _failed = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave(widget.isTraining ? _effort : null);
      if (mounted) Navigator.pop(context, false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final level = _effort <= 3
        ? s.registrationLight
        : _effort <= 5
        ? s.registrationModerate
        : _effort <= 8
        ? s.registrationStrong
        : s.registrationMaximum;
    final color = ActivityEffortScale.colors[_effort - 1];
    return PopScope(
      canPop: !_saving,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AbsorbPointer(
              absorbing: _saving,
              child: ActivityFrostedSheetHeader(
                title: widget.isTraining
                    ? s.activityEndTitle
                    : s.activityDiscardTitle,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  if (widget.distanceMeters case final double distance
                      when widget.isTraining) ...[
                    Text(
                      '${s.activityDistance} · ${NumberFormat.decimalPattern(s.localeName).format(distance.round())} m',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (widget.isTraining) ...[
                    Text(
                      s.registrationEffort,
                      textAlign: TextAlign.center,
                      style: AppTypography.kicker.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_effort',
                      style: AppTypography.page.copyWith(fontSize: 24),
                    ),
                    Text(
                      level.toUpperCase(),
                      style: AppTypography.caption.copyWith(
                        color: color,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ActivityEffortScale(
                      value: _effort,
                      uniformColor: true,
                      onChanged: (value) => setState(() => _effort = value),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.registrationLight, style: AppTypography.caption),
                        Text(
                          s.registrationMaximum,
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ] else
                    _SessionEndSummary(
                      elapsed: widget.elapsed,
                      samples: widget.heartRateSamples,
                      distanceMeters: widget.distanceMeters,
                    ),
                  const SizedBox(height: 12),
                  if (_failed) ...[
                    Text(
                      s.activitySaveError,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: s.activityDiscardAction,
                          variant: AppButtonVariant.secondary,
                          onPressed: _saving
                              ? null
                              : () => Navigator.pop(context, true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          label: widget.isTraining
                              ? s.activitySaveWorkout
                              : s.registrationSave,
                          onPressed: _saving ? null : _save,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionEndSummary extends StatelessWidget {
  const _SessionEndSummary({
    required this.elapsed,
    required this.samples,
    required this.distanceMeters,
  });

  final Duration elapsed;
  final double? distanceMeters;
  final List<ActivityWorkoutHeartRateSample> samples;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final average = samples.isEmpty
        ? null
        : (samples.fold<int>(0, (sum, sample) => sum + sample.bpm) /
                  samples.length)
              .round();
    final maximum = samples.isEmpty
        ? null
        : samples.fold<int>(
            0,
            (value, sample) => value > sample.bpm ? value : sample.bpm,
          );
    final locale = Localizations.localeOf(context).languageCode;
    final heartSummary = average == null || maximum == null
        ? s.activityEndHeartRateUnavailable
        : locale == 'en'
        ? 'avg $average · max $maximum bpm'
        : 'média $average · máx $maximum bpm';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: const Color(0xff252b31),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _SessionEndMetric(
                  label: s.activityEndMetricTime,
                  value: formatActivityTime(elapsed),
                ),
              ),
              _divider(),
              Expanded(
                child: _SessionEndMetric(
                  label: distanceMeters == null
                      ? s.activityEndMetricLoad
                      : s.activityDistance,
                  value: distanceMeters == null
                      ? '—'
                      : NumberFormat.decimalPatternDigits(
                          locale: s.localeName,
                          decimalDigits: 2,
                        ).format(distanceMeters! / 1000),
                  suffix: distanceMeters == null ? null : 'km',
                ),
              ),
              _divider(),
              Expanded(
                child: _SessionEndMetric(
                  label: s.activityDetailCalories,
                  value: '—',
                  suffix: 'kcal',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  heartSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  s.activityEndZoneUnavailable,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    height: 48,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    color: Colors.white.withValues(alpha: .1),
  );
}

class _SessionEndMetric extends StatelessWidget {
  const _SessionEndMetric({
    required this.label,
    required this.value,
    this.suffix,
  });

  final String label;
  final String value;
  final String? suffix;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      ),
      const SizedBox(height: 4),
      Text.rich(
        TextSpan(
          text: value,
          style: AppTypography.page.copyWith(fontSize: 23),
          children: [
            if (suffix != null)
              TextSpan(
                text: ' $suffix',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    ],
  );
}
