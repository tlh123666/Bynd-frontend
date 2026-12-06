import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/utils/local_timezone.dart';
import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../sleep/application/sleep_reminders.dart';
import '../../domain/home_feed.dart';

class HomeBedtimeSheet extends StatefulWidget {
  const HomeBedtimeSheet({
    required this.plan,
    required this.date,
    required this.canChange,
    required this.demo,
    super.key,
  });

  final HomeBedtimePlan plan;
  final DateTime date;
  final bool canChange;
  final bool demo;

  @override
  State<HomeBedtimeSheet> createState() => _HomeBedtimeSheetState();
}

class _HomeBedtimeSheetState extends State<HomeBedtimeSheet> {
  final _service = SleepReminders.instance;
  final _session = AuthSession.instance;
  late final String? _token;
  late final _when = SleepReminders.tonightSlot(
    widget.date,
    widget.plan.hour,
    widget.plan.minute,
  );
  bool _scheduled = false;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    // Capture the account before any asynchronous permission prompt.
    _token = _session.accessToken;
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final scheduled = !widget.demo && await _service.hasTonight(_when);
      if (mounted) setState(() => _scheduled = scheduled);
    } catch (_) {
      // A failed lookup can be retried by tapping the reminder.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle(bool portuguese) async {
    setState(() => _busy = true);
    try {
      await _service.setTonight(
        _when,
        timezone: localIanaTimezone(_when),
        portuguese: portuguese,
        enabled: !_scheduled,
        isCurrentAccount: () => _session.accessToken == _token,
      );
      if (mounted) setState(() => _scheduled = !_scheduled);
    } catch (_) {
      if (mounted) {
        AppNotice.error(context, context.l10n.homeTonightNoticeError);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formatTime(TimeOfDay time) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        time,
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    final plan = widget.plan;
    final target = plan.targetMinutes;
    final wake = plan.wakeMinute;
    final time = _formatTime(TimeOfDay.fromDateTime(_when));
    final expired = !_when.isAfter(DateTime.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
      children: [
        AppDetailHeader(
          title: l.homeTonight,
          onClose: () => Navigator.pop(context),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 22,
          runSpacing: 16,
          children: [
            _TonightValue(
              l.homePlannedBedtime,
              _formatTime(TimeOfDay(hour: plan.hour, minute: plan.minute)),
            ),
            if (target != null)
              _TonightValue(
                l.homeTonightSleepTarget,
                '${target ~/ 60} h ${target % 60} min',
              ),
            if (wake != null)
              _TonightValue(
                l.homeTonightWake,
                _formatTime(TimeOfDay(hour: wake ~/ 60, minute: wake % 60)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (!widget.demo && _service.supported)
          if (_scheduled || !expired)
            AppButton(
              label: _scheduled ? l.homeTonightRemove : l.homeTonightSet(time),
              onPressed: _busy ? null : () => _toggle(pt),
            )
          else
            Text(l.homeTonightPassed, style: AppHomeStyle.label),
        AppButton(
          label: l.homeTonightChange,
          variant: AppButtonVariant.secondary,
          onPressed: _busy || !widget.canChange
              ? null
              : () {
                  Navigator.pop(context, true);
                },
        ),
      ],
    );
  }
}

class _TonightValue extends StatelessWidget {
  const _TonightValue(this.label, this.value);

  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppHomeStyle.label),
      Text(value, style: AppHomeStyle.section),
    ],
  );
}
