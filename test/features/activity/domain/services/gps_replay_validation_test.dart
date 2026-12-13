import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:new_jcvital/features/activity/domain/services/gps_track_processor.dart';

const _metresPerDegree = 111195.0;
final _origin = DateTime.utc(2026, 1, 1);

typedef PathAt = (double, double) Function(int second);

class ReplayCase {
  const ReplayCase(
    this.name,
    this.duration,
    this.path, {
    this.noise = 0,
    this.accuracy = 4,
    this.seed = 1,
    this.interval = 1,
    this.activity = 'corrida',
    this.jumps = const {},
    this.gaps = const {},
    this.pauseFrom,
    this.pauseUntil,
    this.reportedSpeed,
    this.maxErrorPercent = 5,
  });

  final String name, activity;
  final int duration, seed, interval;
  final double noise, accuracy, maxErrorPercent;
  final PathAt path;
  final Map<int, (double, double)> jumps;
  final Set<int> gaps;
  final int? pauseFrom, pauseUntil;
  final double? reportedSpeed;
}

double _gaussian(math.Random random) =>
    math.sqrt(-2 * math.log(math.max(random.nextDouble(), 1e-12))) *
    math.cos(2 * math.pi * random.nextDouble());

Position _fix(double x, double y, int second, double accuracy, double speed) =>
    Position(
      latitude: y / _metresPerDegree,
      longitude: x / _metresPerDegree,
      timestamp: _origin.add(Duration(seconds: second)),
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: speed,
      speedAccuracy: 0,
    );

double _distance(Position a, Position b) => Geolocator.distanceBetween(
  a.latitude,
  a.longitude,
  b.latitude,
  b.longitude,
);

Map<String, Object?> replay(ReplayCase scenario) {
  var clock = _origin;
  final processor = GpsTrackProcessor(
    policy: ActivityLocationPolicy.forActivityId(scenario.activity),
    now: () => clock,
  );
  final random = math.Random(scenario.seed);
  Position? lastRaw;
  double rawDistance = 0, truthDistance = 0;
  final rawSamples = <Position>[];
  final truthPoints = <List<double>>[];
  final rejectionReasons = <String, int>{};
  for (var t = 0; t <= scenario.duration; t += scenario.interval) {
    final previousTruth = scenario.path(math.max(0, t - scenario.interval));
    final truth = scenario.path(t);
    truthPoints.add([truth.$1, truth.$2]);
    if (t > 0 &&
        !(scenario.pauseFrom != null &&
            t > scenario.pauseFrom! &&
            t <= scenario.pauseUntil!)) {
      truthDistance += math.sqrt(
        math.pow(truth.$1 - previousTruth.$1, 2) +
            math.pow(truth.$2 - previousTruth.$2, 2),
      );
    }
    if (scenario.gaps.contains(t)) continue;
    if (scenario.pauseFrom == t || scenario.pauseUntil == t) {
      processor.beginSegment();
    }
    final jump = scenario.jumps[t];
    final x = truth.$1 + (jump?.$1 ?? 0) + scenario.noise * _gaussian(random);
    final y = truth.$2 + (jump?.$2 ?? 0) + scenario.noise * _gaussian(random);
    final nominalSpeed = t == 0
        ? 0.0
        : math.sqrt(
                math.pow(truth.$1 - previousTruth.$1, 2) +
                    math.pow(truth.$2 - previousTruth.$2, 2),
              ) /
              scenario.interval;
    final sample = _fix(
      x,
      y,
      t,
      scenario.accuracy,
      scenario.reportedSpeed ?? nominalSpeed,
    );
    rawSamples.add(sample);
    if (lastRaw != null) rawDistance += _distance(lastRaw, sample);
    lastRaw = sample;
    clock = sample.timestamp;
    final paused =
        scenario.pauseFrom != null &&
        t > scenario.pauseFrom! &&
        t < scenario.pauseUntil!;
    final rejectedBefore = processor.rejectedCount;
    processor.ingest(sample, recording: !paused, startedAt: _origin);
    if (processor.rejectedCount > rejectedBefore) {
      final reason = processor.lastRejection ?? 'unknown';
      rejectionReasons[reason] = (rejectionReasons[reason] ?? 0) + 1;
    }
  }
  var totalDeviation = 0.0;
  var maxDeviation = 0.0;
  for (final point in processor.route) {
    final t = point.timestamp.difference(_origin).inSeconds;
    final truth = scenario.path(t);
    final deviation = _distance(point, _fix(truth.$1, truth.$2, t, 1, 0));
    totalDeviation += deviation;
    maxDeviation = math.max(maxDeviation, deviation);
  }
  final error = truthDistance == 0
      ? processor.metrics.distanceMeters
      : (processor.metrics.distanceMeters / truthDistance - 1) * 100;
  return {
    'scenario': scenario.name,
    'seed': scenario.seed,
    'noiseSigmaMeters': scenario.noise,
    'samplingSeconds': scenario.interval,
    'truthMeters': truthDistance,
    'rawMeters': rawDistance,
    'filteredMeters': processor.metrics.distanceMeters,
    'errorPercent': error,
    'rawCount': processor.rawCount,
    'validCount': processor.validCount,
    'filteredCount': processor.filteredCount,
    'recordedCount': processor.recordedCount,
    'rejectedCount': processor.rejectedCount,
    'segments': processor.segments.length,
    'rejectionReasons': rejectionReasons,
    'truthPoints': truthPoints,
    'rawPoints': [
      for (final p in rawSamples)
        [p.longitude * _metresPerDegree, p.latitude * _metresPerDegree],
    ],
    'filteredSegments': [
      for (final segment in processor.segments)
        [
          for (final p in segment)
            [p.longitude * _metresPerDegree, p.latitude * _metresPerDegree],
        ],
    ],
    'meanDeviationMeters': processor.route.isEmpty
        ? 0
        : totalDeviation / processor.route.length,
    'maxDeviationMeters': maxDeviation,
    'averageSpeedMetersPerSecond': scenario.duration == 0
        ? 0
        : processor.metrics.distanceMeters / scenario.duration,
    'averagePaceSecondsPerKm': processor.metrics.distanceMeters == 0
        ? null
        : scenario.duration * 1000 / processor.metrics.distanceMeters,
    'pass': truthDistance == 0
        ? processor.metrics.distanceMeters <= scenario.maxErrorPercent
        : error.abs() <= scenario.maxErrorPercent,
  };
}

void main() {
  final cases = <ReplayCase>[
    ReplayCase(
      'stationary_5m',
      300,
      (_) => (0, 0),
      noise: 1.5,
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'stationary_20m',
      300,
      (_) => (0, 0),
      noise: 6,
      accuracy: 20,
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'stationary_bad_speed',
      300,
      (_) => (0, 0),
      noise: 3,
      accuracy: 10,
      reportedSpeed: 1.2,
      maxErrorPercent: 5,
    ),
    ReplayCase('run_1000_clean', 250, (t) => (t * 4, 0), maxErrorPercent: 1),
    ReplayCase(
      'run_5000',
      1250,
      (t) => (t * 4, 0),
      noise: 2,
      maxErrorPercent: 3,
    ),
    ReplayCase(
      'run_10000',
      2500,
      (t) => (t * 4, 0),
      noise: 2,
      maxErrorPercent: 3,
    ),
    ReplayCase(
      'track_400m',
      400,
      (t) {
        final radius = 400 / (2 * math.pi);
        final angle = t * 4 / radius;
        return (radius * math.cos(angle), radius * math.sin(angle));
      },
      noise: 1,
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'run_1000_normal',
      250,
      (t) => (t * 4, 0),
      noise: 2,
      maxErrorPercent: 3,
    ),
    ReplayCase(
      'run_1000_strong',
      250,
      (t) => (t * 4, 0),
      noise: 5,
      accuracy: 10,
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'walk_03',
      300,
      (t) => (t * .3, 0),
      activity: 'caminhada',
      maxErrorPercent: 10,
    ),
    ReplayCase(
      'walk_05',
      300,
      (t) => (t * .5, 0),
      activity: 'caminhada',
      maxErrorPercent: 10,
    ),
    ReplayCase(
      'walk_08',
      300,
      (t) => (t * .8, 0),
      activity: 'caminhada',
      maxErrorPercent: 10,
    ),
    ReplayCase(
      'turn_90',
      100,
      (t) => t <= 50 ? (t * 4, 0) : (200, (t - 50) * 4),
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'turn_180',
      100,
      (t) => t <= 50 ? (t * 4, 0) : ((100 - t) * 4, 0),
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'jump_100',
      250,
      (t) => (t * 4, 0),
      jumps: {80: (100, 0)},
      maxErrorPercent: 3,
    ),
    ReplayCase(
      'jump_50',
      250,
      (t) => (t * 4, 0),
      jumps: {80: (50, 0)},
      maxErrorPercent: 3,
    ),
    ReplayCase(
      'jump_300',
      250,
      (t) => (t * 4, 0),
      jumps: {80: (300, 0)},
      maxErrorPercent: 3,
    ),
    ReplayCase(
      'coherent_drift',
      250,
      (t) => (t * 4, 0),
      jumps: {80: (100, 0), 81: (100, 0), 82: (100, 0)},
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'pause_100',
      100,
      (t) => t <= 40
          ? (t * 4, 0)
          : t <= 60
          ? (160 + (t - 40) * 5, 0)
          : (260 + (t - 60) * 4, 0),
      pauseFrom: 40,
      pauseUntil: 60,
      maxErrorPercent: 5,
    ),
    ReplayCase(
      'gap_30',
      250,
      (t) => (t * 4, 0),
      gaps: {for (var i = 80; i < 110; i++) i},
      maxErrorPercent: 15,
    ),
    ReplayCase(
      'gap_60',
      250,
      (t) => (t * 4, 0),
      gaps: {for (var i = 80; i < 140; i++) i},
      maxErrorPercent: 28,
    ),
    ReplayCase(
      'cycle_20',
      200,
      (t) => (t * 20, 0),
      activity: 'ciclismo',
      maxErrorPercent: 3,
    ),
    for (final seed in [2, 3, 4, 5])
      ReplayCase(
        'run_1000_normal_seed_$seed',
        250,
        (t) => (t * 4, 0),
        noise: 2,
        seed: seed,
        maxErrorPercent: 3,
      ),
    for (final seed in [2, 3, 4, 5])
      ReplayCase(
        'run_1000_strong_seed_$seed',
        250,
        (t) => (t * 4, 0),
        noise: 5,
        accuracy: 10,
        seed: seed,
        maxErrorPercent: 5,
      ),
  ];

  test('deterministic production-pipeline GPS replay', () {
    final results = <Map<String, Object?>>[];
    for (final scenario in cases) {
      final result = replay(scenario);
      results.add(result);
      // ignore: avoid_print
      print(
        '${scenario.name}: truth=${(result['truthMeters'] as double).toStringAsFixed(1)} '
        'filtered=${(result['filteredMeters'] as double).toStringAsFixed(1)} '
        'error=${(result['errorPercent'] as double).toStringAsFixed(2)}% '
        'pass=${result['pass']}',
      );
    }
    File('docs/activity/gps_replay_results.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    for (final result in results) {
      expect(result['pass'], true, reason: result['scenario'] as String);
    }
  });
}
