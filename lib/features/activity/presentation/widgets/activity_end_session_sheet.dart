import 'package:flutter/material.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../format_activity_time.dart';
import 'activity_effort_scale.dart';
import 'activity_frosted_sheet_header.dart';

/// Lets the user save or discard a finished activity.
class ActivityEndSessionSheet extends StatefulWidget {
  const ActivityEndSessionSheet({
    required this.onSave,
    this.isTraining = true,
    this.elapsed = Duration.zero,
    super.key,
  });
  final Future<void> Function(int?) onSave;
  final bool isTraining;
  final Duration elapsed;

  static Future<bool?> show(
    BuildContext context, {
    required Future<void> Function(int?) onSave,
    required bool isTraining,
    required Duration elapsed,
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
                    AppHealthPanel(
                      child: AppHealthRow(
                        label: s.workoutHistoryActiveTime,
                        value: formatActivityTime(widget.elapsed),
                      ),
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
