import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/device/data/device_store.dart';
import 'package:new_jcvital/features/device/data/remote_device_repository.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';

void main() {
  test('pairing keeps the canonical serial for workout uploads', () async {
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'alice',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'code': 200,
            'data': {
              'deviceId': 'cloud',
              'serialNumber': 'AABBCC9AC98D',
              'bindingId': 'binding2',
              'boundAt': '2026-10-01T12:00:00Z',
            },
          }),
          200,
        ),
      ),
    );
    addTearDown(api.close);
    final bound = await RemoteDeviceRepository(api, MemoryDeviceStore()).bind(
      DeviceSnapshot.reference().copyWith(
        serialNumber: 'AA:BB:CC:9A:C9:8D',
        transportId: 'ios-uuid',
      ),
      requestId: 'req',
    );
    expect(bound.serialNumber, 'AABBCC9AC98D');
    expect(bound.transportId, 'ios-uuid');
    final cached = DeviceSnapshot.fromJson(
      bound.copyWith(connected: false).toJson(),
    );
    expect(cached.bindingId, 'binding2');
    expect(cached.boundAt, DateTime.utc(2026, 10, 1, 12));
  });

  for (final mode in ['lost', 'switched', 'mismatch', 'empty']) {
    test('binding confirmation: $mode', () async {
      var owner = 'first';
      final sent = <String>[];
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.test/api/v1'),
        tokenProvider: () async => owner,
        client: MockClient((r) async {
          sent.add(r.body);
          if (mode == 'switched') owner = 'next';
          if (mode == 'empty') return http.Response('{}', 200);
          if (mode != 'mismatch' && sent.length == 1) {
            throw http.ClientException('lost');
          }
          return http.Response(
            jsonEncode({
              'data': {
                'deviceId': 'cloud',
                'bindingId': 'bound',
                'serialNumber': mode == 'mismatch' ? 'SN123' : 'SN-123',
              },
            }),
            200,
          );
        }),
      );
      addTearDown(api.close);
      final store = MemoryDeviceStore();
      final repo = RemoteDeviceRepository(api, store, cacheAccountId: 'first');
      final pending = repo.bind(
        DeviceSnapshot.reference().copyWith(serialNumber: 'SN-123'),
        requestId: 'once',
      );
      if (mode == 'lost') {
        expect((await pending).bindingId, 'bound');
        expect(sent, hasLength(2));
        expect(sent.first, sent.last);
        expect((await repo.restoreLocal())?.id, 'cloud');
      } else {
        await expectLater(pending, throwsA(isA<ApiException>()));
        expect(sent, hasLength(mode == 'empty' ? 2 : 1));
        expect(store.values, isEmpty);
      }
    });
  }

  for (final mode in [
    'skip',
    'cancel',
    'completed',
    'switch',
    'conflict',
    'retryFailed',
  ]) {
    test('binding questionnaire recovery: $mode', () async {
      var token = 'alice';
      var attempts = 0, prompts = 0, skips = 0, checks = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => token,
        client: MockClient((r) async {
          http.Response ok(Map<String, Object> data) =>
              http.Response(jsonEncode({'code': 200, 'data': data}), 200);
          switch (r.url.path) {
            case '/api/v1/me/devices/bind':
              attempts++;
              expect(jsonDecode(r.body)['clientRequestId'], 'req');
              if (mode == 'conflict') {
                return http.Response('{"code":100009}', 409);
              }
              if (attempts == 1 || mode == 'retryFailed') {
                return http.Response('{"code":100002}', 400);
              }
              return ok({'deviceId': 'paired'});
            case '/api/v1/me/guidance/body-foundations':
              checks++;
              return ok({
                'questionnaire': {
                  'status': mode == 'completed' ? 'completed' : 'not_started',
                },
              });
            case '/api/v1/me/guidance/body-foundations/questionnaire/skip':
              skips++;
              return ok({'status': 'skipped'});
            default:
              throw StateError('unexpected request');
          }
        }),
      );
      addTearDown(api.close);
      final result = RemoteDeviceRepository(api, MemoryDeviceStore()).bind(
        DeviceSnapshot.reference(),
        requestId: 'req',
        confirmSkipQuestionnaire: () async {
          prompts++;
          if (mode == 'switch') token = 'bob';
          return mode != 'cancel';
        },
      );
      if (mode == 'skip') {
        expect((await result).id, 'paired');
      } else if (mode == 'cancel') {
        await expectLater(
          result,
          throwsA(
            isA<DeviceFailure>().having(
              (e) => e.code,
              'code',
              'pair_cancelled',
            ),
          ),
        );
      } else {
        await expectLater(
          result,
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              mode == 'switch'
                  ? 'account_changed'
                  : mode == 'conflict'
                  ? 'http_409'
                  : 'http_400',
            ),
          ),
        );
      }
      expect(checks, mode == 'conflict' ? 0 : 1);
      expect(prompts, mode == 'completed' || mode == 'conflict' ? 0 : 1);
      expect(skips, mode == 'skip' || mode == 'retryFailed' ? 1 : 0);
      expect(attempts, 1 + skips);
    });
  }

  test('未登录和过期会话会返回明确错误', () async {
    var requests = 0;
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => null,
      client: MockClient((r) async {
        requests++;
        return http.Response('{}', 401);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.request('GET', '/me/devices'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'authentication_required',
        ),
      ),
    );
    expect(requests, 0);
    final expired = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((r) async => http.Response('{}', 401)),
    );
    addTearDown(expired.close);
    await expectLater(
      expired.request('GET', '/me/devices'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'authentication_required',
        ),
      ),
    );
  });
  test('未发送成功的硬件回执刷新时重发，物理命令不会重放', () async {
    final store = MemoryDeviceStore();
    final paths = <String>[];
    var failReceipt = true;
    ApiClient makeApi() => ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer test-token');
        paths.add('${request.method} ${request.url.path}');
        if (request.method == 'PATCH') {
          return failReceipt
              ? http.Response('{"code":500}', 500)
              : http.Response('{"code":0,"data":{}}', 200);
        }
        return http.Response(
          jsonEncode({
            'code': 0,
            'data': {'items': []},
          }),
          200,
        );
      }),
    );
    final first = RemoteDeviceRepository(makeApi(), store);
    const operation = DeviceOperation(
      id: 'operation-id',
      type: DeviceOperationType.restart,
      status: 'pending',
    );
    await expectLater(
      first.finishOperation(
        DeviceSnapshot.reference(),
        operation,
        succeeded: true,
      ),
      throwsA(isA<ApiException>()),
    );
    first.close();
    failReceipt = false;
    final second = RemoteDeviceRepository(makeApi(), store);
    addTearDown(second.close);
    expect(await second.restore(), isNull);
    expect(paths.where((path) => path.startsWith('PATCH')).length, 2);
    expect(paths.where((path) => path.startsWith('POST')), isEmpty);
    expect(jsonDecode(store.values['bynd.device.receipts.v1']!), isEmpty);
  });
}
