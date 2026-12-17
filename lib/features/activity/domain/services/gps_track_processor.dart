import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// All thresholds are in metres or seconds. GPS acquisition remains independent
/// of recording, so a stationary user can still establish a reliable fix.
class ActivityLocationPolicy {
  const ActivityLocationPolicy({
    this.maxAge = const Duration(seconds: 12),
    this.acquisitionTimeout = const Duration(seconds: 25),
    this.futureTolerance = const Duration(seconds: 5),
    this.signalGap = const Duration(seconds: 15),
    this.maxAccuracyMeters = 50,
    this.excellentAccuracyMeters = 10,
    this.goodAccuracyMeters = 20,
    this.fairAccuracyMeters = 30,
    this.minDistanceMeters = 3,
    this.maxSpeedMetersPerSecond = 12,
    this.outlierAccuracyAllowanceMeters = 20,
    this.stationarySpeedMetersPerSecond = 1,
    this.stationaryConfirmationSamples = 2,
    this.renderToleranceMeters = 2,
    this.readySampleCount = 3,
    this.recoverySampleCount = 3,
  });

  factory ActivityLocationPolicy.forActivityId(String id) {
    if (const {'caminhada', 'trilha'}.contains(id)) {
      return const ActivityLocationPolicy(maxSpeedMetersPerSecond: 4);
    }
    if (const {'ciclismo', 'mountain-bike'}.contains(id)) {
      return const ActivityLocationPolicy(maxSpeedMetersPerSecond: 25);
    }
    return const ActivityLocationPolicy();
  }

  final Duration maxAge, acquisitionTimeout, futureTolerance, signalGap;
  final double maxAccuracyMeters, excellentAccuracyMeters, goodAccuracyMeters;
  final double fairAccuracyMeters, minDistanceMeters;
  final double maxSpeedMetersPerSecond, outlierAccuracyAllowanceMeters;
  final double stationarySpeedMetersPerSecond, renderToleranceMeters;
  final int readySampleCount, recoverySampleCount;
  final int stationaryConfirmationSamples;
}

enum GpsAccuracyGrade { excellent, good, fair, poor, rejected }

class GpsAccuracyFilter {
  const GpsAccuracyFilter(this.policy);
  final ActivityLocationPolicy policy;

  GpsAccuracyGrade grade(double accuracy) {
    if (!accuracy.isFinite ||
        accuracy < 0 ||
        accuracy > policy.maxAccuracyMeters) {
      return GpsAccuracyGrade.rejected;
    }
    if (accuracy <= policy.excellentAccuracyMeters) {
      return GpsAccuracyGrade.excellent;
    }
    if (accuracy <= policy.goodAccuracyMeters) return GpsAccuracyGrade.good;
    if (accuracy <= policy.fairAccuracyMeters) return GpsAccuracyGrade.fair;
    return GpsAccuracyGrade.poor;
  }
}

class GpsOutlierFilter {
  const GpsOutlierFilter(this.policy);
  final ActivityLocationPolicy policy;

  bool isOutlier(Position previous, Position next) {
    final seconds =
        next.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
    if (seconds <= 0) return true;
    final metres = Geolocator.distanceBetween(
      previous.latitude,
      previous.longitude,
      next.latitude,
      next.longitude,
    );
    // Accuracy is an uncertainty allowance, not extra distance to count.
    final allowance = math.min(
      previous.accuracy + next.accuracy,
      policy.outlierAccuracyAllowanceMeters,
    );
    return metres > policy.maxSpeedMetersPerSecond * seconds + allowance;
  }
}

/// Two independent scalar Kalman filters in a local tangent plane. Measurement
/// variance comes from horizontal accuracy; elapsed time controls process noise.
class AdaptiveKalmanFilter {
  double? _originLat, _originLon, _east, _north;
  double _velocityEast = 0, _velocityNorth = 0;
  double _variance = 0;
  DateTime? _time;

  void reset() {
    _originLat = _originLon = _east = _north = null;
    _variance = 0;
    _time = null;
    _velocityEast = _velocityNorth = 0;
  }

  Position update(Position sample) {
    if (_originLat == null) {
      _originLat = sample.latitude;
      _originLon = sample.longitude;
      _east = _north = 0;
      _variance = math.max(4, sample.accuracy * sample.accuracy);
      _time = sample.timestamp;
      return sample;
    }
    const radius = 6371000.0;
    final cosLatitude = math
        .cos(_originLat! * math.pi / 180)
        .abs()
        .clamp(.01, 1.0);
    final longitudeDelta = (sample.longitude - _originLon! + 540) % 360 - 180;
    final measuredEast = longitudeDelta * math.pi / 180 * radius * cosLatitude;
    final measuredNorth =
        (sample.latitude - _originLat!) * math.pi / 180 * radius;
    final dt = (sample.timestamp.difference(_time!).inMilliseconds / 1000)
        .clamp(.1, 30.0);
    final innovation = math.sqrt(
      math.pow(measuredEast - _east!, 2) + math.pow(measuredNorth - _north!, 2),
    );
    // Let genuine movement and turns through quickly; quiet fixes smooth more.
    // Raw innovation contains measurement noise. Feeding it directly into
    // process noise makes a noisy fix look like fast movement and inflates the
    // filtered route length. Prefer platform speed when available.
    final motion = sample.speed.isFinite && sample.speed >= 0
        ? sample.speed
        : math.max(0.0, (innovation - sample.accuracy) / dt);
    _variance += math.pow((.3 + motion * .25) * dt, 2);
    final measurementVariance = math.pow(math.max(sample.accuracy, 3), 2);
    final gain = (_variance / (_variance + measurementVariance)).clamp(
      .08,
      .95,
    );
    final oldEast = _east!, oldNorth = _north!;
    _east = _east! + gain * (measuredEast - _east!);
    _north = _north! + gain * (measuredNorth - _north!);
    _velocityEast = .25 * ((_east! - oldEast) / dt) + .75 * _velocityEast;
    _velocityNorth = .25 * ((_north! - oldNorth) / dt) + .75 * _velocityNorth;
    _variance = (1 - gain) * _variance;
    _time = sample.timestamp;
    return _copyPosition(
      sample,
      latitude:
          _originLat! + (_north! + _velocityNorth * 2) / radius * 180 / math.pi,
      longitude:
          (_originLon! +
                  (_east! + _velocityEast * 2) /
                      (radius * cosLatitude) *
                      180 /
                      math.pi +
                  540) %
              360 -
          180,
    );
  }
}

class StationaryDetector {
  StationaryDetector(this.policy);
  final ActivityLocationPolicy policy;
  Position? _candidate;
  int _confirmations = 0;
  bool isStationary = false;

  void reset() {
    _candidate = null;
    _confirmations = 0;
    isStationary = false;
  }

  bool shouldHold(Position anchor, Position sample) {
    final displacement = Geolocator.distanceBetween(
      anchor.latitude,
      anchor.longitude,
      sample.latitude,
      sample.longitude,
    );
    final speed = sample.speed.isFinite ? sample.speed : 0.0;
    final uncertainty = math.max(
      policy.minDistanceMeters * 1.5,
      math.min(math.max(anchor.accuracy, sample.accuracy) * 1.5, 30),
    );
    if (speed >= math.max(2, policy.stationarySpeedMetersPerSecond * 2) &&
        displacement >= policy.minDistanceMeters) {
      reset();
      return false;
    }
    if (displacement < uncertainty) {
      _candidate = null;
      _confirmations = 0;
      isStationary = true;
      return true;
    }
    final candidate = _candidate;
    if (candidate == null ||
        Geolocator.distanceBetween(
              candidate.latitude,
              candidate.longitude,
              sample.latitude,
              sample.longitude,
            ) >
            uncertainty) {
      _candidate = sample;
      _confirmations = 1;
      isStationary = true;
      return true;
    }
    if (++_confirmations < policy.stationaryConfirmationSamples) return true;
    reset();
    return false;
  }
}

class ActivityMetricsCalculator {
  double distanceMeters = 0;
  double speedMetersPerSecond = 0;

  void reset() {
    distanceMeters = 0;
    speedMetersPerSecond = 0;
  }

  void add(Position previous, Position current) {
    final seconds =
        current.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
    if (seconds <= 0) return;
    final step = Geolocator.distanceBetween(
      previous.latitude,
      previous.longitude,
      current.latitude,
      current.longitude,
    );
    distanceMeters += step;
    final instantaneous = step / seconds;
    speedMetersPerSecond = speedMetersPerSecond == 0
        ? instantaneous
        : .3 * instantaneous + .7 * speedMetersPerSecond;
  }

  double? get livePaceSecondsPerKm =>
      speedMetersPerSecond >= .5 ? 1000 / speedMetersPerSecond : null;
}

class GpsTrackProcessor {
  GpsTrackProcessor({required this.policy, required this.now})
    : accuracyFilter = GpsAccuracyFilter(policy),
      outlierFilter = GpsOutlierFilter(policy),
      stationaryDetector = StationaryDetector(policy);

  final ActivityLocationPolicy policy;
  final DateTime Function() now;
  final GpsAccuracyFilter accuracyFilter;
  final GpsOutlierFilter outlierFilter;
  final StationaryDetector stationaryDetector;
  final AdaptiveKalmanFilter kalmanFilter = AdaptiveKalmanFilter();
  final ActivityMetricsCalculator metrics = ActivityMetricsCalculator();
  final List<List<Position>> _segments = [];
  // Presentation-only simplification. The full filtered route remains intact
  // for distance, splits, persistence and export.
  final List<List<Position>> _displaySegments = [];
  List<List<Position>> get segments => _segments
      .map((segment) => List<Position>.unmodifiable(segment))
      .toList(growable: false);
  List<Position> get route =>
      _segments.expand((segment) => segment).toList(growable: false);
  List<List<Position>> get displaySegments => _displaySegments;
  int get recordedCount =>
      _segments.fold(0, (count, segment) => count + segment.length);
  Position? position;
  Position? lastKnownPosition;
  Position? _lastRaw, _lastGood, _outlierCandidate;
  int _qualityCount = 0, _outlierCount = 0;
  bool _newSegment = true;
  int rawCount = 0, validCount = 0, rejectedCount = 0;
  int stationarySuppressedCount = 0, shortStepSuppressedCount = 0;
  int get filteredCount =>
      rejectedCount + stationarySuppressedCount + shortStepSuppressedCount;
  final List<Position> _recentRawDebug = [];
  List<Position> get recentRawDebug =>
      kDebugMode ? List<Position>.unmodifiable(_recentRawDebug) : const [];
  double? lastRawAccuracyMeters, lastRawSpeedMetersPerSecond;
  DateTime? _lastDiagnosticAt;
  String? lastRejection;
  double lastStepMeters = 0, lastDeltaSeconds = 0;
  bool get ready => _qualityCount >= policy.readySampleCount;

  void beginSegment() {
    _newSegment = true;
    _lastGood = null;
    _outlierCandidate = null;
    _outlierCount = 0;
    stationaryDetector.reset();
    kalmanFilter.reset();
    metrics.speedMetersPerSecond = 0;
  }

  void clear() {
    _segments.clear();
    _displaySegments.clear();
    metrics.reset();
    beginSegment();
  }

  void loseSignal() {
    position = null;
    _qualityCount = 0;
    beginSegment();
  }

  void restore(List<List<Position>> segments, double distance) {
    clear();
    _segments.addAll(segments);
    for (final segment in segments) {
      _displaySegments.add([]);
      for (final point in segment) {
        _appendDisplay(point);
      }
    }
    metrics.distanceMeters = distance;
    lastKnownPosition = route.isEmpty ? null : route.last;
    position = null;
  }

  bool ingest(
    Position sample, {
    required bool recording,
    bool requireReady = false,
    DateTime? startedAt,
  }) {
    rawCount++;
    lastRawAccuracyMeters = sample.accuracy;
    lastRawSpeedMetersPerSecond = sample.speed;
    if (kDebugMode) {
      _recentRawDebug.add(sample);
      if (_recentRawDebug.length > 128) _recentRawDebug.removeAt(0);
    }
    String? reason;
    final age = now().difference(sample.timestamp);
    // A delayed pre-start/pause sample must not seed the new filter or
    // become the outlier reference for the first post-resume position.
    if (recording &&
        startedAt != null &&
        sample.timestamp.isBefore(startedAt)) {
      reason = 'before_active_segment';
    } else if (!sample.latitude.isFinite ||
        !sample.longitude.isFinite ||
        sample.latitude.abs() > 90 ||
        sample.longitude.abs() > 180) {
      reason = 'invalid_coordinates';
    } else if (age > policy.maxAge || age < -policy.futureTolerance) {
      reason = 'stale_timestamp';
    } else if (_lastRaw != null &&
        !sample.timestamp.isAfter(_lastRaw!.timestamp)) {
      reason = 'duplicate_or_out_of_order';
    } else if (!sample.accuracy.isFinite || sample.accuracy < 0) {
      reason = 'invalid_accuracy';
    } else if (accuracyFilter.grade(sample.accuracy) ==
            GpsAccuracyGrade.rejected ||
        sample.accuracy > policy.goodAccuracyMeters) {
      _lastRaw = sample;
      loseSignal();
      reason = 'poor_accuracy';
    } else if (!sample.speed.isFinite ||
        sample.speed < -1 ||
        sample.speed > policy.maxSpeedMetersPerSecond * 2) {
      reason = 'invalid_speed';
    }
    if (reason != null) {
      _reject(reason, sample);
      return false;
    }
    final previousRaw = _lastRaw;
    _lastRaw = sample;
    if (previousRaw != null &&
        (sample.timestamp.difference(previousRaw.timestamp) >
                policy.signalGap ||
            sample.timestamp.difference(previousRaw.timestamp) >
                policy.maxAge)) {
      loseSignal();
    }
    final previousGood = _lastGood;
    if (previousGood != null && outlierFilter.isOutlier(previousGood, sample)) {
      lastDeltaSeconds =
          sample.timestamp.difference(previousGood.timestamp).inMilliseconds /
          1000;
      lastStepMeters = Geolocator.distanceBetween(
        previousGood.latitude,
        previousGood.longitude,
        sample.latitude,
        sample.longitude,
      );
      final candidate = _outlierCandidate;
      _outlierCount =
          candidate != null && !outlierFilter.isOutlier(candidate, sample)
          ? _outlierCount + 1
          : 1;
      _outlierCandidate = sample;
      if (_outlierCount < policy.recoverySampleCount) {
        _reject('implausible_jump', sample);
        return false;
      }
      // Consecutive coherent fixes at a new location: reacquire without a line.
      beginSegment();
      _qualityCount = 0;
    } else {
      _outlierCandidate = null;
      _outlierCount = 0;
    }
    _lastGood = sample;
    _qualityCount = math.min(policy.readySampleCount, _qualityCount + 1);
    final filtered = kalmanFilter.update(sample);
    validCount++;
    lastKnownPosition = filtered;
    final previous = _segments.isNotEmpty && _segments.last.isNotEmpty
        ? _segments.last.last
        : null;
    if (recording && (!requireReady || ready)) {
      if (_newSegment) {
        _segments.add([filtered]);
        _displaySegments.add([]);
        _appendDisplay(filtered);
        _newSegment = false;
        position = filtered;
        _logAccepted(sample, 'segment_start');
        return true;
      }
      if (previous != null) {
        lastDeltaSeconds =
            sample.timestamp.difference(previous.timestamp).inMilliseconds /
            1000;
        lastStepMeters = Geolocator.distanceBetween(
          previous.latitude,
          previous.longitude,
          filtered.latitude,
          filtered.longitude,
        );
        if (stationaryDetector.shouldHold(previous, sample)) {
          stationarySuppressedCount++;
          metrics.speedMetersPerSecond = 0;
          position = previous;
          _logAccepted(sample, 'stationary_hold');
          return false;
        }
        final minStep = math.max(
          policy.minDistanceMeters,
          math.min(sample.accuracy * .35, policy.minDistanceMeters * 2),
        );
        if (lastStepMeters >= minStep && lastDeltaSeconds > 0) {
          metrics.add(previous, filtered);
          _segments.last.add(filtered);
          _appendDisplay(filtered);
          position = filtered;
          _logAccepted(sample, 'recorded');
          return true;
        }
        shortStepSuppressedCount++;
      }
      position = previous ?? filtered;
      _logAccepted(sample, 'short_step');
      return false;
    }
    position = filtered;
    _logAccepted(sample, 'preview');
    return true;
  }

  void _logAccepted(Position sample, String outcome) {
    if (!kDebugMode ||
        (_lastDiagnosticAt != null &&
            sample.timestamp.difference(_lastDiagnosticAt!) <
                const Duration(seconds: 5))) {
      return;
    }
    _lastDiagnosticAt = sample.timestamp;
    debugPrint(
      'GPS $outcome: accuracy=${sample.accuracy.toStringAsFixed(1)}m '
      'gpsSpeed=${sample.speed.toStringAsFixed(1)}m/s '
      'trackSpeed=${metrics.speedMetersPerSecond.toStringAsFixed(1)}m/s '
      'step=${lastStepMeters.toStringAsFixed(1)}m '
      'dt=${lastDeltaSeconds.toStringAsFixed(1)}s '
      'raw=$rawCount valid=$validCount filtered=$filteredCount '
      'stationary=${stationaryDetector.isStationary} ready=$ready',
    );
  }

  void _reject(String reason, Position sample) {
    rejectedCount++;
    lastRejection = reason;
    if (kDebugMode) {
      debugPrint(
        'GPS filtered: $reason; accuracy=${sample.accuracy.toStringAsFixed(1)}m '
        'speed=${sample.speed.toStringAsFixed(1)}m/s '
        'step=${lastStepMeters.toStringAsFixed(1)}m dt=${lastDeltaSeconds.toStringAsFixed(1)}s '
        'raw=$rawCount recorded=$recordedCount rejected=$rejectedCount',
      );
    }
  }

  void _appendDisplay(Position point) {
    final display = _displaySegments.last;
    display.add(point);
    if (display.length < 3) return;
    final first = display[display.length - 3];
    final middle = display[display.length - 2];
    const metresPerDegree = 111195.0;
    final cosLat = math.cos(middle.latitude * math.pi / 180);
    final x1 = (first.longitude - middle.longitude) * metresPerDegree * cosLat;
    final y1 = (first.latitude - middle.latitude) * metresPerDegree;
    final x2 = (point.longitude - middle.longitude) * metresPerDegree * cosLat;
    final y2 = (point.latitude - middle.latitude) * metresPerDegree;
    final dx = x2 - x1;
    final dy = y2 - y1;
    final length2 = dx * dx + dy * dy;
    if (length2 == 0) return;
    final t = ((-x1 * dx - y1 * dy) / length2).clamp(0.0, 1.0);
    final offsetX = x1 + t * dx;
    final offsetY = y1 + t * dy;
    if (math.sqrt(offsetX * offsetX + offsetY * offsetY) <=
        policy.renderToleranceMeters) {
      display.removeAt(display.length - 2);
    }
  }
}

Position _copyPosition(
  Position value, {
  required double latitude,
  required double longitude,
}) => Position(
  latitude: latitude,
  longitude: longitude,
  timestamp: value.timestamp,
  accuracy: value.accuracy,
  altitude: value.altitude,
  altitudeAccuracy: value.altitudeAccuracy,
  heading: value.heading,
  headingAccuracy: value.headingAccuracy,
  speed: value.speed,
  speedAccuracy: value.speedAccuracy,
  floor: value.floor,
  isMocked: value.isMocked,
);
