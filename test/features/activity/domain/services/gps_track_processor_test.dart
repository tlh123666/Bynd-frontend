import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:new_jcvital/features/activity/domain/services/gps_track_processor.dart';

final _epoch = DateTime.utc(2026);

Position fix(
  double east,
  double north,
  int second, {
  double accuracy = 4,
  double speed = 0,
}) => Position(
  latitude: north / 111195,
  longitude: east / 111195,
  timestamp: _epoch.add(Duration(seconds: second)),
  accuracy: accuracy,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: speed,
  speedAccuracy: 0,
);

void main() {
  late DateTime now;
  late GpsTrackProcessor gps;

  void feed(Position sample, {bool recording = true}) {
    now = sample.timestamp;
    gps.ingest(sample, recording: recording, startedAt: _epoch);
  }

  setUp(() {
    now = _epoch;
    gps = GpsTrackProcessor(
      policy: const ActivityLocationPolicy(),
      now: () => now,
    );
  });

  test(
    'three good fixes establish readiness; stale, duplicate and poor fixes do not',
    () {
      feed(fix(0, 0, 0), recording: false);
      expect(gps.ready, false);
      feed(fix(1, 0, 1), recording: false);
      expect(gps.ready, false);
      feed(fix(1, 0, 1), recording: false);
      expect(gps.lastRejection, 'duplicate_or_out_of_order');
      feed(fix(1, 0, 2, accuracy: 80), recording: false);
      expect(gps.lastRejection, 'poor_accuracy');
      expect(gps.ready, false);
      feed(fix(2, 0, 3), recording: false);
      expect(gps.ready, true);
      now = _epoch.add(const Duration(seconds: 40));
      gps.ingest(fix(3, 0, 4), recording: false);
      expect(gps.lastRejection, 'stale_timestamp');
    },
  );

  test('approximate consent accepts 80m but keeps freshness and 100m limit', () {
    feed(fix(0, 0, 0, accuracy: 80), recording: false);
    expect(gps.position, isNull);
    gps.acceptApproximateWebLocation = true;
    for (var i = 1; i <= 3; i++) {
      feed(fix(0, 0, i, accuracy: 80), recording: false);
    }
    expect(gps.ready, isTrue);
    expect(gps.lastKnownPosition!.accuracy, 80);
    feed(fix(0, 0, 4, accuracy: 101), recording: false);
    expect(gps.lastRejection, 'poor_accuracy');
    now = _epoch.add(const Duration(seconds: 60));
    gps.ingest(fix(0, 0, 5, accuracy: 80), recording: false);
    expect(gps.lastRejection, 'stale_timestamp');
  });

  test('five minutes stationary jitter adds no false mileage', () {
    feed(fix(0, 0, 0));
    for (var i = 1; i <= 300; i++) {
      feed(fix((i % 7 - 3) * .7, (i % 5 - 2) * .8, i));
    }
    expect(gps.metrics.distanceMeters, lessThan(2));
    expect(gps.route.length, 1);
    expect(gps.stationaryDetector.isStationary, true);
    expect(gps.stationarySuppressedCount, greaterThan(290));
    expect(gps.metrics.livePaceSecondsPerKm, isNull);
  });

  test(
    'straight movement and real turns are retained without excessive smoothing',
    () {
      feed(fix(0, 0, 0, speed: 4));
      for (var i = 1; i <= 10; i++) {
        feed(fix(i * 4, 0, i, speed: 4));
      }
      for (var i = 11; i <= 20; i++) {
        feed(fix(40, (i - 10) * 4, i, speed: 4));
      }
      for (var i = 21; i <= 30; i++) {
        feed(fix(40 - (i - 20) * 4, 40, i, speed: 4));
      }
      expect(gps.route.length, greaterThan(20));
      expect(gps.displaySegments.single.length, lessThan(gps.route.length));
      expect(gps.metrics.distanceMeters, inInclusiveRange(90, 125));
      expect(gps.route.any((p) => p.latitude > 30 / 111195), true);
      expect(gps.metrics.livePaceSecondsPerKm, isNotNull);
    },
  );

  test('100m jump is excluded from route, distance and pace', () {
    feed(fix(0, 0, 0, speed: 4));
    for (var i = 1; i <= 5; i++) {
      feed(fix(i * 4, 0, i, speed: 4));
    }
    final before = gps.metrics.distanceMeters;
    feed(fix(120, 0, 6, speed: 4));
    expect(gps.lastRejection, 'implausible_jump');
    expect(gps.metrics.distanceMeters, before);
    feed(fix(28, 0, 7, speed: 4));
    expect(gps.metrics.distanceMeters, lessThan(30));
    expect(gps.segments.length, 1);
  });

  test('signal gap and coherent relocation create independent segments', () {
    feed(fix(0, 0, 0, speed: 4));
    feed(fix(4, 0, 1, speed: 4));
    final before = gps.metrics.distanceMeters;
    feed(fix(100, 0, 30, speed: 4));
    expect(gps.segments.length, 2);
    expect(gps.metrics.distanceMeters, before);
    feed(fix(104, 0, 31, speed: 4));
    expect(gps.metrics.distanceMeters, lessThan(15));

    feed(fix(300, 0, 32, speed: 4));
    feed(fix(304, 0, 33, speed: 4));
    feed(fix(308, 0, 34, speed: 4));
    expect(gps.segments.length, 3);
    expect(gps.metrics.distanceMeters, lessThan(20));
  });

  test('pause and resume do not bridge moved location', () {
    feed(fix(0, 0, 0, speed: 4));
    feed(fix(4, 0, 1, speed: 4));
    final before = gps.metrics.distanceMeters;
    gps.beginSegment();
    feed(fix(100, 0, 5), recording: false);
    gps.beginSegment();
    feed(fix(100, 0, 6, speed: 4));
    expect(gps.metrics.distanceMeters, before);
    feed(fix(104, 0, 7, speed: 4));
    expect(gps.segments.length, 2);
    expect(gps.metrics.distanceMeters, lessThan(15));
  });

  test('activity speed profiles differ', () {
    expect(
      ActivityLocationPolicy.forActivityId('caminhada').maxSpeedMetersPerSecond,
      4,
    );
    expect(
      ActivityLocationPolicy.forActivityId('corrida').maxSpeedMetersPerSecond,
      12,
    );
    expect(
      ActivityLocationPolicy.forActivityId('ciclismo').maxSpeedMetersPerSecond,
      25,
    );
  });

  test(
    'NaN, infinite, negative and zero-delta fixes are rejected without NaN',
    () {
      feed(fix(0, 0, 0, speed: 4));

      // 非法纬度、NaN 精度、负精度、异常速度、零时间差均被拒绝且不污染里程。
      gps.ingest(
        Position(
          latitude: double.nan,
          longitude: 0,
          timestamp: _epoch.add(const Duration(seconds: 1)),
          accuracy: 4,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
        recording: true,
        startedAt: _epoch,
      );
      expect(gps.lastRejection, 'invalid_coordinates');

      gps.ingest(
        Position(
          latitude: 0,
          longitude: 0,
          timestamp: _epoch.add(const Duration(seconds: 2)),
          accuracy: double.nan,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
        recording: true,
        startedAt: _epoch,
      );
      expect(gps.lastRejection, 'poor_accuracy');

      gps.ingest(
        Position(
          latitude: 0,
          longitude: 4 / 111195,
          timestamp: _epoch.add(const Duration(seconds: 3)),
          accuracy: -3,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
        recording: true,
        startedAt: _epoch,
      );
      expect(gps.lastRejection, 'poor_accuracy');

      gps.ingest(
        Position(
          latitude: 0,
          longitude: 4 / 111195,
          timestamp: _epoch.add(const Duration(seconds: 4)),
          accuracy: 4,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: double.infinity,
          speedAccuracy: 0,
        ),
        recording: true,
        startedAt: _epoch,
      );
      expect(gps.lastRejection, 'invalid_speed');

      // 先送入一个有效点占据 _lastRaw（lastRejection 不会在成功时清空），
      // 再送入同时间戳点触发重复判定。
      final rejectedBefore = gps.rejectedCount;
      gps.ingest(
        Position(
          latitude: 0,
          longitude: 8 / 111195,
          timestamp: _epoch.add(const Duration(seconds: 4)),
          accuracy: 4,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 4,
          speedAccuracy: 0,
        ),
        recording: true,
        startedAt: _epoch,
      );
      expect(gps.rejectedCount, rejectedBefore);
      gps.ingest(
        Position(
          latitude: 0,
          longitude: 8 / 111195,
          timestamp: _epoch.add(const Duration(seconds: 4)),
          accuracy: 4,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
        recording: true,
        startedAt: _epoch,
      );
      expect(gps.lastRejection, 'duplicate_or_out_of_order');

      // 非法样本被拒绝，仅合法步进累计距离，且全程无 NaN/Infinity/负数。
      expect(gps.metrics.distanceMeters, greaterThan(0));
      expect(gps.metrics.distanceMeters.isFinite, isTrue);
      expect(gps.metrics.distanceMeters.isNegative, isFalse);
      expect(
        gps.route.every((p) => p.latitude.isFinite && p.longitude.isFinite),
        isTrue,
      );
    },
  );

  test('local metre filter remains continuous across the date line', () {
    final first = fix(0, 0, 0, speed: 4);
    final second = fix(0, 0, 1, speed: 4);
    feed(
      Position(
        latitude: first.latitude,
        longitude: 179.99995,
        timestamp: first.timestamp,
        accuracy: 4,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 4,
        speedAccuracy: 0,
      ),
    );
    feed(
      Position(
        latitude: second.latitude,
        longitude: -179.99995,
        timestamp: second.timestamp,
        accuracy: 4,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 4,
        speedAccuracy: 0,
      ),
    );
    expect(gps.lastRejection, isNull);
    expect(gps.metrics.distanceMeters, lessThan(20));
  });
}
