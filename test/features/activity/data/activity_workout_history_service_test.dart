import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_workout_history_service.dart';

void main() {
  test('最近运动请求携带界面语言，服务端名称与目录语言一致', () async {
    Uri? requestedUri;
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'items': [
                {
                  'activityId': 'corrida',
                  'iconKey': 'runner',
                  'name': 'Corrida',
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final recent = await ActivityWorkoutHistoryService(
      client: client,
    ).fetchRecentActivities(locale: 'pt_BR');

    expect(requestedUri?.queryParameters['locale'], 'pt_BR');
    expect(recent.single.name, 'Corrida');
  });
}
