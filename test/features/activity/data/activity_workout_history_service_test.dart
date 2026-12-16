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
    expect(requestedUri?.queryParameters.containsKey('order'), isFalse);
    await ActivityWorkoutHistoryService(
      client: client,
    ).fetchRecentActivities(locale: 'pt_BR', limit: 4, frequent: true);
    expect(requestedUri?.queryParameters, {
      'order': 'frequent',
      'limit': '4',
      'locale': 'pt_BR',
    });
  });

  test('负荷趋势按本地时区请求，并解析基线区间', () async {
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
              'algorithmVersion': 2,
              'days': 7,
              'baselineDays': 28,
              'baselineValidDays': 28,
              'baselineScoredDays': 9,
              'normalLow': 200,
              'normalHigh': 500,
              'items': [
                {
                  'date': '2026-12-07',
                  'load': 270,
                  'scoredSessions': 1,
                  'unscoredSessions': 0,
                },
                {
                  'date': '2026-12-08',
                  'load': 300,
                  'scoredSessions': 0,
                  'unscoredSessions': 2,
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final trend = await ActivityWorkoutHistoryService(
      client: client,
    ).fetchLoadTrend();

    // 服务端按 timezone 算「本地日」，少了它跨时区的当天数据会错位。
    expect(requestedUri?.queryParameters['days'], '7');
    expect(requestedUri?.queryParameters['timezone'], isNotEmpty);
    expect(trend.normalLow, 200);
    expect(trend.normalHigh, 500);
    expect(trend.baselineValidDays, 28);
    expect(trend.baselineScoredDays, 9);
    expect(trend.items, hasLength(2));
    expect(trend.items.last.unscoredSessions, 2);

    await ActivityWorkoutHistoryService(
      client: client,
    ).fetchLoadTrend(days: 30, endDate: DateTime(2026, 10, 1));
    expect(requestedUri?.queryParameters['days'], '30');
    expect(requestedUri?.queryParameters['endDate'], '2026-10-01');
  });

  test('基线未成形时区间为 null，而不是 0', () async {
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'algorithmVersion': 2,
              'days': 7,
              'baselineDays': 28,
              'baselineValidDays': 3,
              'baselineScoredDays': 0,
              // 服务端在基线不足时直接省略这两个字段（omitempty）。
              'items': [
                {
                  'date': '2026-12-08',
                  'load': 0,
                  'scoredSessions': 0,
                  'unscoredSessions': 0,
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    final trend = await ActivityWorkoutHistoryService(
      client: client,
    ).fetchLoadTrend();

    // null 会走「基线建设中」分支，0 会被画成 0–0 的区间带，两者不能混。
    expect(trend.normalLow, isNull);
    expect(trend.normalHigh, isNull);
  });

  test('日期为 0 的区间保留为 0，不被当成缺失值', () async {
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'algorithmVersion': 2,
              'days': 7,
              'baselineDays': 28,
              'baselineValidDays': 28,
              'baselineScoredDays': 7,
              'normalLow': 0,
              'normalHigh': 0,
              'items': <Map<String, Object?>>[],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    final trend = await ActivityWorkoutHistoryService(
      client: client,
    ).fetchLoadTrend();

    expect(trend.normalLow, 0);
    expect(trend.normalHigh, 0);
  });

  test('缺少 date 的日条目视为响应损坏，不静默丢弃', () async {
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'algorithmVersion': 2,
              'days': 7,
              'baselineDays': 28,
              'baselineValidDays': 28,
              'baselineScoredDays': 7,
              'items': [
                {'load': 270, 'scoredSessions': 1, 'unscoredSessions': 0},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    // 静默跳过会让柱状图少一根却仍显示"7 天"，对不上日期轴的坑更难查。
    await expectLater(
      ActivityWorkoutHistoryService(client: client).fetchLoadTrend(),
      throwsA(isA<FormatException>()),
    );
  });

  test('历史列表解析每条训练的负荷，缺失时保持 null', () async {
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'items': [
                {
                  'id': 'scored',
                  'activityId': 'corrida',
                  'startAt': '2026-12-01T10:00:00Z',
                  'endAt': '2026-12-01T10:30:00Z',
                  'activeSeconds': 1800,
                  'load': 210,
                },
                {
                  'id': 'legacy',
                  'activityId': 'caminhada',
                  'startAt': '2026-12-02T10:00:00Z',
                  'endAt': '2026-12-02T10:10:00Z',
                  'activeSeconds': 600,
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    final page = await ActivityWorkoutHistoryService(
      client: client,
    ).fetchPage();

    expect(page.items.first.load, 210);
    // 旧记录没有强度，必须是 null：当成 0 会让列表显示"零负荷训练"，
    // 也会让它进入趋势的已评分天数。
    expect(page.items.last.load, isNull);
  });

  test('轨迹预览一次请求取回抽稀副本，并带出原始点数', () async {
    final requestedUris = <Uri>[];
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestedUris.add(request.url);
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'items': [
                {
                  'seq': 0,
                  'segmentIndex': 0,
                  'routePartIndex': 0,
                  'recordedAt': '2026-12-01T10:00:00Z',
                  'latitude': -23.55,
                  'longitude': -46.63,
                  'qualityFlag': 'accepted',
                },
                {
                  'seq': 2999,
                  'segmentIndex': 0,
                  'routePartIndex': 0,
                  'recordedAt': '2026-12-01T10:50:00Z',
                  'latitude': -23.56,
                  'longitude': -46.62,
                  'qualityFlag': 'accepted',
                },
              ],
              'totalPoints': 3000,
              'sampled': true,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final route = await ActivityWorkoutHistoryService(
      client: client,
    ).fetchRoutePreview('workout-1', maxPoints: 400);

    // 一小时的跑步有三千多个点，按 100 一页要串行三十多次；预览必须只发一次。
    expect(requestedUris, hasLength(1));
    expect(requestedUris.single.queryParameters['maxPoints'], '400');
    expect(
      requestedUris.single.queryParameters.containsKey('pageSize'),
      isFalse,
    );
    expect(route.points, hasLength(2));
    expect(route.sampled, isTrue);
    expect(route.totalPoints, 3000);
  });

  test('全量轨迹仍按页拉取，直到 nextCursor 为空', () async {
    final requestedUris = <Uri>[];
    final client = ApiClient(
      baseUrl: Uri.parse('http://localhost/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        requestedUris.add(request.url);
        final second = request.url.queryParameters['cursor'] == 'offset:1';
        return http.Response(
          jsonEncode({
            'code': 200,
            'msg': 'OK',
            'data': {
              'items': [
                {
                  'seq': second ? 1 : 0,
                  'segmentIndex': 0,
                  'routePartIndex': 0,
                  'recordedAt': '2026-12-01T10:00:0${second ? 1 : 0}Z',
                  'latitude': -23.55,
                  'longitude': -46.63,
                  'qualityFlag': 'accepted',
                },
              ],
              'nextCursor': second ? null : 'offset:1',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final points = await ActivityWorkoutHistoryService(
      client: client,
    ).fetchRoutePoints('workout-1');

    expect(requestedUris, hasLength(2));
    expect(requestedUris.first.queryParameters['pageSize'], '100');
    expect(
      requestedUris.first.queryParameters.containsKey('maxPoints'),
      isFalse,
    );
    expect(points, hasLength(2));
  });
}
