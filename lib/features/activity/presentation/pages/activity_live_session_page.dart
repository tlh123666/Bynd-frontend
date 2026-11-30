import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_location_controller.dart';
import '../../data/local_workout_store.dart';
import '../../domain/services/activity_elapsed_clock.dart';
import '../widgets/activity_live_dashboard.dart';
import '../widgets/activity_countdown_view.dart';
import '../../domain/models/activity_type.dart';

/// 倒计时完成后开始本地会话；目前没有服务端保存接口。
class ActivityLiveSessionPage extends StatefulWidget {
  const ActivityLiveSessionPage({
    required this.location,
    required this.recordRoute,
    required this.activityName,
    this.activity,
    this.workout,
    super.key,
  });
  final ActivityLocationController location;
  final bool recordRoute;
  final String activityName;
  final ActivityType? activity;
  final LocalWorkoutPlan? workout;

  @override
  State<ActivityLiveSessionPage> createState() =>
      _ActivityLiveSessionPageState();
}

class _ActivityLiveSessionPageState extends State<ActivityLiveSessionPage>
    with WidgetsBindingObserver {
  final _clock = ActivityElapsedClock();
  Timer? _timer;
  Timer? _goTimer;
  int _count = 3;
  bool _showGo = false;
  bool _running = false;
  bool _foreground = true;
  bool _pausedInBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(milliseconds: 900), (_) {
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
          _showGo = true;
          _running = true;
        });
        // 会话在提示开始时计时；提示只覆盖界面，不延迟轨迹记录。
        _goTimer = Timer(const Duration(milliseconds: 750), () {
          if (mounted) setState(() => _showGo = false);
        });
        // 会话页面维持原有的一秒刷新频率。
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _foreground) setState(() {});
        });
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
    _goTimer?.cancel();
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
    if (_count > 0 || _showGo) {
      return ActivityCountdownView(
        count: _count,
        goLabel: s.activityCountdownGo,
        location: widget.recordRoute && _count > 0 ? widget.location : null,
        onCancel: _finish,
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
        workout: widget.workout,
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
