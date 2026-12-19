import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_session.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/device/data/band_history_upload.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/auth_fakes.dart' show MemoryAccessStorage;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const device = DeviceSnapshot(
    id: 'id',
    serialNumber: 'serial',
    connected: true,
    transportId: 'ble',
  );
  late AuthSession session;
  late ApiClient client;
  late List<int> requests;
  late http.Response Function(int) respond;
  BandHistoryUpload start() =>
      BandHistoryUpload(client, session, session.accessToken!, device, 'steps');
  Future<void> send(BandHistoryUpload upload, int value) async {
    await upload.send(
      '/me/health-data/batches',
      body: {
        'records': [value],
      },
      partialCode: 'partial_step_sync',
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    session = AuthSession(storage: MemoryAccessStorage());
    await session.setAccessToken('accountA');
    requests = [];
    respond = (_) =>
        http.Response('{"data":{"acceptedCount":1,"rejectedCount":0}}', 200);
    client = ApiClient(
      baseUrl: Uri.parse('https://example.test'),
      tokenProvider: () async => session.accessToken,
      client: MockClient((r) async {
        final value =
            (jsonDecode(r.body)['records'] ?? jsonDecode(r.body)['samples'])[0]
                as int;
        requests.add(value);
        return respond(value);
      }),
    );
  });
  test(
    'invalid negative counts never acknowledge an incomplete upload',
    () async {
      respond = (_) =>
          http.Response('{"data":{"accepted":2,"duplicated":-1}}', 200);
      final upload = start();
      await expectLater(
        upload.send(
          '/me/heart-rate/samples',
          body: {
            'samples': [1],
          },
          partialCode: 'partial_sync',
        ),
        throwsA(isA<ApiException>()),
      );
      expect(
        (await SharedPreferences.getInstance()).containsKey(upload.key),
        isFalse,
      );
    },
  );
  test('timeout and HTML gateway failure retry the same payload', () async {
    final ok = respond;
    respond = (v) {
      if (requests.length == 1) throw TimeoutException('slow');
      if (requests.length == 2) return http.Response('<html>', 503);
      return ok(v);
    };
    await send(start(), 4);
    expect(requests, [4, 4, 4]);
  });
  test('retries stop at three and validation failures are final', () async {
    respond = (_) => http.Response('', 502);
    await expectLater(send(start(), 3), throwsA(isA<ApiException>()));
    respond = (_) => http.Response('{}', 422);
    await expectLater(send(start(), 5), throwsA(isA<ApiException>()));
    respond = (_) => http.Response('', 429, headers: {'retry-after': '120'});
    await expectLater(send(start(), 6), throwsA(isA<ApiException>()));
    expect(requests, [3, 3, 3, 5, 6]);
  });
  test(
    'account switches invalidate pending work and isolate progress',
    () async {
      final old = start();
      await send(old, 1);
      await session.signOut();
      await session.setAccessToken('accountB');
      await expectLater(send(old, 2), throwsA(isA<ApiException>()));
      await send(start(), 1);
      await session.signOut();
      await session.setAccessToken('accountA');
      await expectLater(send(old, 2), throwsA(isA<ApiException>()));
      expect(requests, [1, 1]);
    },
  );
  test(
    'cold restart reloads persisted confirmations without raw values',
    () async {
      final first = start();
      await send(first, 92138);
      final prefs = await SharedPreferences.getInstance();
      final persisted = prefs.getStringList(first.key)!;
      expect(persisted.single, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(first.key, isNot(contains('accountA')));
      SharedPreferences.setMockInitialValues({first.key: persisted});
      final resumed = start();
      await send(resumed, 92138);
      await send(resumed, 92139);
      expect(requests, [92138, 92139]);
      await resumed.finish();
      expect(
        (await SharedPreferences.getInstance()).containsKey(first.key),
        isFalse,
      );
    },
  );
  test('same device rebound gets fresh checkpoints', () async {
    await send(start(), 1);
    final rebound = BandHistoryUpload(
      client,
      session,
      session.accessToken!,
      device.copyWith(bindingId: 'new', boundAt: DateTime.utc(2026, 11, 1)),
      'steps',
    );
    await send(rebound, 1);
    expect(requests, [1, 1]);
  });
  for (final status in [429, 500, 502, 503, 504]) {
    test('retry a transient $status and checkpoint only its success', () async {
      final ok = respond;
      respond = (v) => requests.length == 1
          ? http.Response('<html>', status, headers: {'retry-after': '0'})
          : ok(v);
      await send(start(), 7);
      await send(start(), 7);
      expect(requests, [7, 7]);
    });
  }

  test('partial acknowledgements remain pending after restart', () async {
    final ok = respond;
    respond = (_) =>
        http.Response('{"data":{"acceptedCount":0,"rejectedCount":1}}', 200);
    await expectLater(send(start(), 2), throwsA(isA<ApiException>()));
    respond = ok;
    await send(start(), 2);
    expect(requests, [2, 2]);
  });

  tearDown(() async {
    client.close();
    await session.signOut();
    session.dispose();
  });
  test(
    'resumes after interruption and never checkpoints a missing acknowledgement',
    () async {
      final first = start();
      await send(first, 1);
      final ok = respond;
      respond = (_) => http.Response('{}', 200);
      await expectLater(send(first, 2), throwsA(isA<ApiException>()));
      respond = ok;
      final resumed = start();
      await send(resumed, 1);
      await send(resumed, 2);
      await resumed.finish();
      await send(start(), 1);
      expect(requests, [1, 2, 2, 1]);
    },
  );
}
