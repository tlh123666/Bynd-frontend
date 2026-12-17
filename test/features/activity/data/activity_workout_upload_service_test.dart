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

  test(
    'remote deletion removes only the signed-in owner’s uploaded copy',
    () async {
      final client = ApiClient(
        baseUrl: Uri.parse('http://localhost/api/v1'),
        tokenProvider: () async => 'test-token',
        client: MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path.endsWith('/workouts/server-1'), isTrue);
          return http.Response(
            '{"code":200,"data":{}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final store = LocalActivitySessionStore('alice');
      final other = LocalActivitySessionStore('bob');
      final row = {
        'activityId': 'crossfit',
        'syncStatus': 'uploaded',
        'remoteWorkoutId': 'server-1',
        'startedAt': '2026-12-16T15:28:00Z',
        'endedAt': '2026-12-16T15:33:00Z',
        'durationMilliseconds': 300000,
      };
      await store.save(row);
      await other.save(row);
      await store.save({
        ...row,
        'syncStatus': 'pending',
        'remoteWorkoutId': 'server-2',
      });
      expect(
        LocalActivitySessionStore.showLocal(row, remoteAvailable: true),
        isFalse,
      );
      expect(
        LocalActivitySessionStore.showLocal(row, remoteAvailable: false),
        isTrue,
      );
      await ActivityWorkoutUploadService(
        client: client,
      ).deleteRemoteSession('alice', row);
      expect((await store.load()).single['syncStatus'], 'pending');
      expect((await other.load()).single['remoteWorkoutId'], 'server-1');
    },
  );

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

  test('GPS 轨迹上传保留精度、海拔和设备速度', () async {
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
            'data': {'id': 'remote-gps-workout'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = LocalActivitySessionStore('alice');
    await store.save({
      'sessionId': 'gps-quality-session',
      'activityId': 'corrida',
      'startedAt': '2026-12-06T08:00:00Z',
      'endedAt': '2026-12-06T08:01:00Z',
      'durationMilliseconds': 60 * 1000,
      'distanceMeters': 120,
      'segments': [
        {
          'index': 0,
          'startAt': '2026-12-06T08:00:00Z',
          'endAt': '2026-12-06T08:01:00Z',
          'startReason': 'start',
          'endReason': 'finish',
        },
      ],
      'routeSegments': [
        [
          {
            'latitude': -23.55,
            'longitude': -46.63,
            'timestamp': '2026-12-06T08:00:30Z',
            'accuracyMeters': 4.5,
            'altitudeMeters': 760.2,
            'speedMetersPerSecond': 2.4,
          },
        ],
      ],
    });

    await ActivityWorkoutUploadService(client: client).syncPending('alice');

    final routePoints = requestBody?['routePoints'] as List?;
    expect(routePoints, hasLength(1));
    expect(routePoints!.single, containsPair('accuracyMeters', 4.5));
    expect(routePoints.single, containsPair('altitudeMeters', 760.2));
    expect(routePoints.single, containsPair('speedMps', 2.4));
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

  test('上传后将服务端训练汇总写回本地记录', () async {
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'id': 'remote-strength-workout',
              'load': 19,
              'zones': [
                {'index': 2, 'seconds': 80},
              ],
              'strengthVolumeKgReps': 300,
              'durationSeconds': 188,
              'completedSets': 3,
              'effort': 6,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = LocalActivitySessionStore('alice');
    await store.save({
      'sessionId': 'strength-session',
      'activityId': 'crossfit',
      'startedAt': '2026-12-10T04:44:24.678Z',
      'endedAt': '2026-12-10T04:47:33.494Z',
      'durationMilliseconds': 188000,
      'effort': 6,
      'completedSets': 3,
      'segments': [
        {
          'index': 0,
          'startAt': '2026-12-10T04:44:24.678Z',
          'endAt': '2026-12-10T04:47:33.494Z',
          'startReason': 'start',
          'endReason': 'finish',
        },
      ],
      'workout': {
        'name': 'SYNC-1209-2325-1111122233333',
        'exercises': [
          {
            'id': 'supino',
            'sets': [
              {'amount': 10, 'weight': 10, 'completed': true},
              {'amount': 10, 'weight': 10, 'completed': true},
              {'amount': 10, 'weight': 10, 'completed': true},
            ],
          },
        ],
      },
    });

    await ActivityWorkoutUploadService(client: client).syncPending('alice');

    final saved = (await store.load()).single;
    expect(saved['syncStatus'], 'uploaded');
    expect(saved['remoteWorkoutId'], 'remote-strength-workout');
    expect(saved['load'], 19);
    expect(saved['zones'], [
      {'index': 2, 'seconds': 80},
    ]);
    expect(saved['strengthVolumeKgReps'], 300);
    expect(saved['durationSeconds'], 188);
    expect(saved['completedSets'], 3);
    expect(saved['effort'], 6);
  });

  test('编辑已上传的力量训练后刷新服务端训练汇总', () async {
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        expect(request.method, 'PUT');
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'updatedAt': '2026-12-10T05:00:00Z',
              'load': 21,
              'strengthVolumeKgReps': 360,
              'durationSeconds': 200,
              'completedSets': 3,
              'effort': 7,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = LocalActivitySessionStore('alice');
    final saved = await store.save({
      'sessionId': 'edited-strength-session',
      'activityId': 'crossfit',
      'startedAt': '2026-12-10T04:44:24.678Z',
      'endedAt': '2026-12-10T04:47:33.494Z',
      'durationMilliseconds': 188000,
      'syncStatus': 'uploaded',
      'remoteWorkoutId': 'remote-strength-workout',
      'effort': 6,
      'completedSets': 3,
      'segments': [
        {
          'index': 0,
          'startAt': '2026-12-10T04:44:24.678Z',
          'endAt': '2026-12-10T04:47:33.494Z',
          'startReason': 'start',
          'endReason': 'finish',
        },
      ],
      'workout': {
        'name': 'SYNC-1209-2325-1111122233333',
        'exercises': [
          {
            'id': 'supino',
            'sets': [
              {'amount': 10, 'weight': 12, 'completed': true},
              {'amount': 10, 'weight': 12, 'completed': true},
              {'amount': 10, 'weight': 12, 'completed': true},
            ],
          },
        ],
      },
    });
    final next = Map<String, Object?>.from(saved)
      ..['durationMilliseconds'] = 200000
      ..['effort'] = 7;

    await ActivityWorkoutUploadService(
      client: client,
    ).updateSession('alice', saved, next);

    final updated = (await store.load()).single;
    expect(updated['syncStatus'], 'uploaded');
    expect(updated['remoteWorkoutId'], 'remote-strength-workout');
    expect(updated['load'], 21);
    expect(updated['strengthVolumeKgReps'], 360);
    expect(updated['durationSeconds'], 200);
    expect(updated['completedSets'], 3);
    expect(updated['effort'], 7);
  });

  test('编辑远端力量训练后返回服务端计算的训练汇总', () async {
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        expect(request.method, 'PUT');
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'updatedAt': '2026-12-10T05:00:00Z',
              'load': 21,
              'hrSampleCount': 0,
              'strengthVolumeKgReps': 360,
              'durationSeconds': 200,
              'completedSets': 3,
              'effort': 7,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final original = {
      'clientRequestId': 'remote-only-strength-session',
      'remoteWorkoutId': 'remote-only-strength-workout',
      'remoteOnly': true,
    };
    final next = <String, Object?>{
      'heartRatePreview': [
        {'bpm': 111},
      ],
      'activityId': 'crossfit',
      'startedAt': '2026-12-10T04:44:24.678Z',
      'endedAt': '2026-12-10T04:47:33.494Z',
      'durationMilliseconds': 200000,
      'effort': 7,
      'completedSets': 3,
      'segments': [
        {
          'index': 0,
          'startAt': '2026-12-10T04:44:24.678Z',
          'endAt': '2026-12-10T04:47:33.494Z',
          'startReason': 'start',
          'endReason': 'finish',
        },
      ],
      'workout': {
        'name': 'Remote workout',
        'exercises': [
          {
            'id': 'supino',
            'sets': [
              {'amount': 10, 'weight': 12, 'completed': true},
              {'amount': 10, 'weight': 12, 'completed': true},
              {'amount': 10, 'weight': 12, 'completed': true},
            ],
          },
        ],
      },
    };

    await ActivityWorkoutUploadService(
      client: client,
    ).updateRemoteSession('alice', original, next);

    expect(next['syncStatus'], 'uploaded');
    expect(next['remoteWorkoutId'], 'remote-only-strength-workout');
    expect(next['load'], 21);
    expect(next['heartRatePreview'], isNull);
    expect(next['strengthVolumeKgReps'], 360);
    expect(next['durationSeconds'], 200);
    expect(next['completedSets'], 3);
    expect(next['effort'], 7);
  });
}
