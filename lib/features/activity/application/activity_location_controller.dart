import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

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
      Geolocator.requestPermission();
  @override
  Stream<Position> positions() {
    final LocationSettings settings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.high,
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
        accuracy: LocationAccuracy.high,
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

/// 定位采样、有效期和距离过滤的统一配置。
class ActivityLocationPolicy {
  const ActivityLocationPolicy({
    this.maxAge = const Duration(seconds: 20),
    this.acquisitionTimeout = const Duration(seconds: 25),
    this.futureTolerance = const Duration(seconds: 5),
    this.maxAccuracyMeters = 100,
    this.minDistanceMeters = 3,
    this.maxSpeedMetersPerSecond = 60,
  });
  final Duration maxAge;
  final Duration acquisitionTimeout;
  final Duration futureTolerance;
  final double maxAccuracyMeters;
  final double minDistanceMeters;
  final double maxSpeedMetersPerSecond;
}

enum ActivityGpsStatus {
  off,
  locating,
  ready,
  serviceDisabled,
  denied,
  deniedForever,
  unavailable,
}

/// 准备阶段只预览位置；会话开始后才累计轨迹和距离。
class ActivityLocationController extends ChangeNotifier {
  ActivityLocationController({
    ActivityLocationSource? source,
    this.policy = const ActivityLocationPolicy(),
    DateTime Function()? now,
  }) : _source = source ?? const GeolocatorActivityLocationSource(),
       _now = now ?? DateTime.now;

  final ActivityLocationSource _source;
  final ActivityLocationPolicy policy;
  final DateTime Function() _now;
  Timer? _expiryTimer;
  StreamSubscription<Position>? _subscription;
  int _generation = 0;
  bool _disposed = false;
  bool _recording = false;
  DateTime? _recordingStartedAt;
  Position? position;
  // 仅用于保留地图视野；过期坐标不能用于就绪判断、定位标记或轨迹累计。
  Position? _lastKnownPosition;
  Position? get lastKnownPosition => _lastKnownPosition;
  ActivityGpsStatus status = ActivityGpsStatus.off;
  final List<List<Position>> _segments = [];
  List<List<Position>> get segments => _segments
      .map((s) => List<Position>.unmodifiable(s))
      .toList(growable: false);
  List<Position> get route =>
      _segments.expand((s) => s).toList(growable: false);
  bool _newSegment = true;
  double distanceMeters = 0;

  void _update() {
    if (!_disposed) notifyListeners();
  }

  bool _valid(Position value) {
    final age = _now().difference(value.timestamp);
    return value.latitude.isFinite &&
        value.longitude.isFinite &&
        value.latitude.abs() <= 90 &&
        value.longitude.abs() <= 180 &&
        value.accuracy.isFinite &&
        value.accuracy >= 0 &&
        value.accuracy <= policy.maxAccuracyMeters &&
        age <= policy.maxAge &&
        age >= -policy.futureTolerance;
  }

  bool get hasFreshPosition =>
      status == ActivityGpsStatus.ready &&
      position != null &&
      _valid(position!);

  void _invalidate(int generation) {
    if (_disposed || generation != _generation) return;
    _expiryTimer?.cancel();
    position = null;
    status = ActivityGpsStatus.unavailable;
    _newSegment = true;
    _update();
  }

  void _setExpiry(Duration duration, int generation) {
    _expiryTimer?.cancel();
    _expiryTimer = Timer(
      duration.isNegative ? Duration.zero : duration,
      () => _invalidate(generation),
    );
  }

  Future<void> enable() async {
    _expiryTimer?.cancel();
    position = null;
    final generation = ++_generation;
    final oldSubscription = _subscription;
    _subscription = null;
    await oldSubscription?.cancel();
    if (_disposed || generation != _generation) return;
    status = ActivityGpsStatus.locating;
    _update();
    try {
      if (!await _source.serviceEnabled()) {
        if (generation == _generation && !_disposed) {
          status = ActivityGpsStatus.serviceDisabled;
          _update();
        }
        return;
      }
      var permission = await _source.checkPermission();
      if (generation != _generation || _disposed) return;
      if (permission == LocationPermission.denied) {
        permission = await _source.requestPermission();
      }
      if (generation != _generation || _disposed) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        status = permission == LocationPermission.deniedForever
            ? ActivityGpsStatus.deniedForever
            : ActivityGpsStatus.denied;
        _update();
        return;
      }
      _setExpiry(policy.acquisitionTimeout, generation);
      _subscription = _source.positions().listen(
        (position) {
          if (!_disposed && generation == _generation) _onPosition(position);
        },
        onError: (Object error) {
          if (!_disposed && generation == _generation) {
            _invalidate(generation);
          }
        },
        onDone: () => _invalidate(generation),
      );
    } catch (_) {
      if (!_disposed && generation == _generation) {
        _invalidate(generation);
      }
    }
  }

  void _onPosition(Position value) {
    if (!_valid(value)) return;
    // 忽略乱序样本，防止旧位置覆盖新的当前位置。
    if (position != null && value.timestamp.isBefore(position!.timestamp)) {
      return;
    }
    _setExpiry(policy.maxAge - _now().difference(value.timestamp), _generation);
    position = value;
    _lastKnownPosition = value;
    status = ActivityGpsStatus.ready;
    if (_recording &&
        !value.timestamp.isBefore(_recordingStartedAt ?? value.timestamp)) {
      if (_newSegment) {
        _segments.add([value]);
        _newSegment = false;
      } else {
        final previous = _segments.last.last;
        final seconds =
            value.timestamp.difference(previous.timestamp).inMilliseconds /
            1000;
        final distance = Geolocator.distanceBetween(
          previous.latitude,
          previous.longitude,
          value.latitude,
          value.longitude,
        );
        // 过滤倒序位置和不合理跳点，避免定位漂移造成距离突增。
        if (seconds > 0 &&
            distance / seconds <= policy.maxSpeedMetersPerSecond &&
            distance >= policy.minDistanceMeters) {
          distanceMeters += distance;
          _segments.last.add(value);
        }
      }
    }
    _update();
  }

  void startRecording() {
    _segments.clear();
    _newSegment = true;
    distanceMeters = 0;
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
    _newSegment = true;
    _segments.clear();
    distanceMeters = 0;
    _update();
  }

  /// Restores the last durable route points after an interrupted session.
  /// Recording remains paused until the user explicitly resumes the workout.
  void restoreRecording(Object? rawSegments, Object? rawDistanceMeters) {
    _segments.clear();
    _recording = false;
    _newSegment = true;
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
        if (segment.isNotEmpty) _segments.add(segment);
      }
    }
    final points = route;
    position = points.isEmpty ? null : points.last;
    _lastKnownPosition = position;
    distanceMeters =
        rawDistanceMeters is num &&
            rawDistanceMeters.isFinite &&
            rawDistanceMeters >= 0
        ? rawDistanceMeters.toDouble()
        : 0;
    _update();
  }

  void pauseRecording() {
    _recording = false;
    _recordingStartedAt = null;
    _newSegment = true;
  }

  void resumeRecording({DateTime? resumedAt}) {
    _recording = true;
    _recordingStartedAt = resumedAt ?? _now();
    _newSegment = true;
  }

  Future<void> disable() async {
    ++_generation;
    _expiryTimer?.cancel();
    _recording = false;
    _recordingStartedAt = null;
    _newSegment = true;
    position = null;
    _lastKnownPosition = null;
    status = ActivityGpsStatus.off;
    _update();
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }

  @override
  void dispose() {
    _disposed = true;
    _expiryTimer?.cancel();
    ++_generation;
    _subscription?.cancel();
    super.dispose();
  }
}
