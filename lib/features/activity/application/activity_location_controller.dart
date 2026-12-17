import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:geolocator/geolocator.dart';
import '../domain/services/gps_track_processor.dart';
import 'activity_location_permission.dart';

export '../domain/services/gps_track_processor.dart'
    show ActivityLocationPolicy;

/// 定位服务入口，便于替换平台实现并测试权限与订阅生命周期。
abstract interface class ActivityLocationSource {
  Future<bool> serviceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Stream<Position> positions();
}

class GeolocatorActivityLocationSource implements ActivityLocationSource {
  const GeolocatorActivityLocationSource();

  @override
  Future<bool> serviceEnabled() => Geolocator.isLocationServiceEnabled();
  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();
  @override
  Future<LocationPermission> requestPermission() =>
      ActivityLocationPermission.requestOnce();
  @override
  Stream<Position> positions() {
    final LocationSettings settings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        intervalDuration: const Duration(seconds: 1),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'BYND workout tracking',
          notificationText: 'Your workout is in progress.',
          notificationChannelName: 'Workout tracking',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      settings = AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    } else {
      settings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      );
    }
    return Geolocator.getPositionStream(locationSettings: settings);
  }
}

enum ActivityGpsStatus {
  off,
  locating,
  ready,
  serviceDisabled,
  denied,
  deniedForever,
  timedOut,
  lowAccuracy,
  signalLost,
}

/// 准备阶段只预览位置；会话开始后才累计轨迹和距离。
class ActivityLocationController extends ChangeNotifier {
  ActivityLocationController({
    ActivityLocationSource? source,
    this.policy = const ActivityLocationPolicy(),
    DateTime Function()? now,
  }) : _source = source ?? const GeolocatorActivityLocationSource(),
       _now = now ?? DateTime.now {
    _processor = GpsTrackProcessor(policy: policy, now: _now);
  }

  final ActivityLocationSource _source;
  final ActivityLocationPolicy policy;
  final DateTime Function() _now;
  late final GpsTrackProcessor _processor;
  GpsTrackProcessor get diagnostics => _processor;
  Timer? _expiryTimer;
  StreamSubscription<Position>? _subscription;
  int _generation = 0;
  bool _disposed = false;
  bool _recording = false;
  DateTime? _recordingStartedAt;
  Position? get position => _processor.position;
  // 仅用于保留地图视野；过期坐标不能用于就绪判断、定位标记或轨迹累计。
  Position? get lastKnownPosition => _processor.lastKnownPosition;
  // Never feed weather coordinates into the GPS processor. The last preview
  // can keep a map centered after expiry, but is not a live location.
  Position? _preview;
  Timer? _retryTimer;
  int _retryCount = 0;
  bool _authorized = false;
  bool _hadFix = false;
  Position? get mapCenter => _preview ?? lastKnownPosition;
  Position? get freshPreview {
    final fix = _preview;
    return _authorized && fix != null && _validPreview(fix) ? fix : null;
  }

  // A fresh coarse fix may locate the user visually, never seed a route.
  // Keep stale coordinates for the basemap only after a timeout or loss.
  Position? get mapMarker => switch (status) {
    ActivityGpsStatus.lowAccuracy => freshPreview,
    ActivityGpsStatus.ready ||
    ActivityGpsStatus.locating => freshPreview == null ? null : position,
    _ => null,
  };

  double? get reportedAccuracy => freshPreview?.accuracy;

  void _clearPreview() {
    _authorized = false;
    _hadFix = false;
    _preview = null;
    _processor.lastKnownPosition = null;
  }

  /// Give the active GPS stream first chance to satisfy the weather request.
  /// Only a one-shot fallback may supply a map center, never a track point.
  Future<Position?> weatherPosition(
    Future<Position> Function() fallback,
  ) async {
    if (_disposed || status == ActivityGpsStatus.off) return null;
    final generation = _generation;
    bool active() =>
        !_disposed &&
        generation == _generation &&
        status != ActivityGpsStatus.denied &&
        status != ActivityGpsStatus.deniedForever &&
        status != ActivityGpsStatus.serviceDisabled;
    if (!active()) return null;
    if (freshPreview == null) {
      final pending = Completer<void>();
      void check() {
        if ((!active() || freshPreview != null) && !pending.isCompleted) {
          pending.complete();
        }
      }

      addListener(check);
      try {
        await pending.future.timeout(
          const Duration(seconds: 2),
          onTimeout: () {},
        );
      } finally {
        removeListener(check);
      }
    }
    if (!active() || !_authorized) return null;
    final current = freshPreview;
    if (current != null) return current;
    final fix = await fallback();
    if (!active() || !_authorized) return null;
    if (freshPreview != null) return freshPreview;
    if (!_validPreview(fix)) return null;
    _preview = fix;
    _update();
    return fix;
  }

  ActivityGpsStatus status = ActivityGpsStatus.off;
  List<List<Position>> get segments => _processor.segments;
  List<List<Position>> get displaySegments => _processor.displaySegments;
  List<Position> get route => _processor.route;
  double get distanceMeters => _processor.metrics.distanceMeters;
  double? get livePaceSecondsPerKm => _processor.metrics.livePaceSecondsPerKm;

  void _update() {
    if (!_disposed) notifyListeners();
  }

  bool _validPreview(Position value) {
    final age = _now().difference(value.timestamp);
    return value.latitude.isFinite &&
        value.longitude.isFinite &&
        value.latitude.abs() <= 90 &&
        value.longitude.abs() <= 180 &&
        value.accuracy.isFinite &&
        value.accuracy >= 0 &&
        value.accuracy <= 5000 &&
        age <= policy.maxAge &&
        age >= -policy.futureTolerance;
  }

  bool get hasFreshPosition =>
      status == ActivityGpsStatus.ready &&
      position != null &&
      _validPreview(position!) &&
      position!.accuracy <= policy.goodAccuracyMeters &&
      _processor.ready;

  void _invalidate(int generation, [Object? error]) {
    if (_disposed || generation != _generation) return;
    _expiryTimer?.cancel();
    _processor.loseSignal();
    if (error is PermissionDeniedException ||
        error is LocationServiceDisabledException ||
        error is MissingPluginException ||
        error is UnsupportedError) {
      _generation++;
      _retryTimer?.cancel();
      _clearPreview();
      status = error is PermissionDeniedException
          ? ActivityGpsStatus.denied
          : ActivityGpsStatus.serviceDisabled;
      unawaited(_cancelSubscription());
    } else {
      status = _hadFix
          ? ActivityGpsStatus.signalLost
          : ActivityGpsStatus.timedOut;
      // Keep listening during backoff. A new fix cancels the restart.
      if (_retryTimer?.isActive != true) {
        const delays = [3, 6, 12, 24, 30];
        final delay = delays[_retryCount];
        if (_retryCount < delays.length - 1) _retryCount++;
        _retryTimer = Timer(Duration(seconds: delay), () {
          if (!_disposed && generation == _generation) {
            unawaited(_enable(restart: true, automatic: true));
          }
        });
      }
    }
    _update();
  }

  void _setExpiry(Duration duration, int generation) {
    _expiryTimer?.cancel();
    _expiryTimer = Timer(
      duration.isNegative ? Duration.zero : duration,
      () => _invalidate(generation),
    );
  }

  Future<void> retry() => _enable(restart: true);

  Future<void> enable() => _enable(restart: false);

  Future<void> _enable({required bool restart, bool automatic = false}) async {
    if (_disposed) return;
    if (!restart &&
        _subscription != null &&
        (status == ActivityGpsStatus.locating ||
            status == ActivityGpsStatus.ready)) {
      return;
    }
    _expiryTimer?.cancel();
    _retryTimer?.cancel();
    if (!automatic) _retryCount = 0;
    _authorized = false;
    _processor.loseSignal();
    final generation = ++_generation;
    final oldSubscription = _subscription;
    _subscription = null;
    if (!automatic) status = ActivityGpsStatus.locating;
    _update();
    try {
      await oldSubscription?.cancel();
      if (_disposed || generation != _generation) return;
      if (!await _source.serviceEnabled()) {
        if (generation == _generation && !_disposed) {
          _clearPreview();
          status = ActivityGpsStatus.serviceDisabled;
          _update();
        }
        return;
      }
      var permission = await _source.checkPermission();
      if (generation != _generation || _disposed) return;
      if (!automatic &&
          (permission == LocationPermission.denied ||
              (kIsWeb && permission == LocationPermission.unableToDetermine))) {
        permission = await _source.requestPermission();
      }
      if (generation != _generation || _disposed) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        _clearPreview();
        status = permission == LocationPermission.deniedForever
            ? ActivityGpsStatus.deniedForever
            : ActivityGpsStatus.denied;
        _update();
        return;
      }
      _authorized = true;
      _setExpiry(policy.acquisitionTimeout, generation);
      _subscription = _source.positions().listen(
        (position) {
          if (!_disposed && generation == _generation) _onPosition(position);
        },
        onError: (Object error) {
          if (!_disposed && generation == _generation) {
            _invalidate(generation, error);
          }
        },
        onDone: () => _invalidate(generation),
      );
    } catch (error) {
      if (!_disposed && generation == _generation) {
        _invalidate(generation, error);
      }
    }
  }

  void _onPosition(Position value) {
    final previousStatus = status;
    final rejectedBefore = _processor.rejectedCount;
    final wasStationary = _processor.stationaryDetector.isStationary;
    final previousSpeed = _processor.metrics.speedMetersPerSecond;
    final changed = _processor.ingest(
      value,
      recording: _recording,
      requireReady: true,
      startedAt: _recordingStartedAt,
    );
    if (_processor.rejectedCount != rejectedBefore) {
      if (_processor.lastRejection == 'poor_accuracy') {
        if (_validPreview(value)) _preview = value;
        _hadFix = true;
        _retryTimer?.cancel();
        status = ActivityGpsStatus.lowAccuracy;
        _setExpiry(
          policy.maxAge - _now().difference(value.timestamp),
          _generation,
        );
      }
      _update();
      return;
    }
    if (_processor.position == null) return;
    _retryTimer?.cancel();
    _retryCount = 0;
    _hadFix = true;
    _preview = value;
    status = _processor.ready
        ? ActivityGpsStatus.ready
        : ActivityGpsStatus.locating;
    if (kDebugMode && status != previousStatus) {
      debugPrint('GPS status: $status');
    }
    _setExpiry(policy.maxAge - _now().difference(value.timestamp), _generation);
    if (changed ||
        status != previousStatus ||
        wasStationary != _processor.stationaryDetector.isStationary ||
        previousSpeed != _processor.metrics.speedMetersPerSecond) {
      _update();
    }
  }

  void startRecording() {
    _processor.clear();
    _recording = true;
    // Use this controller's own (injectable) clock so GPS timestamps and the
    // recording start share one timeline in both tests and production. A
    // pre-session fix cannot enter the route; wait for the first update.
    _recordingStartedAt = _now();
    _update();
  }

  void clearRecording() {
    _recording = false;
    _recordingStartedAt = null;
    _processor.clear();
    _update();
  }

  /// Restores the last durable route points after an interrupted session.
  /// Recording remains paused until the user explicitly resumes the workout.
  void restoreRecording(Object? rawSegments, Object? rawDistanceMeters) {
    final restoredSegments = <List<Position>>[];
    _recording = false;
    _processor.beginSegment();
    if (rawSegments is List) {
      for (final rawSegment in rawSegments) {
        if (rawSegment is! List) continue;
        final segment = <Position>[];
        for (final rawPoint in rawSegment) {
          if (rawPoint is! Map) continue;
          final latitude = rawPoint['latitude'];
          final longitude = rawPoint['longitude'];
          final timestamp = DateTime.tryParse('${rawPoint['timestamp'] ?? ''}');
          if (latitude is! num ||
              longitude is! num ||
              timestamp == null ||
              !latitude.isFinite ||
              !longitude.isFinite ||
              latitude < -90 ||
              latitude > 90 ||
              longitude < -180 ||
              longitude > 180) {
            continue;
          }
          final accuracy = rawPoint['accuracyMeters'];
          final altitude = rawPoint['altitudeMeters'];
          final speed = rawPoint['speedMetersPerSecond'];
          segment.add(
            Position(
              latitude: latitude.toDouble(),
              longitude: longitude.toDouble(),
              timestamp: timestamp,
              accuracy: accuracy is num ? accuracy.toDouble() : 0,
              altitude: altitude is num ? altitude.toDouble() : 0,
              altitudeAccuracy: 0,
              heading: 0,
              headingAccuracy: 0,
              speed: speed is num ? speed.toDouble() : 0,
              speedAccuracy: 0,
            ),
          );
        }
        if (segment.isNotEmpty) restoredSegments.add(segment);
      }
    }
    _processor.restore(
      restoredSegments,
      rawDistanceMeters is num &&
              rawDistanceMeters.isFinite &&
              rawDistanceMeters >= 0
          ? rawDistanceMeters.toDouble()
          : 0,
    );
    _update();
  }

  void pauseRecording() {
    _recording = false;
    _recordingStartedAt = null;
    _processor.beginSegment();
  }

  void resumeRecording({DateTime? resumedAt}) {
    _recording = true;
    _recordingStartedAt = resumedAt ?? _now();
    _processor.beginSegment();
  }

  Future<void> disable() async {
    ++_generation;
    _expiryTimer?.cancel();
    _recording = false;
    _recordingStartedAt = null;
    _retryTimer?.cancel();
    _clearPreview();
    _processor.loseSignal();
    status = ActivityGpsStatus.off;
    _update();
    await _cancelSubscription();
  }

  Future<void> _cancelSubscription() async {
    final subscription = _subscription;
    _subscription = null;
    try {
      await subscription?.cancel();
    } catch (error) {
      // The generation is already invalid. A platform teardown failure must
      // not prevent starting a session without location access.
      if (kDebugMode) {
        debugPrint('GPS cancellation failed: ${error.runtimeType}');
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _expiryTimer?.cancel();
    ++_generation;
    _retryTimer?.cancel();
    unawaited(_cancelSubscription());
    super.dispose();
  }
}
