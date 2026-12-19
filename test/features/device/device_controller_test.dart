import 'dart:async';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/device/application/device_controller.dart';
import 'package:new_jcvital/features/device/data/demo_device_repository.dart';
import 'package:new_jcvital/features/device/data/device_gateways.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'device_test_support.dart';

class _RefreshFailRepository extends TestDeviceRepository {
  _RefreshFailRepository(super.store);
  bool failRefresh = false;
  @override
  Future<DeviceSnapshot?> restore() {
    if (failRefresh) throw StateError('offline');
    return super.restore();
  }
}

class _IosDeviceGateway extends TestDeviceGateway {
  @override
  Future<DeviceSnapshot> connect(DiscoveredBand band) async => DeviceSnapshot(
    id: band.transportId,
    serialNumber: 'AABBCCDDEEFF',
    transportId: band.transportId,
    connected: true,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('account change during BLE connection cancels before binding', () async {
    final tokens = AuthTokenStore.instance;
    final original = tokens.accessToken;
    addTearDown(() => tokens.setAccessToken(original));
    tokens.setAccessToken('first');
    final gateway = TestDeviceGateway();
    final repository = TestDeviceRepository(testDeviceStore());
    final controller = DeviceController(
      repository: repository,
      gateway: gateway,
      isDemo: false,
    );
    addTearDown(controller.dispose);
    final pending = controller.pair((await gateway.scan()).first);
    tokens.setAccessToken('second');
    await expectLater(
      pending,
      throwsA(
        isA<DeviceFailure>().having((e) => e.code, 'code', 'account_changed'),
      ),
    );
    expect(gateway.disconnects, 1);
    expect(controller.device, isNull);
  });
  test('pairing on iPhone retains the same band cloud identity', () async {
    final repository = TestDeviceRepository(testDeviceStore());
    final previous = await repository.bind(
      const DeviceSnapshot(id: 'previous', serialNumber: 'AA:BB:CC:DD:EE:FF'),
      requestId: 'android-original',
    );
    final controller = DeviceController(
      repository: repository,
      gateway: _IosDeviceGateway(),
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    const transportId = '2D64B6F2-2D5B-42EF-8CD5-1A8FC197BDE7';
    await controller.pair(
      const DiscoveredBand(transportId: transportId, name: 'V8', rssi: -52),
    );
    expect(controller.device!.id, previous.id);
    expect(controller.device!.serialNumber, previous.serialNumber);
    expect(controller.device!.transportId, transportId);
  });
  test('history imports share the band and release it after failure', () async {
    final controller = DeviceController(
      repository: TestDeviceRepository(testDeviceStore()),
      gateway: TestDeviceGateway(),
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final result = Completer<int>();
    final sync = controller.syncHealthHistory('Syncing band', (band) {
      expect(band.id, controller.device!.id);
      return result.future;
    });
    expect(controller.busy, isTrue);
    await expectLater(
      controller.syncHealthHistory('Syncing band', (_) async => 0),
      throwsA(isA<DeviceFailure>()),
    );
    final error = StateError('partial upload');
    final failed = expectLater(sync, throwsA(same(error)));
    result.completeError(error);
    await failed;
    expect(controller.busy, isFalse);
    expect(controller.healthHistoryRevision, 1);
    expect(
      await controller.syncHealthHistory('Syncing band', (_) async => 1),
      1,
    );
    expect(controller.healthHistoryRevision, 2);
  });
  test('换绑失败保留旧设备，并关闭刚连上的新设备', () async {
    final repository = TestDeviceRepository(testDeviceStore())..failBind = true;
    final gateway = TestDeviceGateway();
    final controller = DeviceController(
      repository: repository,
      gateway: gateway,
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final previous = controller.device;
    await expectLater(
      controller.pair((await gateway.scan()).first),
      throwsA(isA<DeviceFailure>()),
    );
    expect(controller.device, previous);
    expect((await repository.restore())!.serialNumber, previous!.serialNumber);
    expect(gateway.disconnects, 1);
  });
  test('解绑后的空状态和重新配对可以恢复', () async {
    final store = testDeviceStore();
    final controller = DeviceController(
      repository: TestDeviceRepository(store),
      gateway: TestDeviceGateway(),
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.unpair();
    expect(await DemoDeviceRepository(store).restore(), isNull);
    await controller.pair((await controller.gateway.scan()).first);
    expect(
      (await DemoDeviceRepository(store).restore())!.serialNumber,
      '7B0082 1901',
    );
  });
  test('硬件失败写入失败回执，不会记录成功', () async {
    final repository = TestDeviceRepository(testDeviceStore());
    final gateway = TestDeviceGateway()..failCommand = true;
    final controller = DeviceController(
      repository: repository,
      gateway: gateway,
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await expectLater(
      controller.perform(DeviceOperationType.restart),
      throwsA(isA<DeviceFailure>()),
    );
    expect(repository.operations.values.single.status, 'failed');
    expect(controller.busy, isFalse);
    expect(controller.error, 'A pulseira não respondeu.');
  });
  test('固件升级电量不足时不会启动操作或传输', () async {
    final repository = TestDeviceRepository(testDeviceStore());
    final gateway = TestDeviceGateway();
    final controller = DeviceController(
      repository: repository,
      gateway: gateway,
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    controller.device = controller.device!.copyWith(batteryPercent: 29);
    final release = FirmwareRelease(
      id: 'release',
      version: '2.4.2',
      downloadUrl: Uri.parse('https://example.org/firmware.bin'),
      sha256: 'a' * 64,
      sizeBytes: 1024,
    );
    await expectLater(
      controller.perform(DeviceOperationType.firmwareUpdate, release: release),
      throwsA(
        isA<DeviceFailure>().having((e) => e.code, 'code', 'battery_low'),
      ),
    );
    expect(repository.begun, 0);
    expect(gateway.installations, 0);
  });
  test('执行中连点不会重复发送物理命令', () async {
    final gateway = TestDeviceGateway()..holdCommand = Completer<void>();
    final repository = TestDeviceRepository(testDeviceStore());
    final controller = DeviceController(
      repository: repository,
      gateway: gateway,
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final first = controller.perform(DeviceOperationType.restart);
    await Future<void>.delayed(Duration.zero);
    await expectLater(
      controller.perform(DeviceOperationType.restart),
      throwsA(isA<DeviceFailure>().having((e) => e.code, 'code', 'busy')),
    );
    gateway.holdCommand!.complete();
    await first;
    expect(gateway.commands, 1);
    expect(repository.begun, 1);
  });
  test('缺失原生驱动不会回退为模拟扫描成功', () async {
    const gateway = MethodChannelDeviceGateway(
      channel: MethodChannel('test/missing_device_driver'),
    );
    await expectLater(
      gateway.scan(),
      throwsA(
        isA<DeviceFailure>().having(
          (e) => e.code,
          'code',
          'unsupported_platform',
        ),
      ),
    );
  });
  test('显式刷新失败时向调用方报告并保留先前设备', () async {
    final repository = _RefreshFailRepository(testDeviceStore());
    final controller = DeviceController(
      repository: repository,
      gateway: TestDeviceGateway(),
      isDemo: false,
    );
    addTearDown(controller.dispose);
    await controller.refresh(throwOnFailure: true);
    final previous = controller.device;
    expect(previous, isNotNull);
    repository.failRefresh = true;
    await expectLater(
      controller.refresh(throwOnFailure: true),
      throwsStateError,
    );
    expect(controller.device, same(previous));
    expect(controller.error, isNotNull);
    expect(controller.loading, isFalse);
  });
}
