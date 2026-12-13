import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_sedentary_service.dart';

void main() {
  test(
    'requests the authenticated sedentary endpoint without filling missing data',
    () async {
      Uri? url;
      final service = ActivitySedentaryService(
        client: ApiClient(
          baseUrl: Uri.parse('https://test.invalid/api/v1'),
          tokenProvider: () async => 'test',
          client: MockClient((request) async {
            url = request.url;
            return http.Response(
              jsonEncode({
                'code': 200,
                'data': {
                  'date': '2026-12-12',
                  'timezone': 'Asia/Shanghai',
                  'intervalMinutes': 15,
                  'totalMinutes': null,
                  'dataStatus': 'source_unavailable',
                  'status': 'unknown',
                  'buckets': [],
                  'periods': [],
                  'periodsTotalMinutes': null,
                },
              }),
              200,
            );
          }),
        ),
      );
      final data = await service.load(DateTime(2026, 12, 12));
      expect(url!.path, '/api/v1/me/health-data/sedentary/experience');
      expect(url!.queryParameters['date'], '2026-12-12');
      expect(url!.queryParameters['timezone'], isNotEmpty);
      expect(data.totalMinutes, isNull);
      expect(data.evaluatedStatus, 'unknown');
      expect(data.buckets, isEmpty);
      expect(data.periods, isEmpty);
      service.dispose();
    },
  );

  test('periods are sorted and fifteen-minute buckets are not accumulated', () {
    final data = ActivitySedentaryService.parse({
      'totalMinutes': 84,
      'normalMin': 70,
      'normalMax': 90,
      'buckets': [
        {'minute': 900, 'minutes': 3},
        {'minute': 870, 'minutes': 12},
        {'minute': 885, 'minutes': 1},
        {'minute': 900, 'minutes': 8},
        {'minute': 915, 'minutes': 16},
      ],
      'periods': [
        {
          'startAt': '2026-12-12T07:00:00Z',
          'endAt': '2026-12-12T07:24:00Z',
          'durationMinutes': 24,
        },
        {
          'startAt': '2026-12-12T13:00:00Z',
          'endAt': '2026-12-12T14:00:00Z',
          'durationMinutes': 60,
        },
        {
          'startAt': '2026-12-12T13:00:00Z',
          'endAt': '2026-12-12T14:00:00Z',
          'durationMinutes': 60,
        },
      ],
      'periodsTotalMinutes': 84,
    });
    expect(data.buckets.map((p) => p.minutes), [12, 1, 3]);
    expect(data.periods.first.isLong, isTrue);
    expect(data.periods, hasLength(2));
    expect(data.periods.last.isLong, isFalse);
    expect(data.periodsTotalMinutes, 84);
    expect(data.evaluatedStatus, 'stable');
    expect(formatSedentaryMinutes(331), '5h31');
    expect(formatSedentaryMinutes(60), '1h00');
    expect(formatSedentaryMinutes(24), '24 min');
    expect(formatSedentaryMinutes(null), '—');
  });
}
