import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_daily_health_service.dart';

void main() {
  test('daily health metrics preserve real zero and read user goals', () async {
    final transport = _MetricsTransport({
      '/api/v1/me/health-data/daily-summary': {
        'code': 200,
        'data': {
          'statDate': '2026-12-11',
          'activeCalories': 0,
          'activeMinutes': 24,
          'steps': 0,
        },
      },
      '/api/v1/me/health-data/vitality/preferences': {
        'code': 200,
        'data': {'stepGoal': 9500, 'activeMinutesGoal': 45},
      },
    });
    final service = ActivityDailyHealthService(
      client: ApiClient(
        baseUrl: Uri.parse('https://example.test/api/v1'),
        tokenProvider: () async => 'test-token',
        client: transport,
      ),
    );

    final metrics = await service.load(DateTime(2026, 12, 11, 23));

    expect(metrics.activeCalories, 0);
    expect(metrics.steps, 0);
    expect(metrics.activeMinutes, 24);
    expect(metrics.stepGoal, 9500);
    expect(metrics.activeMinutesGoal, 45);
    expect(transport.requests, hasLength(2));
    expect(
      transport.requests
          .singleWhere((request) => request.path.endsWith('daily-summary'))
          .queryParameters['statDate'],
      '2026-12-11',
    );
  });

  test('missing health fields remain null instead of becoming zero', () async {
    final transport = _MetricsTransport({
      '/api/v1/me/health-data/daily-summary': {
        'code': 200,
        'data': {'statDate': '2026-12-11'},
      },
      '/api/v1/me/health-data/vitality/preferences': {
        'code': 200,
        'data': {'stepGoal': 8000, 'activeMinutesGoal': 30},
      },
    });
    final service = ActivityDailyHealthService(
      client: ApiClient(
        baseUrl: Uri.parse('https://example.test/api/v1'),
        tokenProvider: () async => 'test-token',
        client: transport,
      ),
    );

    final metrics = await service.load(DateTime(2026, 12, 11));

    expect(metrics.activeCalories, isNull);
    expect(metrics.activeMinutes, isNull);
    expect(metrics.steps, isNull);
    expect(metrics.summaryError, isNull);
  });
}

class _MetricsTransport extends http.BaseClient {
  _MetricsTransport(this.responses);

  final Map<String, Map<String, Object?>> responses;
  final List<Uri> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    final payload = responses[request.url.path];
    if (payload == null) {
      return http.StreamedResponse(const Stream<List<int>>.empty(), 404);
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(payload))),
      200,
      headers: const {'content-type': 'application/json'},
    );
  }
}
