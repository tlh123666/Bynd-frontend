import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_minutes_service.dart';

void main() {
  test(
    'loads daily total, user goal and confirmed cumulative readings',
    () async {
      final day = DateTime(2026, 12, 13);
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        final data = switch (request.url.path) {
          '/api/v1/me/health-data/daily-summary' => <String, Object?>{
            'activeMinutes': 38,
          },
          '/api/v1/me/health-data/vitality/preferences' => <String, Object?>{
            'activeMinutesGoal': 45,
          },
          '/api/v1/me/health-data/readings' => <String, Object?>{
            'total': 3,
            'readings': [
              {
                'valueType': 'aggregate',
                'context': 'cumulative',
                'deviceId': 'band',
                'value': 20,
                'measuredAt': DateTime(
                  2026,
                  12,
                  13,
                  9,
                ).toUtc().toIso8601String(),
              },
              {
                'valueType': 'aggregate',
                'context': 'cumulative',
                'deviceId': 'band',
                'value': 38,
                'measuredAt': DateTime(
                  2026,
                  12,
                  13,
                  15,
                ).toUtc().toIso8601String(),
              },
              {
                'valueType': 'session',
                'value': 35,
                'payload': {'intensity': 'moderate'},
                'startAt': DateTime(2026, 12, 13, 8).toUtc().toIso8601String(),
                'endAt': DateTime(
                  2026,
                  12,
                  13,
                  8,
                  35,
                ).toUtc().toIso8601String(),
              },
            ],
          },
          _ => <String, Object?>{},
        };
        return http.Response(jsonEncode({'code': 200, 'data': data}), 200);
      });
      final service = ActivityMinutesService(
        client: ApiClient(
          baseUrl: Uri.parse('https://test.invalid/api/v1'),
          tokenProvider: () async => 'test',
          client: client,
        ),
      );

      final result = await service.load(day);
      expect(result.total, 38);
      expect(result.goal, 45);
      expect(result.percent, 84);
      expect(result.remaining, 7);
      expect(result.points.map((p) => p.total), [20, 38]);
      expect(result.intensity, {'moderate': 35});
      expect(
        requests
            .singleWhere((u) => u.path.endsWith('daily-summary'))
            .queryParameters['statDate'],
        '2026-12-13',
      );
      expect(
        requests
            .singleWhere((u) => u.path.endsWith('readings'))
            .queryParameters['metricType'],
        'active_minutes',
      );
      service.dispose();
    },
  );
}
