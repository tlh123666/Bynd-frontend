import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_calories_service.dart';

void main() {
  test(
    'uses the daily active total, real baseline and interval deltas',
    () async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        final path = request.url.path;
        final data = switch (path) {
          '/api/v1/me/health-data/daily-summary' => <String, Object?>{
            'activeCalories': 399,
          },
          '/api/v1/me/health-data/daily-summaries' => <String, Object?>{
            'days': [
              for (final value in [200, 210, 220, 230, 240, 250, 260, 270])
                {'activeCalories': value},
            ],
          },
          '/api/v1/me/health-data/readings' => <String, Object?>{
            'total': 3,
            'readings': [
              _reading('2026-12-11T08:00:00Z', 10),
              _reading('2026-12-11T08:15:00Z', 12),
              _reading('2026-12-11T08:30:00Z', 12),
            ],
          },
          '/api/v1/me/workouts' => <String, Object?>{
            'items': [
              {
                'id': 'workout-1',
                'activityId': 'musculacao',
                'startAt': '2026-12-11T07:50:00Z',
                'endAt': '2026-12-11T08:25:00Z',
                'activeSeconds': 2100,
                'calories': 176,
              },
            ],
          },
          _ => <String, Object?>{},
        };
        return http.Response(jsonEncode({'code': 200, 'data': data}), 200);
      });
      final service = ActivityCaloriesService(
        client: ApiClient(
          baseUrl: Uri.parse('https://test.invalid/api/v1'),
          tokenProvider: () async => 'test',
          client: client,
        ),
      );

      final result = await service.load(DateTime(2026, 12, 11));

      expect(result.total, 399);
      expect(result.normalLow, 220);
      expect(result.normalHigh, 250);
      expect(result.workouts.single.calories, 176);
      expect(result.points.map((p) => p.kcal), [2, 0]);
      expect(
        requests
            .singleWhere((u) => u.path.endsWith('daily-summary'))
            .queryParameters['statDate'],
        '2026-12-11',
      );
      expect(
        requests
            .singleWhere((u) => u.path.endsWith('daily-summaries'))
            .queryParameters['endDate'],
        '2026-12-10',
      );
      service.dispose();
    },
  );

  test(
    'daily totals without timed readings do not fabricate a chart',
    () async {
      final client = MockClient((request) async {
        final data = request.url.path.endsWith('/daily-summary')
            ? {'activeCalories': 0}
            : request.url.path.endsWith('/daily-summaries')
            ? {'days': []}
            : request.url.path.endsWith('/readings')
            ? {
                'total': 1,
                'readings': [
                  {
                    'context': 'band_activity_kcal',
                    'valueType': 'aggregate',
                    'value': 0,
                    'deviceId': 'band',
                    'statDate': '2026-12-11',
                  },
                ],
              }
            : {'items': []};
        return http.Response(jsonEncode({'code': 200, 'data': data}), 200);
      });
      final service = ActivityCaloriesService(
        client: ApiClient(
          baseUrl: Uri.parse('https://test.invalid/api/v1'),
          tokenProvider: () async => 'test',
          client: client,
        ),
      );

      final result = await service.load(DateTime(2026, 12, 11));

      expect(result.total, 0);
      expect(result.points, isEmpty);
      expect(result.normalLow, isNull);
      service.dispose();
    },
  );
}

Map<String, Object?> _reading(String at, int value) => {
  'context': 'band_activity_kcal',
  'valueType': 'aggregate',
  'metricType': 'calories',
  'deviceId': 'band',
  'measuredAt': at,
  'value': value,
};
