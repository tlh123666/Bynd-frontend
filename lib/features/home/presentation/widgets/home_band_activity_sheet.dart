import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../activity/data/activity_type_directory_service.dart';
import '../../../activity/domain/models/activity_type.dart';
import '../../../activity/presentation/localization/activity_type_localizations.dart';
import '../../data/home_band_activity.dart';

typedef HomeBandActivityReview =
    Future<void> Function(
      HomeBandActivity activity, {
      required String activityId,
      int? effort,
      String? rejection,
    });

String homeBandActivityName(BuildContext context, String id) =>
    activityTypeLocalizedName(
      resolveActivityType(id) ?? resolveActivityType('outro')!,
      context.l10n,
    );

class HomeBandActivitySheet extends StatefulWidget {
  const HomeBandActivitySheet({
    required this.activity,
    required this.onReview,
    super.key,
  });

  final HomeBandActivity activity;
  final HomeBandActivityReview onReview;

  @override
  State<HomeBandActivitySheet> createState() => _HomeBandActivitySheetState();
}

class _HomeBandActivitySheetState extends State<HomeBandActivitySheet> {
  late String _activityId = widget.activity.activityId;
  int? _effort;
  String? _reason;
  bool _rejecting = false;
  bool _busy = false;

  /// Directory options plus the current value, which the server may have
  /// stopped returning after it was disabled.
  List<ActivityType> _selectableTypes() {
    final types = selectableActivityTypes();
    if (types.any((type) => type.id == _activityId)) return types;
    final current = resolveActivityType(_activityId);
    if (current == null) return types;
    return [...types, current];
  }

  Future<void> _submit() async {
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      await widget.onReview(
        widget.activity,
        activityId: _activityId,
        effort: _effort,
        rejection: _rejecting ? _reason : null,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) AppNotice.error(context, l.homeUnavailable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final activity = widget.activity;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(activity.started),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final reasons = {
      'other_movement': l.homeActivityOtherMovement,
      'not_wearing': l.homeActivityNotWearing,
      'other': l.homeActivityOtherReason,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
      children: [
        AppDetailHeader(
          title: l.homeDetectedActivity,
          onClose: () => Navigator.pop(context),
        ),
        const SizedBox(height: 14),
        Text(
          [
            time,
            activity.seconds < 60
                ? '${activity.seconds} s'
                : '${activity.seconds ~/ 60} min',
            if (activity.bpm != null) '${activity.bpm} bpm',
          ].join(' · '),
          style: AppHomeStyle.section,
        ),
        const SizedBox(height: 16),
        if (_rejecting)
          DropdownButtonFormField<String>(
            initialValue: _reason,
            decoration: InputDecoration(labelText: l.homeActivityWhatHappened),
            isExpanded: true,
            items: [
              for (final entry in reasons.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: _busy
                ? null
                : (reason) => setState(() => _reason = reason),
          )
        else ...[
          DropdownButtonFormField<String>(
            initialValue: _activityId,
            decoration: InputDecoration(labelText: l.homeActivityType),
            isExpanded: true,
            items: [
              // The server directory drives the options; an id the server no
              // longer returns (disabled after the band recorded it) is kept so
              // the dropdown still shows the current value.
              for (final type in _selectableTypes())
                DropdownMenuItem(
                  value: type.id,
                  child: Text(homeBandActivityName(context, type.id)),
                ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _activityId = value!),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _effort,
            decoration: InputDecoration(labelText: l.homeActivityEffort),
            items: [
              DropdownMenuItem(child: Text(l.homeActivityUnrated)),
              for (var value = 1; value <= 10; value++)
                DropdownMenuItem(value: value, child: Text('$value / 10')),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _effort = value),
          ),
        ],
        const SizedBox(height: 20),
        AppButton(
          label: _rejecting ? l.homeActivityDismiss : l.homeSave,
          loading: _busy,
          onPressed: _busy || (_rejecting && _reason == null) ? null : _submit,
        ),
        const SizedBox(height: 8),
        AppButton(
          label: _rejecting ? l.homeActivityBack : l.homeActivityDidNotExercise,
          variant: AppButtonVariant.secondary,
          onPressed: _busy
              ? null
              : () => setState(() => _rejecting = !_rejecting),
        ),
      ],
    );
  }
}
