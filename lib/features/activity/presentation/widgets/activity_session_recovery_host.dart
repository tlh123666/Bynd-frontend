import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../design_system/design_system.dart';
import '../../data/activity_type_directory_service.dart';
import '../format_activity_time.dart';
import 'activity_type_icon.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/activity_workout_upload_service.dart';
import 'activity_session_overlay.dart';

/// Offers a user-owned unfinished session after the authenticated tree is ready.
class ActivitySessionRecoveryHost extends StatefulWidget {
  const ActivitySessionRecoveryHost({required this.child, super.key});

  final Widget child;

  @override
  State<ActivitySessionRecoveryHost> createState() =>
      _ActivitySessionRecoveryHostState();
}

class _ActivitySessionRecoveryHostState
    extends State<ActivitySessionRecoveryHost>
    with WidgetsBindingObserver {
  String? _userId;
  bool _didStart = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // The session overlay is inserted into the root Overlay, so replacing the
    // authenticated tree on logout does not remove it automatically.
    ActivitySessionOverlay.dismiss();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncPending(_userId);
  }

  void _syncPending(String? userId) {
    if (userId == null) return;
    unawaited(
      ActivityWorkoutUploadService().syncPending(userId).catchError((Object _) {
        // Pending records remain on the device and can retry on the next resume.
      }),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = AuthScope.maybeOf(context)?.userId;
    if (_didStart && userId == _userId) return;
    _didStart = true;
    _userId = userId;
    unawaited(_checkForSession(userId, ++_generation));
  }

  Future<void> _checkForSession(String? userId, int generation) async {
    _syncPending(userId);
    Map<String, dynamic>? session;
    try {
      final store = LocalActivitySessionStore(userId);
      session = await store.loadActive();
      if (session != null && session['sessionId'] is String) {
        final completed = await store.load();
        if (completed.any((row) => row['sessionId'] == session!['sessionId'])) {
          await store.clearActive();
          return;
        }
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.activityRecoveryError)),
        );
      }
      return;
    }
    if (!mounted || generation != _generation || session == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _generation) {
        unawaited(_offerRecovery(session!, userId));
      }
    });
  }

  Future<void> _offerRecovery(
    Map<String, dynamic> session,
    String? userId,
  ) async {
    if (ActivitySessionOverlay.isActive) return;
    final generation = _generation;
    final action = await AppFrostedModalSheet.show<bool>(
      context,
      maxWidth: 520,
      constrainContentHeight: true,
      enableDrag: false,
      barrierDismissible: false,
      waitForExit: true,
      builder: (_) => _RecoverySheet(session: session),
    );
    if (!mounted || generation != _generation || action == null) return;
    final store = LocalActivitySessionStore(userId);
    if (!action) {
      try {
        await store.clearActive();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.activityRecoveryError)),
          );
        }
      }
      return;
    }
    try {
      // On cold starts the picker may not have loaded the directory yet.
      if (resolveActivityType(session['activityId'] as String?) == null) {
        await ActivityDirectoryStore.instance.ensureLoaded(
          locale: context.l10n.localeName,
        );
        if (!mounted || generation != _generation) return;
      }
      await ActivitySessionOverlay.restoreActive(context, session, userId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.activityRecoveryError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _RecoverySheet extends StatefulWidget {
  const _RecoverySheet({required this.session});
  final Map<String, dynamic> session;

  @override
  State<_RecoverySheet> createState() => _RecoverySheetState();
}

class _RecoverySheetState extends State<_RecoverySheet> {
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final session = widget.session;
    final type = resolveActivityType('${session['activityId'] ?? ''}');
    final name = '${session['activityName'] ?? ''}'.trim();
    final elapsed = session['elapsedMilliseconds'];
    final start = DateTime.tryParse('${session['startedAt'] ?? ''}')?.toLocal();
    final local = MaterialLocalizations.of(context);
    final startLabel = start == null
        ? '—'
        : '${local.formatMediumDate(start)} · ${TimeOfDay.fromDateTime(start).format(context)}';
    return PopScope<bool>(
      canPop: !_confirming,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _confirming) setState(() => _confirming = false);
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                _confirming
                    ? s.activityRecoverDiscardTitle
                    : s.activityRecoverTitle,
                style: AppTypography.title,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _confirming
                  ? s.activityRecoverDiscardWarning
                  : s.activityRecoverMessage,
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.glass,
                borderRadius: AppRadii.controlBorder,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (type != null)
                          ActivityTypeIcon(
                            type: type,
                            fallback: Icons.directions_run,
                          )
                        else
                          const Icon(
                            Icons.directions_run,
                            color: AppColors.textSecondary,
                          ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            name.isNotEmpty ? name : type?.displayName ?? '—',
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(
                      height: AppSpacing.lg,
                      color: AppColors.divider,
                    ),
                    _detail(
                      s.activityDetailDuration,
                      elapsed is int && elapsed >= 0
                          ? formatActivityTime(Duration(milliseconds: elapsed))
                          : '—',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _detail(s.registrationStart, startLabel),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: _confirming
                  ? s.activityRecoverDiscard
                  : s.activityRecoverContinue,
              expanded: true,
              wrapLabel: true,
              variant: _confirming
                  ? AppButtonVariant.danger
                  : AppButtonVariant.primary,
              onPressed: () => Navigator.pop(context, !_confirming),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton(
              label: _confirming ? s.activityCancel : s.activityRecoverDiscard,
              variant: AppButtonVariant.ghost,
              expanded: true,
              wrapLabel: true,
              onPressed: () => setState(() => _confirming = !_confirming),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.xs,
    children: [
      Text(
        label,
        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
      ),
      Text(value, style: AppTypography.body),
    ],
  );
}
