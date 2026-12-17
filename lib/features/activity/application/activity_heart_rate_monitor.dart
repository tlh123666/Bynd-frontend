import 'dart:async';

import '../../device/domain/device_models.dart';
import '../../heart/data/heart_band_gateway.dart';
import '../domain/models/activity_workout_heart_rate_sample.dart';

/// Captures one real 30-second band PPG reading every five minutes.
///
/// The current vendor SDK exposes a bounded PPG measurement, not a continuous
/// workout stream. We therefore keep a modest sampling cadence and never
/// manufacture values between captures.
class ActivityHeartRateMonitor {
  ActivityHeartRateMonitor({
    required this.gateway,
    required this.device,
    required this.onSample,
    DateTime Function()? clock,
    this.sampleInterval = const Duration(minutes: 5),
  }) : _clock = clock ?? DateTime.now;

  final HeartBandGateway gateway;
  final DeviceSnapshot device;
  final ActivityHeartRateSampleCallback onSample;
  final DateTime Function() _clock;
  final Duration sampleInterval;

  StreamSubscription<Map<String, dynamic>>? _events;
  Timer? _nextCapture;
  Timer? _captureWatchdog;
  DateTime? _captureStartedAt;
  DateTime? _pendingMeasuredAt;
  int? _pendingBpm;
  bool _running = false;
  bool _capturing = false;
  bool _disposed = false;
  int _generation = 0;

  bool get isRunning => _running;

  Future<void> start() async {
    if (_running || _disposed) return;
    _running = true;
    final generation = ++_generation;
    try {
      _events ??= gateway.events.listen(
        (event) => unawaited(_onEvent(event)),
        // This subscription survives pause/resume. Use the active generation.
        onError: (Object _) => _onStreamError(_generation),
      );
      await _capture(generation);
    } catch (_) {
      _capturing = false;
      _scheduleNext(generation);
    }
  }

  Future<void> stop() async {
    if (!_running && !_capturing) return;
    _running = false;
    _generation++;
    _nextCapture?.cancel();
    _nextCapture = null;
    _captureWatchdog?.cancel();
    _captureWatchdog = null;
    _capturing = false;
    _pendingBpm = null;
    _pendingMeasuredAt = null;
    _captureStartedAt = null;
    try {
      await gateway.stop();
    } catch (_) {
      // Ending or pausing a workout must not fail because BLE teardown failed.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _events?.cancel();
    _events = null;
    gateway.dispose();
  }

  Future<void> _capture(int generation) async {
    if (!_running || _disposed || generation != _generation || _capturing) {
      return;
    }
    _capturing = true;
    _pendingBpm = null;
    _pendingMeasuredAt = null;
    _captureStartedAt = _clock().toUtc();
    try {
      await gateway.start(device).timeout(const Duration(seconds: 25));
      if (_running && !_disposed && generation == _generation && _capturing) {
        _captureWatchdog?.cancel();
        _captureWatchdog = Timer(const Duration(seconds: 75), () {
          if (!_capturing || generation != _generation) return;
          _capturing = false;
          _pendingBpm = null;
          _pendingMeasuredAt = null;
          unawaited(gateway.stop().catchError((Object _) {}));
          _scheduleNext(generation);
        });
      }
    } catch (_) {
      if (generation == _generation) {
        _capturing = false;
        unawaited(gateway.stop().catchError((Object _) {}));
        _scheduleNext(generation);
      }
    }
  }

  Future<void> _onEvent(Map<String, dynamic> event) async {
    if (!_running || _disposed || !_capturing) return;
    switch (event['event']) {
      case 'ecg_started':
        final startedMillis = event['startedAtMillis'];
        if (startedMillis is num && startedMillis.isFinite) {
          _captureStartedAt = DateTime.fromMillisecondsSinceEpoch(
            startedMillis.round(),
            isUtc: true,
          );
        } else {
          _captureStartedAt = _clock().toUtc();
        }
      case 'ecg_metrics':
        final bpm = event['heartRate'];
        if (bpm is num && bpm.isFinite && bpm >= 20 && bpm <= 250) {
          _pendingBpm = bpm.round();
          _pendingMeasuredAt = _clock().toUtc();
        }
      case 'ecg_completed':
        final generation = _generation;
        // Ignore duplicate completion events while the sample is being saved.
        // Some band SDKs can emit the terminal event more than once.
        if (!_capturing) return;
        _capturing = false;
        final bpm = _pendingBpm;
        final measuredAt = _pendingMeasuredAt;
        if (bpm != null && measuredAt != null) {
          try {
            await onSample(
              ActivityWorkoutHeartRateSample(measuredAt: measuredAt, bpm: bpm),
            );
          } catch (_) {
            // A local persistence failure is retried by the session checkpoint.
          }
        }
        // Persistence can complete after the user has resumed a new capture.
        if (_generation == generation) _finishCapture();
      case 'ecg_failed' || 'ecg_cancelled':
        _finishCapture();
    }
  }

  void _finishCapture() {
    _capturing = false;
    _captureWatchdog?.cancel();
    _captureWatchdog = null;
    _pendingBpm = null;
    _pendingMeasuredAt = null;
    final generation = _generation;
    _scheduleNext(generation);
  }

  void _onStreamError(int generation) {
    if (!_running || !_capturing || generation != _generation) return;
    _capturing = false;
    _captureWatchdog?.cancel();
    _captureWatchdog = null;
    _pendingBpm = null;
    _pendingMeasuredAt = null;
    unawaited(gateway.stop().catchError((Object _) {}));
    _scheduleNext(generation);
  }

  void _scheduleNext(int generation) {
    if (!_running || _disposed || generation != _generation) return;
    _nextCapture?.cancel();
    final startedAt = _captureStartedAt;
    final dueAt = startedAt?.add(sampleInterval);
    final delay = dueAt == null ? sampleInterval : dueAt.difference(_clock());
    _nextCapture = Timer(
      delay.isNegative ? Duration.zero : delay,
      () => unawaited(_capture(generation)),
    );
  }
}

typedef ActivityHeartRateSampleCallback =
    FutureOr<void> Function(ActivityWorkoutHeartRateSample sample);
