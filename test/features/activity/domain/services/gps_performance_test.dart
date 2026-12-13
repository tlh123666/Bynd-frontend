import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:new_jcvital/features/activity/domain/services/gps_track_processor.dart';

void main() {
  test('1h, 3h and 6h production processor replay measurements', () {
    final priorPrint = debugPrint;
    debugPrint = (String? _, {int? wrapWidth}) {};
    try {
      final results = <Map<String, Object?>>[];
      final origin = DateTime.utc(2026);
      for (final hours in [1, 3, 6]) {
        var clock = origin;
        final processor = GpsTrackProcessor(
          policy: const ActivityLocationPolicy(),
          now: () => clock,
        );
        final watch = Stopwatch()..start();
        final startRss = ProcessInfo.currentRss;
        for (var second = 0; second <= hours * 3600; second++) {
          clock = origin.add(Duration(seconds: second));
          processor.ingest(
            Position(
              latitude: 0,
              longitude: second * 4 / 111195,
              timestamp: clock,
              accuracy: 4,
              altitude: 0,
              altitudeAccuracy: 0,
              heading: 0,
              headingAccuracy: 0,
              speed: 4,
              speedAccuracy: 0,
            ),
            recording: true,
            startedAt: origin,
          );
        }
        watch.stop();
        final snapshotWatch = Stopwatch()..start();
        final snapshot = processor.segments;
        snapshotWatch.stop();
        results.add({
          'hours': hours,
          'rawCount': processor.rawCount,
          'recordedCount': processor.recordedCount,
          'displayCount': processor.displaySegments.fold<int>(
            0,
            (n, segment) => n + segment.length,
          ),
          'distanceMeters': processor.metrics.distanceMeters,
          'processingMilliseconds': watch.elapsedMilliseconds,
          'snapshotMicroseconds': snapshotWatch.elapsedMicroseconds,
          'rssDeltaBytes': ProcessInfo.currentRss - startRss,
        });
        expect(snapshot, isNotEmpty);
        expect(processor.metrics.distanceMeters, greaterThan(0));
      }
      File('docs/activity/gps_performance_results.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert(results),
        );
      for (final result in results) {
        // ignore: avoid_print
        print(result);
      }
    } finally {
      debugPrint = priorPrint;
    }
  });
}
