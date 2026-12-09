import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/activity/data/activity_workout_upload_service.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthTokenStore.instance.setAccessToken('test-token');
  });
  tearDown(() => AuthTokenStore.instance.clear());

  test('手动补录上传时保留 manual 来源', () async {
    Map<String, dynamic>? requestBody;
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {'id': 'remote-workout-1'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = LocalActivitySessionStore('alice');
    await store.save({
      'sessionId': 'manual-session-1',
      'activityId': 'corrida',
      'source': 'manual',
      'startedAt': '2026-12-06T08:00:00Z',
      'endedAt': '2026-12-06T08:30:00Z',
      'durationMilliseconds': 30 * 60 * 1000,
    });

    await ActivityWorkoutUploadService(client: client).syncPending('alice');

    expect(requestBody?['source'], 'manual');
    final saved = (await store.load()).single;
    expect(saved['syncStatus'], 'uploaded');
    expect(saved['remoteWorkoutId'], 'remote-workout-1');
  });

  test('运动上传包含持久化的真实心率样本和来源设备', () async {
    Map<String, dynamic>? requestBody;
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {'id': 'remote-workout-hr'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = LocalActivitySessionStore('alice');
    await store.save({
      'sessionId': 'session-with-hr',
      'activityId': 'corrida',
      'startedAt': '2026-12-06T08:00:00Z',
      'endedAt': '2026-12-06T08:30:00Z',
      'durationMilliseconds': 30 * 60 * 1000,
      'segments': [
        {
          'index': 0,
          'startAt': '2026-12-06T08:00:00Z',
          'endAt': '2026-12-06T08:30:00Z',
          'startReason': 'start',
          'endReason': 'finish',
        },
      ],
      'heartRateSamples': [
        {'measuredAt': '2026-12-06T08:15:00Z', 'bpm': 142},
        {'measuredAt': 'not-a-time', 'bpm': 300},
      ],
      'heartRateDeviceSerial': ' BYND-123 ',
    });

    await ActivityWorkoutUploadService(client: client).syncPending('alice');

    expect(requestBody?['samples'], [
      {'measuredAt': '2026-12-06T08:15:00Z', 'bpm': 142},
    ]);
    expect(requestBody?['deviceSerial'], 'BYND-123');
  });

  test('编辑已上传运动时显式发送空样本以清除被裁剪的心率数据', () async {
    Map<String, dynamic>? requestBody;
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {'updatedAt': '2026-12-07T09:00:00Z'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = LocalActivitySessionStore('alice');
    final saved = await store.save({
      'sessionId': 'edited-heart-session',
      'activityId': 'corrida',
      'startedAt': '2026-12-06T08:00:00Z',
      'endedAt': '2026-12-06T08:30:00Z',
      'durationMilliseconds': 30 * 60 * 1000,
      'syncStatus': 'uploaded',
      'remoteWorkoutId': 'remote-workout-hr',
      'segments': [
        {
          'index': 0,
          'startAt': '2026-12-06T08:00:00Z',
          'endAt': '2026-12-06T08:30:00Z',
          'startReason': 'start',
          'endReason': 'finish',
        },
      ],
      'heartRateSamples': [],
    });
    final next = Map<String, Object?>.from(saved)..['heartRateSamples'] = [];

    await ActivityWorkoutUploadService(
      client: client,
    ).updateSession('alice', saved, next);

    expect(requestBody, isNotNull);
    expect(requestBody!.containsKey('samples'), isTrue);
    expect(requestBody!['samples'], isEmpty);
  });

  test('训练上传保留逐组完成状态', () async {
    Map<String, dynamic>? requestBody;
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {'id': 'remote-set-status'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = LocalActivitySessionStore('alice');
    await store.save({
      'sessionId': 'session-set-status',
      'activityId': 'musculacao',
      'startedAt': '2026-12-06T08:00:00Z',
      'endedAt': '2026-12-06T08:30:00Z',
      'durationMilliseconds': 30 * 60 * 1000,
      'completedSets': 1,
      'segments': [
        {
          'index': 0,
          'startAt': '2026-12-06T08:00:00Z',
          'endAt': '2026-12-06T08:30:00Z',
          'startReason': 'start',
          'endReason': 'finish',
        },
      ],
      'workout': {
        'name': 'Treino',
        'exercises': [
          {
            'id': 'supino',
            'sets': [
              {'amount': 8, 'weight': 20, 'completed': true},
              {'amount': 8, 'weight': 20},
            ],
          },
        ],
      },
    });

    await ActivityWorkoutUploadService(client: client).syncPending('alice');

    final sets = requestBody!['workout']['exercises'][0]['sets'] as List;
    expect(sets.first['completed'], isTrue);
    expect(sets.last.containsKey('completed'), isFalse);
    expect(requestBody!['completedSets'], 1);
  });
}
