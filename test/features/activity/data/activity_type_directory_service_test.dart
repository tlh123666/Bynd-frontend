import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'activity.activity_type_directory.v1.pt': 'stale directory',
      'activity.local_workouts.v1': 'user data',
    });
    ActivityTypeDirectoryService.testLoader = null;
  });

  tearDown(() {
    ActivityTypeDirectoryService.testLoader = null;
  });

  test('从认证目录接口读取返回项并删除旧目录缓存，不删除运动记录', () async {
    var requestedUri = Uri();
    var authorization = '';
    final api = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      localeProvider: () => 'pt-BR',
      client: MockClient((request) async {
        requestedUri = request.url;
        authorization = request.headers['authorization'] ?? '';
        return http.Response(
          jsonEncode({
            'code': 0,
            'data': {
              'locale': 'pt',
              'version': 7,
              'categories': [
                {
                  'categoryCode': 'cardio',
                  'items': [
                    {
                      'activityId': 'corrida',
                      'categoryCode': 'cardio',
                      'iconKey': 'runner',
                      'livePageFamily': 'map',
                      'usesStrengthSets': false,
                      'launchMode': 'breathing',
                      'isTraining': true,
                      'gpsMode': 'optional',
                      'primaryMetric': 'distance',
                      'speedDisplay': 'pace',
                      'supportedMetrics': ['distance', 'duration'],
                      'defaultMet': 8.0,
                      'name': 'Corrida',
                      'searchAliases': ['running', 'jogging'],
                      'description': 'com GPS',
                    },
                  ],
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final directory = await ActivityTypeDirectoryService(
      client: api,
    ).load(locale: 'pt-BR');
    final preferences = await SharedPreferences.getInstance();
    final type = directory.types.single;

    expect(requestedUri.path, '/api/v1/workout-activities');
    expect(requestedUri.queryParameters['locale'], 'pt-BR');
    expect(authorization, 'Bearer test-token');
    expect(type.id, 'corrida');
    expect(type.displayName, 'Corrida');
    expect(type.iconKey, 'runner');
    expect(type.searchAliases, ['running', 'jogging']);
    expect(type.hasRouteToggle, isTrue);
    expect(type.launchMode, ActivityLaunchMode.breathing);
    expect(type.usesStrengthSets, isFalse);
    expect(directory.version, 7);
    expect(
      preferences.getKeys().where(
        (key) => key.startsWith('activity.activity_type_directory.v1'),
      ),
      isEmpty,
    );
    expect(preferences.getString('activity.local_workouts.v1'), 'user data');
  });

  test('接口失败且无服务端数据时抛错，不回退到内置目录', () async {
    final api = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient(
        (_) async => http.Response('{"code":500,"message":"failed"}', 500),
      ),
    );

    await expectLater(
      ActivityTypeDirectoryService(client: api).load(locale: 'en'),
      throwsA(isA<ApiException>()),
    );
  });

  test('目录接口响应略慢于旧超时时间时仍能成功加载', () async {
    final api = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(seconds: 4));
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'locale': 'pt',
              'version': 2,
              'categories': [
                {
                  'categoryCode': 'cardio',
                  'items': [
                    {
                      'activityId': 'corrida',
                      'categoryCode': 'cardio',
                      'name': 'Corrida',
                      'iconKey': 'runner',
                      'livePageFamily': 'map',
                      'gpsMode': 'optional',
                    },
                  ],
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final directory = await ActivityTypeDirectoryService(
      client: api,
    ).load(locale: 'pt-BR');

    expect(directory.types, hasLength(1));
    expect(directory.types.single.id, 'corrida');
  });

  test('版本端点只取版本号，不解析完整目录', () async {
    var requestedPath = '';
    final api = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestedPath = request.url.path;
        return http.Response(
          jsonEncode({
            'code': 0,
            'data': {'version': 12},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final version = await ActivityTypeDirectoryService(
      client: api,
    ).loadVersion(locale: 'pt-BR');

    expect(requestedPath, '/api/v1/workout-activities/version');
    expect(version, 12);
  });

  test('缺少 launchMode 时按通用准备页处理', () async {
    final api = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'code': 0,
            'data': {
              'locale': 'pt',
              'version': 3,
              'categories': [
                {
                  'categoryCode': 'cardio',
                  'items': [
                    {
                      'activityId': 'corrida',
                      'categoryCode': 'cardio',
                      'name': 'Corrida',
                      'iconKey': 'runner',
                      'livePageFamily': 'map',
                      'gpsMode': 'optional',
                    },
                  ],
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    final directory = await ActivityTypeDirectoryService(
      client: api,
    ).load(locale: 'pt');

    expect(directory.types.single.launchMode, ActivityLaunchMode.preparation);
  });
}
