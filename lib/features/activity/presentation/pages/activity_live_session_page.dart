import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../device/application/device_scope.dart';
import '../../../device/data/device_gateways.dart';
import '../../../device/domain/device_models.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/activity_workout_upload_service.dart';
import '../../application/activity_heart_rate_monitor.dart';
import '../../application/activity_weather_controller.dart';
import '../../application/activity_location_controller.dart';
import '../../data/training_goal.dart';
import '../../data/local_workout_store.dart';
import '../../domain/services/activity_elapsed_clock.dart';
import '../../../../core/utils/local_timezone.dart';
import '../widgets/activity_live_dashboard.dart';
import '../widgets/activity_end_session_sheet.dart';
import '../widgets/activity_saved_session_sheet.dart';
import '../widgets/activity_countdown_view.dart';
import '../../domain/models/activity_type.dart';
import '../../domain/models/activity_workout_heart_rate_sample.dart';

/// Records a live activity and queues it for upload after local persistence.
class ActivityLiveSessionPage extends StatefulWidget {
  const ActivityLiveSessionPage({
    required this.location,
    required this.recordRoute,
    required this.activityName,
    this.ownerUserId,
    this.activity,
    this.workout,
    this.initialSession,
    this.targetLoad,
    this.plan,
    this.weather,
    this.onMinimize,
    this.onSessionEnded,
    this.onSessionChanged,
    super.key,
  });
  final ActivityLocationController location;
  final bool recordRoute;
  final String activityName;
  final int? targetLoad;
  final TrainingGoal? plan;
  final ActivityWeatherController? weather;
  final String? ownerUserId;
  final ActivityType? activity;
  final LocalWorkoutPlan? workout;
  final Map<String, dynamic>? initialSession;
  final VoidCallback? onMinimize;
  final VoidCallback? onSessionEnded;
  final void Function(Duration elapsed, bool running)? onSessionChanged;

  @override
  State<ActivityLiveSessionPage> createState() =>
      ActivityLiveSessionPageState();
}

class ActivityLiveSessionPageState extends State<ActivityLiveSessionPage>
    with WidgetsBindingObserver {
  final _clock = ActivityElapsedClock();
  Timer? _timer;
  Timer? _goTimer;
  Timer? _checkpointTimer;
  int _count = 3;
  bool _showGo = false;
  bool _running = false;
  late final _weather = widget.weather ?? ActivityWeatherController();
  void _startWeather() {
    _weather.start(
      Localizations.localeOf(context).toLanguageTag(),
      location: widget.recordRoute ? widget.location : null,
    );
  }

  late final bool _startedAsFreeStrength =
      widget.initialSession?['startedAsFreeStrength'] as bool? ??
      widget.workout == null;
  bool _pausedAtCompletion = false;

  double? get _recordedDistance => widget.recordRoute
      ? (widget.location.distanceMeters == 0 &&
                widget.location.diagnostics.recordedCount == 0
            ? null
            : widget.location.distanceMeters)
      : (_activityProgress['distanceMeters'] as num?)?.toDouble();
  bool _foreground = true;
  bool _pausedInBackground = false;
  LocalWorkoutPlan? _sessionWorkout;
  int _sessionCompletedSets = 0;
  Map<String, dynamic> _activityProgress = {};
  DateTime? _startedAt;
  DateTime? _activeSegmentStartedAt;
  final List<Map<String, Object?>> _completedTimingSegments = [];
  bool _recoveredFromInterruption = false;
  Map<String, dynamic>? _savedSnapshot;
  bool _finished = false;
  final List<ActivityWorkoutHeartRateSample> _heartRateSamples = [];
  ActivityHeartRateMonitor? _heartRateMonitor;
  DeviceSnapshot? _heartRateDevice;
  String? _heartRateDeviceSerial;
  Future<void>? _heartRateSync;
  bool _syncAgain = false;
  late final LocalActivitySessionStore _sessionStore =
      LocalActivitySessionStore(widget.ownerUserId);
  late String _sessionId;

  bool get _isTraining {
    final restored = widget.initialSession?['isTraining'];
    return restored is bool ? restored : widget.activity?.isTraining ?? true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final restored = widget.initialSession;
    if (restored == null) {
      _sessionId = _newSessionId();
      if (widget.targetLoad != null) {
        _activityProgress['targetLoad'] = widget.targetLoad;
      }
      unawaited(_persistActiveSession());
    } else {
      final savedDeviceSerial = restored['heartRateDeviceSerial'];
      if (savedDeviceSerial is String && savedDeviceSerial.trim().isNotEmpty) {
        _heartRateDeviceSerial = savedDeviceSerial.trim();
      }
      final savedHeartRateSamples = restored['heartRateSamples'];
      if (savedHeartRateSamples is List) {
        _heartRateSamples.addAll(
          savedHeartRateSamples
              .map(ActivityWorkoutHeartRateSample.fromJson)
              .whereType<ActivityWorkoutHeartRateSample>(),
        );
      }
      _heartRateSamples.sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
      _pausedAtCompletion = restored['pausedAtCompletion'] == true;
      final savedProgress = restored['activityProgress'];
      if (savedProgress is Map) {
        _activityProgress = Map<String, dynamic>.from(savedProgress);
      }
      _sessionId = restored['sessionId'] is String
          ? restored['sessionId'] as String
          : _newSessionId();
      _startedAt = DateTime.tryParse('${restored['startedAt'] ?? ''}');
      final savedSegments = restored['segments'];
      if (savedSegments is List) {
        for (final segment in savedSegments) {
          if (segment is Map) {
            _completedTimingSegments.add(Map<String, Object?>.from(segment));
          }
        }
      }
      final openStart = DateTime.tryParse(
        '${restored['activeSegmentStartedAt'] ?? ''}',
      );
      final checkpoint = DateTime.tryParse('${restored['updatedAt'] ?? ''}');
      if (openStart != null &&
          checkpoint != null &&
          checkpoint.isAfter(openStart)) {
        _completedTimingSegments.add({
          'index': _completedTimingSegments.length,
          'startAt': openStart.toUtc().toIso8601String(),
          'endAt': checkpoint.toUtc().toIso8601String(),
          'startReason': restored['activeSegmentStartReason'] ?? 'start',
          'endReason': 'interruption',
        });
      }
      _recoveredFromInterruption = true;
      final elapsed = restored['elapsedMilliseconds'];
      if (_startedAt != null) {
        _clock.restorePaused(
          Duration(milliseconds: elapsed is int && elapsed >= 0 ? elapsed : 0),
        );
      }
      _count = _startedAt == null ? 3 : 0;
      _sessionWorkout = widget.workout?.copy();
      final completed = restored['completedSets'];
      _sessionCompletedSets = completed is int && completed >= 0
          ? completed
          : 0;
      if (widget.recordRoute) {
        widget.location.restoreRecording(
          restored['routeSegments'],
          restored['distanceMeters'],
        );
        unawaited(widget.location.enable());
      }
      unawaited(_persistActiveSession());
    }
    _checkpointTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _running) unawaited(_persistActiveSession());
    });
    _timer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (!mounted || !_foreground) return;
      if (_count == 0 && !_showGo) {
        if (!_running) return;
        setState(() {});
        widget.onSessionChanged?.call(_clock.elapsed, _running);
        return;
      }
      if (_count > 1) {
        setState(() => _count--);
      } else if (_count == 1) {
        // 训练计时独立于定位，轨迹由定位处理器在精度达标后开始记录。
        _clock.start();
        _startedAt = DateTime.now();
        _activeSegmentStartedAt = _startedAt;
        if (widget.recordRoute) widget.location.startRecording();
        _startWeather();
        setState(() {
          _count = 0;
          _showGo = true;
          _running = true;
        });
        unawaited(_syncHeartRateMonitor());
        unawaited(_persistActiveSession());
        widget.onSessionChanged?.call(_clock.elapsed, true);
        // 会话在提示开始时计时；提示只覆盖界面，不延迟轨迹记录。
        _goTimer = Timer(const Duration(milliseconds: 750), () {
          if (mounted) setState(() => _showGo = false);
        });
        // 会话页面维持原有的一秒刷新频率。
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _foreground && _running) {
            setState(() {});
            widget.onSessionChanged?.call(_clock.elapsed, _running);
          }
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_running) unawaited(_syncHeartRateMonitor());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    // Lifecycle changes do not mean the user paused. Keep the elapsed clock
    // and location stream running while the app is backgrounded.
    if (!_foreground) {
      unawaited(_persistActiveSession());
    } else if (_running) {
      unawaited(_syncHeartRateMonitor());
    }
  }

  Future<void> _syncHeartRateMonitor() {
    final pending = _heartRateSync;
    if (pending != null) {
      _syncAgain = true;
      return pending;
    }
    final operation = _drainHeartRateChanges();
    _heartRateSync = operation;
    return operation.whenComplete(() {
      if (identical(_heartRateSync, operation)) _heartRateSync = null;
    });
  }

  Future<void> _drainHeartRateChanges() async {
    do {
      _syncAgain = false;
      await _syncHeartRateMonitorInternal();
    } while (_syncAgain && mounted && !_finished);
  }

  Future<void> _syncHeartRateMonitorInternal() async {
    final devices = DeviceScope.maybeOf(context);
    final device = devices?.device;
    if (!_running ||
        !supportsNativeBand ||
        devices?.isDemo == true ||
        device == null ||
        !device.connected ||
        device.transportId == null ||
        device.serialNumber.trim().isEmpty ||
        (_heartRateDeviceSerial != null &&
            !sameBandIdentity(_heartRateDeviceSerial!, device.serialNumber))) {
      await _disposeHeartRateMonitor();
      return;
    }
    final current = _heartRateDevice;
    if (_heartRateMonitor != null &&
        current?.id == device.id &&
        current?.transportId == device.transportId &&
        current?.serialNumber == device.serialNumber) {
      if (current != null && _heartRateMonitor!.isRunning) return;
      _heartRateDevice = device;
      await _heartRateMonitor!.start();
      return;
    }
    await _disposeHeartRateMonitor();
    if (!mounted || !_running || _finished || _syncAgain) return;
    final monitor = ActivityHeartRateMonitor(
      device: device,
      onSample: _recordHeartRateSample,
    );
    _heartRateDevice = device;
    _heartRateMonitor = monitor;
    await monitor.start();
  }

  Future<void> _recordHeartRateSample(
    ActivityWorkoutHeartRateSample sample,
  ) async {
    if (_finished || !_running || !mounted) return;
    final serial = _heartRateDevice?.serialNumber.trim();
    if (serial == null || serial.isEmpty) return;
    final start = _activeSegmentStartedAt;
    if (start == null || sample.measuredAt.isBefore(start)) return;
    if (_heartRateDeviceSerial != null &&
        !sameBandIdentity(serial, _heartRateDeviceSerial!)) {
      return;
    }
    _heartRateDeviceSerial ??= serial;
    // Most samples append. Only search the session when a batch arrives late.
    var index = _heartRateSamples.length;
    if (index > 0 &&
        !sample.measuredAt.isAfter(_heartRateSamples.last.measuredAt)) {
      var low = 0;
      while (low < index) {
        final mid = (low + index) ~/ 2;
        final cmp = _heartRateSamples[mid].measuredAt.compareTo(
          sample.measuredAt,
        );
        if (cmp == 0) return;
        if (cmp < 0) {
          low = mid + 1;
        } else {
          index = mid;
        }
      }
    }
    setState(() => _heartRateSamples.insert(index, sample));
    // The periodic checkpoint batches samples. Pause and background flush immediately.
  }

  Future<void> _stopHeartRateMonitor() async {
    await _heartRateMonitor?.stop();
  }

  Future<void> _disposeHeartRateMonitor() async {
    final monitor = _heartRateMonitor;
    _heartRateMonitor = null;
    _heartRateDevice = null;
    await monitor?.dispose();
  }

  @override
  void dispose() {
    if (widget.weather == null) _weather.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _goTimer?.cancel();
    _checkpointTimer?.cancel();
    unawaited(_disposeHeartRateMonitor());
    widget.location.pauseRecording();
    super.dispose();
  }

  bool _showingEndSheet = false;

  Future<void> _finish() async {
    if (_showingEndSheet || _finished) return;
    _showingEndSheet = true;
    try {
      await _confirmFinish();
    } finally {
      _showingEndSheet = false;
    }
  }

  Future<void> _confirmFinish() async {
    if (_count > 0) {
      await _leaveSession();
      return;
    }
    final discarded = await ActivityEndSessionSheet.show(
      context,
      isTraining: _isTraining,
      elapsed: _clock.elapsed,
      heartRateSamples: _heartRateSamples,
      distanceMeters: _recordedDistance,
      onSave: _saveSession,
    );
    if (!mounted || discarded == null) return;
    if (!discarded) {
      await ActivitySavedSessionSheet.show(context, _savedSnapshot!);
      if (!mounted) return;
    }
    await _leaveSession();
  }

  /// Called only after the user confirms replacing a minimized workout.
  Future<bool> finishForReplacement() async {
    if (_showingEndSheet ||
        _finished ||
        _count > 0 ||
        _startedAt == null ||
        _clock.elapsed.inSeconds < 1) {
      return false;
    }
    _showingEndSheet = true;
    try {
      await _saveSession(null, backgroundUpload: true);
      if (!mounted || !_finished) return false;
      await _leaveSession();
      return true;
    } finally {
      _showingEndSheet = false;
    }
  }

  Future<void> _saveSession(
    int? effort, {
    bool backgroundUpload = false,
  }) async {
    final wasRunning = _running;
    final endedAt = DateTime.now();
    final completedBeforeSave = _completedTimingSegments.length;
    if (wasRunning) {
      _clock.pause();
      _closeTimingSegment(endedAt, 'finish');
      widget.location.pauseRecording();
      setState(() => _running = false);
    }
    await _stopHeartRateMonitor();
    final snapshot = <String, Object?>{
      'sessionId': _sessionId,
      'activityId': widget.activity?.id,
      'activityName': widget.activityName,
      'isTraining': _isTraining,
      'startedAt': _startedAt?.toUtc().toIso8601String(),
      'endedAt': endedAt.toUtc().toIso8601String(),
      'durationMilliseconds': _timingMilliseconds,
      'timezone': localIanaTimezone(_startedAt),
      'segments': List<Map<String, Object?>>.unmodifiable(
        _completedTimingSegments,
      ),
      'effort': ?effort,
      if (_isTraining) 'completedSets': _sessionCompletedSets,
      if (_activityProgress.isNotEmpty) 'activityProgress': _activityProgress,
      if (_isTraining)
        'workout': (_sessionWorkout ?? widget.workout)?.toJson(
          includeCompletion: true,
        ),
      'heartRateSamples': [
        for (final sample in _heartRateSamples) sample.toJson(),
      ],
      if (_heartRateDeviceSerial != null)
        'heartRateDeviceSerial': _heartRateDeviceSerial,
      if (widget.recordRoute) 'routeRequested': true,
      'distanceMeters': _recordedDistance,
      if (!widget.recordRoute && _activityProgress['distanceMeters'] is num)
        'distanceSource': 'manual',
      'routeSegments': widget.recordRoute
          ? [
              for (final segment in widget.location.segments)
                [
                  for (final point in segment)
                    {
                      'latitude': point.latitude,
                      'longitude': point.longitude,
                      'timestamp': point.timestamp.toUtc().toIso8601String(),
                      if (point.accuracy.isFinite)
                        'accuracyMeters': point.accuracy,
                      if (point.altitude.isFinite)
                        'altitudeMeters': point.altitude,
                      if (point.speed.isFinite && point.speed >= 0)
                        'speedMetersPerSecond': point.speed,
                    },
                ],
            ]
          : null,
    };
    try {
      final saved = await _sessionStore.save(snapshot);
      _savedSnapshot = saved;
      _finished = true;
      await _sessionStore.clearActive();
      final ownerUserId = widget.ownerUserId;
      if (mounted &&
          ownerUserId != null &&
          AuthScope.maybeOf(context)?.userId == ownerUserId) {
        final upload = _syncSaved(
          ownerUserId,
          saved,
          refresh: !backgroundUpload,
        );
        if (backgroundUpload) {
          unawaited(upload);
        } else {
          await upload;
        }
      }
    } catch (_) {
      if (_finished) return;
      if (mounted && wasRunning) {
        if (_completedTimingSegments.length > completedBeforeSave) {
          _completedTimingSegments.last['endReason'] = 'interruption';
        }
        _recoveredFromInterruption = true;
        if (_foreground) {
          setState(_resumeSession);
          unawaited(_syncHeartRateMonitor());
        } else {
          setState(() => _pausedInBackground = true);
        }
        unawaited(_persistActiveSession());
        widget.onSessionChanged?.call(_clock.elapsed, _running);
      }
      rethrow;
    }
  }

  Future<void> _syncSaved(
    String owner,
    Map<String, dynamic> saved, {
    required bool refresh,
  }) async {
    try {
      await ActivityWorkoutUploadService().syncOne(owner, saved);
      if (!refresh || !mounted) return;
      final persisted = await _sessionStore.load();
      final matches = persisted.where(
        (row) => row['sessionId'] == saved['sessionId'],
      );
      if (matches.length == 1) _savedSnapshot = matches.single;
    } catch (_) {
      // The durable local row remains in the retry queue.
    }
  }

  Future<void> _leaveSession() async {
    _finished = true;
    await _disposeHeartRateMonitor();
    try {
      await _sessionStore.clearActive();
    } catch (_) {
      // Do not strand a completed or discarded workout on a storage failure.
    }
    if (!mounted) return;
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
        workout: _sessionWorkout ?? widget.workout,
        initialCompletedSets: _sessionCompletedSets,
        startedAsFreeStrength: _startedAsFreeStrength,
        pausedAtCompletion: _pausedAtCompletion,
        initialActivityProgress: _activityProgress,
        plan: widget.plan,
        periodEnds: [
          for (final period in _completedTimingSegments)
            ?DateTime.tryParse('${period['endAt']}'),
        ],
        location: widget.location,
        recordRoute: widget.recordRoute,
        elapsed: _clock.elapsed,
        running: _running,
        pausedInBackground: _pausedInBackground,
        onFinish: _finish,
        heartRateSamples: _heartRateSamples,
        onClose: widget.onMinimize,
        onTrainingChanged: (workout, completed) {
          _sessionWorkout = workout;
          _sessionCompletedSets = completed;
          if (!_startedAsFreeStrength &&
              workout != null &&
              workout.setCount > 0) {
            if (_running && completed >= workout.setCount) {
              _togglePause(completion: true);
              return;
            }
            if (_pausedAtCompletion && completed < workout.setCount) {
              _togglePause();
              return;
            }
          }
          unawaited(_persistActiveSession());
        },
        onActivityProgressChanged: (progress) {
          _activityProgress = Map<String, dynamic>.from(progress);
          final activity = widget.activity;
          if (_running &&
              activity?.livePageFamily == ActivityLivePageFamily.eventStages &&
              progress['stageIndex'] == activity!.eventStageKeys.length) {
            _togglePause(completion: true);
            return;
          }
          unawaited(_persistActiveSession());
        },
        onPause: _togglePause,
      ),
    );
  }

  void _togglePause({bool completion = false}) {
    setState(() {
      _pausedAtCompletion = completion;
      if (_running) {
        _clock.pause();
        _closeTimingSegment(DateTime.now(), 'pause');
        widget.location.pauseRecording();
        _running = false;
      } else {
        _resumeSession();
      }
    });
    if (_running) {
      unawaited(_syncHeartRateMonitor());
    } else {
      unawaited(_stopHeartRateMonitor());
    }
    unawaited(_persistActiveSession());
    widget.onSessionChanged?.call(_clock.elapsed, _running);
  }

  String _newSessionId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  String _activeSegmentStartReason = 'start';

  void _resumeSession() {
    _pausedInBackground = false;
    _clock.resume();
    _activeSegmentStartedAt = DateTime.now();
    _activeSegmentStartReason = _completedTimingSegments.isEmpty
        ? 'start'
        : _recoveredFromInterruption
        ? 'recovery_resume'
        : 'manual_resume';
    _recoveredFromInterruption = false;
    if (widget.recordRoute) widget.location.resumeRecording();
    _startWeather();
    _running = true;
  }

  int get _timingMilliseconds => _completedTimingSegments.fold(0, (
    total,
    segment,
  ) {
    final start = DateTime.tryParse('${segment['startAt']}');
    final end = DateTime.tryParse('${segment['endAt']}');
    if (start == null || end == null) return total;
    return total + end.millisecondsSinceEpoch - start.millisecondsSinceEpoch;
  });

  void _closeTimingSegment(DateTime endedAt, String reason) {
    final startedAt = _activeSegmentStartedAt;
    _activeSegmentStartedAt = null;
    if (startedAt == null ||
        endedAt.millisecondsSinceEpoch <= startedAt.millisecondsSinceEpoch) {
      return;
    }
    _completedTimingSegments.add({
      'index': _completedTimingSegments.length,
      'startAt': startedAt.toUtc().toIso8601String(),
      'endAt': endedAt.toUtc().toIso8601String(),
      'startReason': _activeSegmentStartReason,
      'endReason': reason,
    });
  }

  Future<void> _persistActiveSession() async {
    if (!mounted || _finished) return;
    final elapsed = _clock.elapsed.inMilliseconds;
    final session = <String, Object?>{
      'schemaVersion': 1,
      'sessionId': _sessionId,
      'ownerUserId': widget.ownerUserId,
      'activityId': widget.activity?.id,
      'activityName': widget.activityName,
      'isTraining': _isTraining,
      'recordRoute': widget.recordRoute,
      'startedAsFreeStrength': _startedAsFreeStrength,
      'pausedAtCompletion': _pausedAtCompletion,
      'phase': _count > 0 ? 'countdown' : (_running ? 'running' : 'paused'),
      'countdown': _count,
      'startedAt': _startedAt?.toUtc().toIso8601String(),
      'elapsedMilliseconds': elapsed,
      'timezone': localIanaTimezone(_startedAt),
      'segments': List<Map<String, Object?>>.unmodifiable(
        _completedTimingSegments,
      ),
      'activeSegmentStartedAt': _activeSegmentStartedAt
          ?.toUtc()
          .toIso8601String(),
      'activeSegmentStartReason': _activeSegmentStartReason,
      'completedSets': _sessionCompletedSets,
      'activityProgress': _activityProgress,
      'workout': (_sessionWorkout ?? widget.workout)?.toJson(
        includeCompletion: true,
      ),
      'heartRateSamples': [
        for (final sample in _heartRateSamples) sample.toJson(),
      ],
      if (_heartRateDeviceSerial != null)
        'heartRateDeviceSerial': _heartRateDeviceSerial,
      'distanceMeters': _recordedDistance,
      if (!widget.recordRoute && _activityProgress['distanceMeters'] is num)
        'distanceSource': 'manual',
      'routeSegments': widget.recordRoute
          ? [
              for (final segment in widget.location.segments)
                [
                  for (final point in segment)
                    {
                      'latitude': point.latitude,
                      'longitude': point.longitude,
                      'timestamp': point.timestamp.toUtc().toIso8601String(),
                      if (point.accuracy.isFinite)
                        'accuracyMeters': point.accuracy,
                      if (point.altitude.isFinite)
                        'altitudeMeters': point.altitude,
                      if (point.speed.isFinite && point.speed >= 0)
                        'speedMetersPerSecond': point.speed,
                    },
                ],
            ]
          : null,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
    try {
      await _sessionStore.saveActive(session);
    } catch (_) {
      // Leave the in-memory workout usable; the next checkpoint retries.
    }
  }
}
