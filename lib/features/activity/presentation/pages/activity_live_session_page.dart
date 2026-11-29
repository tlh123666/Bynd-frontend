import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_location_controller.dart';
import '../../domain/services/activity_elapsed_clock.dart';
import '../widgets/activity_live_dashboard.dart';
import '../../domain/models/activity_type.dart';
import '../localization/activity_gps_localizations.dart';

/// 倒计时完成后开始本地会话；目前没有服务端保存接口。
class ActivityLiveSessionPage extends StatefulWidget {
  const ActivityLiveSessionPage({
    required this.location,
    required this.recordRoute,
    required this.activityName,
    this.activity,
    super.key,
  });
  final ActivityLocationController location;
  final bool recordRoute;
  final String activityName;
  final ActivityType? activity;

  @override
  State<ActivityLiveSessionPage> createState() =>
      _ActivityLiveSessionPageState();
}

class _ActivityLiveSessionPageState extends State<ActivityLiveSessionPage>
    with WidgetsBindingObserver {
  final _clock = ActivityElapsedClock();
  Timer? _timer;
  int _count = 3;
  bool _running = false;
  bool _foreground = true;
  bool _pausedInBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_foreground) return;
      if (_count > 1) {
        setState(() => _count--);
      } else if (_count == 1) {
        // 倒计时期间丢失定位时等待恢复，避免开始后产生空轨迹。
        if (widget.recordRoute && !widget.location.hasFreshPosition) {
          return;
        }
        _clock.start();
        if (widget.recordRoute) widget.location.startRecording();
        setState(() {
          _count = 0;
          _running = true;
        });
      } else {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground && _running) {
      _clock.pause();
      widget.location.pauseRecording();
      setState(() {
        _running = false;
        _pausedInBackground = true;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    widget.location.pauseRecording();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_count > 0) {
      Navigator.of(context).pop();
      return;
    }
    final s = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.activityDiscardTitle),
        content: Text(s.activityDiscardMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.activityCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.activityConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    if (_count > 0) {
      return Scaffold(
        backgroundColor: const Color(0xff111a20),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$_count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 96,
                  fontWeight: FontWeight.w200,
                ),
              ),
              if (widget.recordRoute)
                ListenableBuilder(
                  listenable: widget.location,
                  builder: (context, _) => widget.location.hasFreshPosition
                      ? const SizedBox.shrink()
                      : Column(
                          children: [
                            Text(
                              activityGpsLabel(s, widget.location.status),
                              style: const TextStyle(color: Colors.white70),
                            ),
                            TextButton(
                              onPressed: _finish,
                              child: Text(s.activityCancel),
                            ),
                          ],
                        ),
                ),
            ],
          ),
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: ActivityLiveDashboard(
        activityName: widget.activityName,
        activity: widget.activity,
        location: widget.location,
        recordRoute: widget.recordRoute,
        elapsed: _clock.elapsed,
        running: _running,
        pausedInBackground: _pausedInBackground,
        onFinish: _finish,
        onPause: () {
          setState(() {
            if (_running) {
              _clock.pause();
              widget.location.pauseRecording();
            } else {
              _pausedInBackground = false;
              _clock.resume();
              if (widget.recordRoute) widget.location.resumeRecording();
            }
            _running = !_running;
          });
        },
      ),
    );
  }
}
