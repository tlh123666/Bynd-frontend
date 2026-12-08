import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/checkin_metrics_source.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';

Map<String, dynamic> _data(String path) {
  if (path.endsWith('/workouts')) {
    final date = DateTime.now().toUtc().toIso8601String();
    return {
      'items': [
        {
          'id': 'workout',
          'activityId': 'running',
          'startAt': date,
          'endAt': date,
          'activeSeconds': 2100,
          'elapsedSeconds': 2400,
        },
      ],
      'nextCursor': null,
    };
  }
  if (path.contains('/daily-summary')) {
    return {'sleepMinutes': 462, 'steps': 6240, 'activeMinutes': 99};
  }
  if (path.contains('/vitality/recovery/experience')) {
    return {'score': 57};
  }
  return {
    'id': 'm1',
    'groupId': 'g1',
    'authorUserId': 'u-me',
    'authorDisplayName': 'Camila',
    'content': 'ok',
    'createdAt': '2026-12-01T10:00:00Z',
    'isMine': true,
    'isRecalled': false,
    'canRecall': true,
    'mentionsMe': false,
    'items': <dynamic>[],
  };
}

({ApiClient api, List<http.Request> seen}) _mock() {
  final seen = <http.Request>[];
  final api = ApiClient(
    baseUrl: Uri.parse('https://example.org/api/v1'),
    tokenProvider: () async => 'test-token',
    client: MockClient((request) async {
      seen.add(request);
      return http.Response(
        jsonEncode({'code': 200, 'data': _data(request.url.path)}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  return (api: api, seen: seen);
}

void main() {
  test('markMessagesRead sends the required lastMessageId', () async {
    final m = _mock();
    addTearDown(m.api.close);
    final repo = RemoteCommunityRepository(m.api);
    await repo.markMessagesRead('g1', lastMessageId: 'm1');
    expect(m.seen.single.url.path, endsWith('/messages/read'));
    expect(jsonDecode(m.seen.single.body), {'lastMessageId': 'm1'});
  });

  test('sendMessage supports reply and mentions', () async {
    final m = _mock();
    addTearDown(m.api.close);
    final repo = RemoteCommunityRepository(m.api);
    final message = await repo.sendMessage(
      'g1',
      'hello',
      replyToMessageId: 'm0',
      mentionedUserIds: ['u-2'],
      mentionAll: true,
    );
    expect(message.id, 'm1');
    final body = jsonDecode(m.seen.single.body) as Map<String, dynamic>;
    expect(body['content'], 'hello');
    expect(body['replyToMessageId'], 'm0');
    expect(body['mentionedUserIds'], ['u-2']);
    expect(body['mentionAll'], true);
  });

  test('previously unbound community endpoints are wired', () async {
    final m = _mock();
    addTearDown(m.api.close);
    final repo = RemoteCommunityRepository(m.api);
    await repo.updateGroup('g1', name: 'Família');
    await repo.updateGroupVisibility('g1', visibility: 'private');
    await repo.dissolveGroup('g1');
    await repo.updateMembership('g1', remark: 'me');
    await repo.updateMemberRole('g1', 'u-2', role: 'admin');
    await repo.removeMember('g1', 'u-2');
    await repo.previewGroupInvite('g1', email: 'a@b.com');
    await repo.deleteMessage('g1', 'm1');
    await repo.createGroupGoal(
      'g1',
      title: 'Sono',
      category: 'sleep',
      metric: 'sleepMinutes',
      targetValue: 480,
      unit: 'min',
      startsAt: '2026-12-01',
    );
    await repo.updateGoalParticipation('g1', 'goal1', state: 'participating');
    await repo.updateGoalProgress('g1', 'goal1', currentValue: 100);
    await repo.endGroupGoal('g1', 'goal1');
    await repo.syncChallengeWorkouts('c1');
    await repo.messageNotifications();

    final calls = m.seen.map((r) => '${r.method} ${r.url.path}').toList();
    expect(calls[0], 'PATCH /api/v1/me/community/groups/g1');
    expect(calls[1], endsWith('/groups/g1/visibility'));
    expect(calls[2], 'DELETE /api/v1/me/community/groups/g1');
    expect(calls[3], endsWith('/groups/g1/membership'));
    expect(calls[4], endsWith('/members/u-2/role'));
    expect(calls[5], endsWith('/members/u-2'));
    expect(calls[6], endsWith('/invitations/preview'));
    expect(calls[7], endsWith('/messages/m1'));
    expect(calls[8], 'POST /api/v1/me/community/groups/g1/goals');
    expect(calls[9], endsWith('/goals/goal1/participation'));
    expect(calls[10], endsWith('/goals/goal1/progress'));
    expect(calls[11], endsWith('/goals/goal1/end'));
    expect(calls[12], endsWith('/challenges/c1/sync-workouts'));
    expect(calls[13], endsWith('/message-notifications'));
    expect(m.seen[6].url.queryParameters['email'], 'a@b.com');
  });

  test('check-in metrics come from real readings only', () async {
    final m = _mock();
    addTearDown(m.api.close);
    final metrics = await RemoteCheckinMetricsSource(
      m.api,
      timezone: () => 'America/Sao_Paulo',
    ).load('pt');
    expect(metrics[0].value, '7h42');
    expect(metrics[1].value, '57');
    expect(metrics[2].value, '6.240');
    expect(
      metrics[3].value,
      '35 min',
      reason:
          'Training comes from saved active session duration, not 99 daily active minutes',
    );
    final workoutRequest = m.seen.singleWhere(
      (r) => r.url.path.endsWith('/workouts'),
    );
    expect(workoutRequest.url.queryParameters['startDate'], isNotEmpty);
    expect(
      workoutRequest.url.queryParameters['endDate'],
      workoutRequest.url.queryParameters['startDate'],
    );
  });

  test('missing readings are never invented', () async {
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        if (request.url.path.contains('/daily-summary')) {
          return http.Response(
            jsonEncode({'code': 200, 'data': {}}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({'code': 403, 'message': 'premium'}),
          403,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);
    final metrics = await RemoteCheckinMetricsSource(
      api,
      timezone: () => 'America/Sao_Paulo',
    ).load('en');
    expect(metrics.every((m) => !m.hasValue), isTrue);
  });
}
