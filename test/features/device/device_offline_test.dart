import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/device/application/device_controller.dart';
import 'package:new_jcvital/features/device/data/remote_device_repository.dart';
import 'package:new_jcvital/features/device/data/device_store.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'device_test_support.dart';

class OfflineGateway extends TestDeviceGateway {
  int reads = 0;
  @override
  Future<DeviceSnapshot> read(DeviceSnapshot device) async {
    reads++;
    return device.copyWith(
      connected: true,
      batteryPercent: 65,
      observedAt: DateTime.now(),
    );
  }
}

void main() {
  test(
    'switch during restore never reads the next account or falls back to cache',
    () async {
      var calls = 0;
      var lookups = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org'),
        tokenProvider: () async => ++lookups <= 3 ? 'alice' : 'bob',
        client: MockClient((request) async {
          calls++;
          return http.Response(
            '{"code":0,"data":{"items":[{"deviceId":"one"}]}}',
            200,
          );
        }),
      );
      addTearDown(api.close);
      final repo = RemoteDeviceRepository(
        api,
        MemoryDeviceStore(),
        cacheAccountId: 'alice',
      );
      await repo.cacheSnapshot(DeviceSnapshot.reference());
      await expectLater(
        repo.restore(),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'account_changed'),
        ),
      );
      expect(calls, 1);
    },
  );
  test(
    'unlink before restore clears the offline binding on cold start',
    () async {
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          expect(request.method, 'DELETE');
          return http.Response('{"code":0,"data":{}}', 200);
        }),
      );
      addTearDown(api.close);
      final store = MemoryDeviceStore();
      RemoteDeviceRepository fresh() =>
          RemoteDeviceRepository(api, store, cacheAccountId: 'alice');
      final band = DeviceSnapshot.reference();
      await fresh().cacheSnapshot(band);
      await fresh().unbind(band.id);
      expect(await fresh().restoreLocal(), isNull);
    },
  );
  test('offline snapshots are isolated by account and backend', () async {
    final store = MemoryDeviceStore();
    ApiClient api(String host) => ApiClient(
      baseUrl: Uri.parse('https://$host/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final production = api('example.org');
    final staging = api('staging.example.org');
    addTearDown(production.close);
    addTearDown(staging.close);
    final alice = RemoteDeviceRepository(
      production,
      store,
      cacheAccountId: 'alice',
    );
    await alice.cacheSnapshot(
      DeviceSnapshot.reference().copyWith(connected: true),
    );
    expect((await alice.restoreLocal())?.connected, isFalse);
    expect(
      await RemoteDeviceRepository(
        production,
        store,
        cacheAccountId: 'bob',
      ).restoreLocal(),
      isNull,
    );
    expect(
      await RemoteDeviceRepository(
        staging,
        store,
        cacheAccountId: 'alice',
      ).restoreLocal(),
      isNull,
    );
    expect((await alice.restore())?.id, DeviceSnapshot.reference().id);
  });

  for (final status in [401, 403]) {
    test('HTTP $status does not fall back to a cached binding', () async {
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((_) async => http.Response('{}', status)),
      );
      addTearDown(api.close);
      final repo = RemoteDeviceRepository(
        api,
        MemoryDeviceStore(),
        cacheAccountId: 'alice',
      );
      await repo.cacheSnapshot(DeviceSnapshot.reference());
      await expectLater(
        repo.restore(),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            status,
          ),
        ),
      );
    });
  }

  test('an empty cloud binding clears the offline snapshot', () async {
    var offline = false;
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((_) async {
        if (offline) throw http.ClientException('offline');
        return http.Response('{"code":0,"data":{"items":[]}}', 200);
      }),
    );
    addTearDown(api.close);
    final store = MemoryDeviceStore();
    final repo = RemoteDeviceRepository(api, store, cacheAccountId: 'alice');
    await repo.cacheSnapshot(DeviceSnapshot.reference());
    expect(await repo.restore(), isNull);
    expect(await repo.restoreLocal(), isNull);
    offline = true;
    final restarted = RemoteDeviceRepository(
      api,
      store,
      cacheAccountId: 'alice',
    );
    expect(await restarted.restoreLocal(), isNull);
    await expectLater(restarted.restore(), throwsA(isA<ApiException>()));
  });

  test(
    'cached bound band reads BLE before HTTP; upload failure keeps live state',
    () async {
      final gateway = OfflineGateway();
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((r) async {
          expect(
            gateway.reads,
            greaterThan(0),
            reason: 'BLE must not wait for internet',
          );
          throw http.ClientException('offline');
        }),
      );
      final store = MemoryDeviceStore();
      final repo = RemoteDeviceRepository(api, store, cacheAccountId: 'alice');
      await repo.cacheSnapshot(
        DeviceSnapshot.reference().copyWith(connected: false),
      );
      final controller = DeviceController(
        repository: repo,
        gateway: gateway,
        isDemo: false,
      );
      addTearDown(controller.dispose);
      addTearDown(api.close);
      await controller.refresh(throwOnFailure: true);
      expect(controller.device?.connected, isTrue);
      expect(controller.device?.batteryPercent, 65);
      expect(controller.error, isNull);
      final restarted = RemoteDeviceRepository(
        api,
        store,
        cacheAccountId: 'alice',
      );
      final cached = await restarted.restoreLocal();
      expect(
        cached?.connected,
        isFalse,
        reason: 'Do not cache a live connection claim',
      );
      expect(cached?.batteryPercent, 65);
      expect(cached?.transportId, isNotEmpty);
    },
  );
}
