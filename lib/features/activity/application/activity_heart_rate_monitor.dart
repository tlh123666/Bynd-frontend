import 'dart:async';
import 'package:flutter/services.dart';
import '../../device/domain/device_models.dart';
import '../domain/models/activity_workout_heart_rate_sample.dart';

/// Owns only the workout stream. No samples are synthesized between packets.
class ActivityHeartRateMonitor {
  ActivityHeartRateMonitor({
    required this.device,
    required this.onSample,
    DateTime Function()? clock,
    this.channel = const EventChannel('com.bynd/workout_pulse'),
  }) : _clock = clock ?? DateTime.now;

  final DeviceSnapshot device;
  final EventChannel channel;
  final DateTime Function() _clock;
  final FutureOr<void> Function(ActivityWorkoutHeartRateSample) onSample;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retry;
  Timer? _watchdog;
  int _generation = 0;
  DateTime? _last;
  bool _disposed = false;
  bool _running = false;
  bool get isRunning => _running;

  Future<void> start() async {
    if (_running ||
        _disposed ||
        !device.connected ||
        device.transportId == null) {
      return;
    }
    _running = true;
    _listen(++_generation);
  }

  void _listen(int generation) {
    if (!_running || generation != _generation) return;
    final since = _clock().toUtc();
    void restart([Object? error]) {
      if (!_running || _generation != generation) return;
      final next = ++_generation;
      _watchdog?.cancel();
      unawaited(_subscription?.cancel());
      _subscription = null;
      if (error is PlatformException &&
          const {
            'identity_mismatch',
            'unsupported_platform',
            'invalid_device',
            'permission_denied',
          }.contains(error.code)) {
        _running = false;
        return;
      }
      _retry = Timer(const Duration(seconds: 5), () => _listen(next));
    }

    void arm() {
      _watchdog?.cancel();
      _watchdog = Timer(const Duration(seconds: 75), restart);
    }

    arm();
    _subscription = channel
        .receiveBroadcastStream({
          'workout': true,
          'deviceId': device.transportId,
          'serialNumber': device.serialNumber,
        })
        .listen(
          (event) async {
            if (!_running || generation != _generation || event is! Map) return;
            final bpm = event['bpm'];
            final millis = event['at'];
            if (bpm is! int ||
                bpm < 20 ||
                bpm > 250 ||
                millis is! int ||
                millis < since.millisecondsSinceEpoch ||
                millis > _clock().millisecondsSinceEpoch + 1000) {
              return;
            }
            final at = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
            final last = _last;
            if (last != null &&
                millis ~/ 1000 <= last.millisecondsSinceEpoch ~/ 1000) {
              return;
            }
            _last = at;
            arm();
            await onSample(
              ActivityWorkoutHeartRateSample(measuredAt: at, bpm: bpm),
            );
          },
          onError: restart,
          onDone: restart,
        );
  }

  Future<void> stop() async {
    _running = false;
    _generation++;
    _watchdog?.cancel();
    _retry?.cancel();
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
  }
}
