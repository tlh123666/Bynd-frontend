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
  Stream<Position> positions() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      // 静止时也需要位置更新，以判断定位是否仍然有效。
      distanceFilter: 0,
    ),
  );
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
    if (_recording) {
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
    // 只以仍然有效的实测位置作为起点。
    if (hasFreshPosition) {
      _segments.add([position!]);
      _newSegment = false;
    }
    _update();
  }

  void clearRecording() {
    _recording = false;
    _newSegment = true;
    _segments.clear();
    distanceMeters = 0;
    _update();
  }

  void pauseRecording() {
    _recording = false;
    _newSegment = true;
  }

  void resumeRecording() {
    _recording = true;
  }

  Future<void> disable() async {
    ++_generation;
    _expiryTimer?.cancel();
    _recording = false;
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
