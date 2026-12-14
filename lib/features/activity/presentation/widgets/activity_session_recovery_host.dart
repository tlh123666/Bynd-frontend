import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/auth/auth_scope.dart';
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
    final strings = context.l10n;
    final action = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.activityRecoverTitle),
        content: Text(strings.activityRecoverMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.activityRecoverDiscard),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.activityRecoverContinue),
          ),
        ],
      ),
    );
    if (!mounted || action == null) return;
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
