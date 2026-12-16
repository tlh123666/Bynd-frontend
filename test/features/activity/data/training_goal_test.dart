import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/training_goal.dart';

void main() {
  test('登录用户按时区请求推荐，区分有效零值、缺数和越界值', () async {
    final payload = <String, dynamic>{
      'status': 'ready',
      'recovery': 62.3,
      'dailyLoad': 46,
      'targetMin': 35,
      'targetMax': 55,
      'suggestedLoad': 0,
    };
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/me/workouts/load-recommendation');
        expect(request.url.queryParameters['timezone'], isNotEmpty);
        expect(request.headers['Authorization'], 'Bearer token');
        return http.Response(
          jsonEncode({'code': 200, 'data': payload}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final plan = await TrainingGoal.fetch(client: client);
    expect(plan!.suggested, 0);
    expect(plan.projected(50), 73);
    payload['suggestedLoad'] = 101;
    await expectLater(TrainingGoal.fetch(client: client), throwsFormatException);
    payload['suggestedLoad'] = null;
    for (final status in ['missing_training_load', 'missing_recovery']) {
      payload['status'] = status;
      expect(await TrainingGoal.fetch(client: client), isNull);
    }
  });
}
