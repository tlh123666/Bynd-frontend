import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations_context.dart';
import '../../../../core/auth/auth_scope.dart';
import '../../data/local_activity_session_store.dart';
import '../../application/activity_location_controller.dart';
import '../../data/local_workout_store.dart';
import '../../domain/services/activity_elapsed_clock.dart';
import '../widgets/activity_live_dashboard.dart';
import '../widgets/activity_end_session_sheet.dart';
import '../widgets/activity_saved_session_sheet.dart';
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
    this.onMinimize,
    this.onSessionEnded,
    this.onSessionChanged,
    super.key,
  });
  final ActivityLocationController location;
  final bool recordRoute;
  final String activityName;
  final ActivityType? activity;
  final LocalWorkoutPlan? workout;
  final VoidCallback? onMinimize;
  final VoidCallback? onSessionEnded;
  final void Function(Duration elapsed, bool running)? onSessionChanged;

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
  LocalWorkoutPlan? _sessionWorkout;
  int _sessionCompletedSets = 0;
  DateTime? _startedAt;
  Map<String, dynamic>? _savedSnapshot;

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
        _startedAt = DateTime.now();
        if (widget.recordRoute) widget.location.startRecording();
        setState(() {
          _count = 0;
          _showGo = true;
          _running = true;
        });
        widget.onSessionChanged?.call(_clock.elapsed, true);
        // 会话在提示开始时计时；提示只覆盖界面，不延迟轨迹记录。
        _goTimer = Timer(const Duration(milliseconds: 750), () {
          if (mounted) setState(() => _showGo = false);
        });
        // 会话页面维持原有的一秒刷新频率。
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _foreground) {
            setState(() {});
            widget.onSessionChanged?.call(_clock.elapsed, _running);
          }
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
      widget.onSessionChanged?.call(_clock.elapsed, false);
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
      _leaveSession();
      return;
    }
    // 恢复及日常活动仍沿用现有结束确认，训练才展示主观努力刻度。
    final confirmed = widget.activity?.isTraining == false
        ? await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(context.l10n.activityDiscardTitle),
              content: Text(context.l10n.activityDiscardMessage),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(context.l10n.activityCancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(context.l10n.activityConfirm),
                ),
              ],
            ),
          )
        : await ActivityEndSessionSheet.show(
            context,
            onSave: (effort) async {
              // 保存快照时冻结计时与轨迹，避免保存后的数据继续变化。
              final wasRunning = _running;
              if (wasRunning) {
                _clock.pause();
                widget.location.pauseRecording();
                setState(() => _running = false);
              }
              final snapshot = <String, Object?>{
                'activityId': widget.activity?.id,
                'activityName': widget.activityName,
                'startedAt': _startedAt?.toUtc().toIso8601String(),
                'endedAt': DateTime.now().toUtc().toIso8601String(),
                'durationMilliseconds': _clock.elapsed.inMilliseconds,
                'effort': effort,
                'completedSets': _sessionCompletedSets,
                'workout': (_sessionWorkout ?? widget.workout)?.toJson(),
                'distanceMeters': widget.recordRoute
                    ? widget.location.distanceMeters
                    : null,
                'routeSegments': widget.recordRoute
                    ? [
                        for (final segment in widget.location.segments)
                          [
                            for (final point in segment)
                              {
                                'latitude': point.latitude,
                                'longitude': point.longitude,
                                'timestamp': point.timestamp
                                    .toUtc()
                                    .toIso8601String(),
                              },
                          ],
                      ]
                    : null,
              };
              try {
                await LocalActivitySessionStore(
                  AuthScope.maybeOf(context)?.userId,
                ).save(snapshot);
                _savedSnapshot = snapshot;
              } catch (_) {
                // 写入失败时恢复之前的状态，后台时仍需用户主动继续。
                if (mounted && wasRunning) {
                  if (_foreground) {
                    _clock.resume();
                    if (widget.recordRoute) widget.location.resumeRecording();
                    setState(() => _running = true);
                  } else {
                    setState(() => _pausedInBackground = true);
                  }
                }
                rethrow;
              }
            },
          );
    if (!mounted || confirmed == null) return;
    // 非训练活动的 false 是取消，训练弹层的 false 才是保存成功。
    if (widget.activity?.isTraining == false) {
      if (confirmed) _leaveSession();
      return;
    }
    if (!confirmed) {
      await ActivitySavedSessionSheet.show(context, _savedSnapshot!);
      if (!mounted) return;
    }
    _leaveSession();
  }

  void _leaveSession() {
    final end = widget.onSessionEnded;
    if (end != null) {
      end();
    } else {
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
        if (!didPop) (widget.onMinimize ?? _finish)();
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
        onClose: widget.onMinimize,
        onTrainingChanged: (workout, completed) {
          _sessionWorkout = workout;
          _sessionCompletedSets = completed;
        },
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
          widget.onSessionChanged?.call(_clock.elapsed, _running);
        },
      ),
    );
  }
}
