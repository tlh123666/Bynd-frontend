import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_location_controller.dart';
import '../../domain/services/activity_elapsed_clock.dart';
import '../widgets/activity_route_map.dart';
import '../localization/activity_gps_localizations.dart';

/// 倒计时完成后开始本地会话；目前没有服务端保存接口。
class ActivityLiveSessionPage extends StatefulWidget {
  const ActivityLiveSessionPage({
    required this.location,
    required this.recordRoute,
    required this.activityName,
    super.key,
  });
  final ActivityLocationController location;
  final bool recordRoute;
  final String activityName;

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
    final seconds = _clock.elapsed.inSeconds;
    final elapsed =
        '${(seconds ~/ 3600).toString().padLeft(2, '0')}:${(seconds ~/ 60 % 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        backgroundColor: const Color(0xff111a20),
        body: Stack(
          children: [
            if (widget.recordRoute)
              Positioned.fill(
                child: ActivityRouteMap(location: widget.location),
              ),
            SafeArea(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      widget.activityName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    leading: IconButton(
                      onPressed: _finish,
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    elapsed,
                    style: const TextStyle(color: Colors.white, fontSize: 56),
                  ),
                  if (widget.recordRoute)
                    ListenableBuilder(
                      listenable: widget.location,
                      builder: (context, _) => Text(
                        '${s.activityDistance}: ${(widget.location.distanceMeters / 1000).toStringAsFixed(2)} km',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  if (_pausedInBackground)
                    Text(
                      s.activityPausedInBackground,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  if (widget.recordRoute)
                    ListenableBuilder(
                      listenable: widget.location,
                      builder: (context, _) {
                        final status = widget.location.status;
                        final canRetry =
                            status != ActivityGpsStatus.ready &&
                            status != ActivityGpsStatus.locating;
                        return TextButton(
                          onPressed: canRetry ? widget.location.enable : null,
                          child: Text(
                            '${activityGpsLabel(s, status)}${canRetry ? ' · ${s.activityRetryGps}' : ''}',
                          ),
                        );
                      },
                    ),
                  Text(
                    s.activitySessionLocal,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            if (_running) {
                              _clock.pause();
                              widget.location.pauseRecording();
                            } else {
                              _pausedInBackground = false;
                              _clock.resume();
                              if (widget.recordRoute) {
                                widget.location.resumeRecording();
                              }
                            }
                            _running = !_running;
                          });
                        },
                        child: Text(
                          _running ? s.activityPause : s.activityResume,
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed: _finish,
                        child: Text(s.activityFinish),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
