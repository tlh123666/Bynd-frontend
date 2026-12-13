import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_steps_service.dart';

void main() {
  test(
    'uses the existing steps experience API and accumulates intervals',
    () async {
      Uri? requestUrl;
      final client = MockClient((request) async {
        requestUrl = request.url;
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': {
              'date': '2026-12-13',
              'total': 6240,
              'goal': 8000,
              'historicalAverage': 5000,
              'normalMin': 3904,
              'normalMax': 5856,
              'changePercentage': 25,
              'dataSource': 'device',
              'dataStatus': 'available',
              'lastSyncedAt': '2026-12-13T07:30:00Z',
              'days': [],
              'intervals': [
                {'minute': 740, 'steps': 3700},
                {'minute': 750, 'steps': 2540},
              ],
            },
          }),
          200,
        );
      });
      final service = ActivityStepsService(
        client: ApiClient(
          baseUrl: Uri.parse('https://test.invalid/api/v1'),
          tokenProvider: () async => 'test',
          client: client,
        ),
      );
      final result = await service.load(DateTime(2026, 12, 13));
      expect(requestUrl!.path, '/api/v1/me/health-data/steps/experience');
      expect(requestUrl!.queryParameters['date'], '2026-12-13');
      expect(requestUrl!.queryParameters['timezone'], isNotEmpty);
      expect(result.total, 6240);
      expect(result.goal, 8000);
      expect(result.percent, 78);
      expect(result.remaining, 1760);
      expect(result.normalMin, 3904);
      expect(result.changePercentage, 25);
      expect(result.dataSource, 'device');
      expect(result.lastSyncedAt, isNotNull);
      expect(result.points.map((p) => (p.minute, p.total)), [
        (750, 3700),
        (760, 6240),
      ]);
      service.dispose();
    },
  );

  test(
    'does not invent a timeline when increments are incomplete or invalid',
    () {
      expect(
        ActivityStepsService.cumulativePoints([
          {'minute': 740, 'steps': 100},
        ], 6240),
        isEmpty,
      );
      expect(
        ActivityStepsService.cumulativePoints([
          {'minute': 740, 'steps': 100},
          {'minute': 740, 'steps': 100},
        ], 200),
        isEmpty,
      );
      expect(
        ActivityStepsService.cumulativePoints([
          {'minute': 740, 'steps': -1},
        ], 0),
        isEmpty,
      );
    },
  );

  test('a confirmed zero-step gap stays level until the next bucket', () {
    final points = ActivityStepsService.cumulativePoints([
      {'minute': 720, 'steps': 3700},
      {'minute': 900, 'steps': 200},
    ], 3900);
    expect(points.map((p) => (p.minute, p.total)), [
      (730, 3700),
      (900, 3700),
      (910, 3900),
    ]);
  });

  test('goal calculations distinguish missing, reached and exceeded', () {
    const missing = ActivityStepsData(total: null, goal: 8000, points: []);
    expect(missing.percent, isNull);
    const noGoal = ActivityStepsData(total: 100, goal: 0, points: []);
    expect(noGoal.percent, isNull);
    const reached = ActivityStepsData(total: 8000, goal: 8000, points: []);
    expect(reached.percent, 100);
    expect(reached.remaining, 0);
    const exceeded = ActivityStepsData(total: 9000, goal: 8000, points: []);
    expect(exceeded.percent, 113);
    expect(exceeded.remaining, 0);
  });

  test('rejects a response for a different selected date', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'code': 200,
          'data': {
            'date': '2026-12-12',
            'total': 999,
            'goal': 8000,
            'intervals': [],
          },
        }),
        200,
      ),
    );
    final service = ActivityStepsService(
      client: ApiClient(
        baseUrl: Uri.parse('https://test.invalid/api/v1'),
        tokenProvider: () async => 'test',
        client: client,
      ),
    );
    final result = await service.load(DateTime(2026, 12, 13));
    expect(result.total, isNull);
    expect(result.error, isA<FormatException>());
    service.dispose();
  });
}
