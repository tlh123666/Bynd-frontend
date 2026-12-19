import 'dart:async';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/device/application/device_controller.dart';
import 'package:new_jcvital/features/device/domain/device_gateway.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'device_test_support.dart';

class _ManagedGateway extends TestDeviceGateway
    implements ManagedDeviceGateway, DeviceOperationCapabilities {
  final pendingScan = Completer<List<DiscoveredBand>>();
  bool failConnect = false;
  bool failReads = false;
  int reads = 0;
  bool failReadAfterConnect = false;
  @override
  Future<List<DiscoveredBand>> scan() => pendingScan.future;
  @override
  Future<void> stopScan() async {
    if (!pendingScan.isCompleted) pendingScan.complete([]);
  }

  @override
  Future<void> close() => stopScan();
  @override
  Future<bool> supportsOperation(DeviceOperationType type) async => false;
  @override
  Future<DeviceSnapshot> connect(DiscoveredBand band) async {
    if (failConnect) {
      throw const DeviceFailure('Timeout', code: 'connection_timeout');
    }
    final result = await super.connect(band);
    if (failReadAfterConnect) failReads = true;
    return result;
  }

  @override
  Future<DeviceSnapshot> read(DeviceSnapshot device) {
    reads++;
    if (failReads) {
      throw const DeviceFailure('Disconnected', code: 'device_disconnected');
    }
    return super.read(device);
  }
}

class _LateRestore extends TestDeviceRepository {
  _LateRestore() : super(testDeviceStore());
  final pending = Completer<DeviceSnapshot?>();
  int telemetry = 0;
  @override
  Future<DeviceSnapshot?> restore() => pending.future;
  @override
  Future<void> saveTelemetry(DeviceSnapshot snapshot) async {
    telemetry++;
  }
}

class _InterruptedRepository extends TestDeviceRepository {
  _InterruptedRepository(this.driver) : super(testDeviceStore());
  final _ReconnectGateway driver;

  @override
  Future<DeviceSnapshot> bind(
    DeviceSnapshot connected, {
    required String requestId,
    String? replacingDeviceId,
    Future<bool> Function()? confirmSkipQuestionnaire,
  }) async {
    final result = await super.bind(
      connected,
      requestId: requestId,
      replacingDeviceId: replacingDeviceId,
    );
    driver.lost!(connected.transportId!);
    return result;
  }
}

class _ReconnectGateway extends _ManagedGateway
    implements ReconnectingDeviceGateway {
  void Function(String)? lost;
  int attempts = 0;
  String? failure;
  void Function()? ready;
  @override
  void listenForDisconnect(
    void Function(String)? listener, {
    void Function()? onBluetoothReady,
  }) {
    lost = listener;
    ready = onBluetoothReady;
  }

  @override
  Future<DeviceSnapshot> reconnect(DeviceSnapshot device) async {
    attempts++;
    if (failure != null) throw DeviceFailure('Unavailable', code: failure!);
    return device.copyWith(connected: true);
  }
}

void main() {
  for (final reason in ['dispose', 'account switch']) {
    testWidgets('late restore after $reason cannot open a BLE link', (
      tester,
    ) async {
      final repository = _LateRestore();
      final driver = _ReconnectGateway();
      final controller = DeviceController(
        repository: repository,
        gateway: driver,
        isDemo: false,
      );
      final pending = controller.initialize();
      await tester.pump();
      if (reason == 'dispose') {
        controller.dispose();
      } else {
        addTearDown(controller.dispose);
        final tokens = AuthTokenStore.instance;
        final previous = tokens.accessToken;
        addTearDown(() => tokens.setAccessToken(previous));
        tokens.setAccessToken('new-owner');
      }
      repository.pending.complete(DeviceSnapshot.reference());
      await pending;
      expect(driver.reads, 0);
      expect(repository.telemetry, 0);
      expect(controller.device, isNull);
    });
  }
  for (final failure in [
    'bluetooth_off',
    'permission_denied',
    'identity_mismatch',
  ]) {
    testWidgets('power recovery after $failure respects ownership', (
      tester,
    ) async {
      final driver = _ReconnectGateway();
      final controller = DeviceController(
        repository: TestDeviceRepository(testDeviceStore()),
        gateway: driver,
        isDemo: false,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      driver.failure = failure;
      driver.lost!(controller.device!.transportId!);
      for (final wait in [2, 5, 15, 60]) {
        await tester.pump(Duration(seconds: wait));
      }
      expect(driver.attempts, failure == 'bluetooth_off' ? 3 : 1);
      final previous = driver.attempts;
      driver.failure = null;
      driver.ready!();
      driver.ready!();
      await tester.pump(const Duration(seconds: 2));
      expect(
        driver.attempts,
        previous + (failure == 'identity_mismatch' ? 0 : 1),
      );
      expect(controller.device!.connected, failure != 'identity_mismatch');
    });
  }

  testWidgets(
    'late disconnect after account change cannot update the old owner',
    (tester) async {
      final driver = _ReconnectGateway();
      final controller = DeviceController(
        repository: TestDeviceRepository(testDeviceStore()),
        gateway: driver,
        isDemo: false,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      final before = controller.device!;
      final tokens = AuthTokenStore.instance;
      final previous = tokens.accessToken;
      addTearDown(() => tokens.setAccessToken(previous));
      tokens.setAccessToken('other-account');
      driver.lost!(before.transportId!);
      await tester.pump(const Duration(seconds: 3));
      expect(controller.device, same(before));
      expect(driver.attempts, 0);
    },
  );

  testWidgets('ten link losses schedule exactly one reconnect each', (
    tester,
  ) async {
    final gateway = _ReconnectGateway();
    final controller = DeviceController(
      repository: TestDeviceRepository(testDeviceStore()),
      gateway: gateway,
      isDemo: false,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final id = controller.device!.transportId!;
    for (var cycle = 1; cycle <= 10; cycle++) {
      gateway.lost!(id);
      gateway.lost!(id);
      await tester.pump(const Duration(seconds: 2));
      expect(controller.device!.connected, isTrue);
      expect(controller.device!.transportId, id);
      expect(gateway.attempts, cycle);
    }
    await tester.pump(const Duration(minutes: 1));
    expect(gateway.attempts, 10);
  });

  testWidgets('link loss during server bind retains ownership and retries', (
    tester,
  ) async {
    final driver = _ReconnectGateway();
    final controller = DeviceController(
      repository: _InterruptedRepository(driver),
      gateway: driver,
      isDemo: false,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.pair(
      const DiscoveredBand(transportId: 'new-band', name: 'JCV8B', rssi: -44),
    );
    expect(controller.device!.transportId, 'new-band');
    expect(controller.device!.connected, false);
    await tester.pump(const Duration(seconds: 2));
    expect(controller.device!.connected, true);
    expect(driver.attempts, 1);
  });

  for (final mode in [
    'recover',
    'mismatch',
    'unbind',
    'dispose',
    'limit',
    'account',
    'permission',
  ]) {
    testWidgets('automatic reconnect: $mode', (tester) async {
      final gateway = _ReconnectGateway();
      final controller = DeviceController(
        repository: TestDeviceRepository(testDeviceStore()),
        gateway: gateway,
        isDemo: false,
      );
      await controller.initialize();
      final id = controller.device!.transportId!;
      gateway.lost!('different');
      expect(controller.device!.connected, true);
      gateway.lost!(id);
      gateway.lost!(id);
      expect(controller.device!.connected, false);
      gateway.failure = mode == 'mismatch'
          ? 'identity_mismatch'
          : 'connection_timeout';
      if (mode == 'account') {
        final tokens = AuthTokenStore.instance;
        final previous = tokens.accessToken;
        addTearDown(() => tokens.setAccessToken(previous));
        tokens.setAccessToken('another-account');
      }
      if (mode == 'permission') gateway.failure = 'permission_denied';
      if (mode == 'dispose') {
        controller.dispose();
        expect(gateway.lost, isNull);
      } else {
        addTearDown(controller.dispose);
      }
      if (mode == 'unbind') await controller.unpair();
      await tester.pump(const Duration(seconds: 2));
      if (mode == 'recover') gateway.failure = null;
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 15));
      await tester.pump(const Duration(minutes: 1));
      expect(gateway.attempts, switch (mode) {
        'recover' => 2,
        'mismatch' || 'permission' => 1,
        'limit' => 3,
        _ => 0,
      });
      if (mode == 'recover') expect(controller.device!.connected, true);
    });
  }

  test(
    'failed connection keeps the binding but clears stale link state',
    () async {
      final repository = TestDeviceRepository(testDeviceStore());
      final controller = DeviceController(
        repository: repository,
        gateway: _ManagedGateway()..failConnect = true,
        isDemo: false,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      final previous = controller.device!;
      await expectLater(
        controller.pair(
          const DiscoveredBand(
            transportId: 'another',
            name: 'JCV8B 9AC98D',
            rssi: -45,
          ),
        ),
        throwsA(
          isA<DeviceFailure>().having(
            (e) => e.code,
            'code',
            'connection_timeout',
          ),
        ),
      );
      expect(controller.device!.connected, false);
      expect((await repository.restore())!.id, previous.id);
      expect(controller.busy, false);
    },
  );

  test('cancelled native scan releases controller busy state', () async {
    final gateway = _ManagedGateway();
    final controller = DeviceController(
      repository: TestDeviceRepository(testDeviceStore()),
      gateway: gateway,
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final scan = controller.scan();
    expect(controller.busy, true);
    await controller.stopScan();
    expect(await scan, isEmpty);
    expect(controller.busy, false);
  });
  test(
    'unsupported hardware command never creates a cloud operation or sends a write',
    () async {
      final repository = TestDeviceRepository(testDeviceStore()),
          gateway = _ManagedGateway();
      final controller = DeviceController(
        repository: repository,
        gateway: gateway,
        isDemo: true,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await expectLater(
        controller.perform(DeviceOperationType.eraseData),
        throwsA(
          isA<DeviceFailure>().having(
            (e) => e.code,
            'code',
            'unsupported_operation',
          ),
        ),
      );
      expect(repository.begun, 0);
      expect(gateway.commands, 0);
      expect(controller.busy, false);
    },
  );
  test(
    'failed single-GATT replacement cannot leave a false connected status on previous band',
    () async {
      final repository = TestDeviceRepository(testDeviceStore())
        ..failBind = true;
      final gateway = _ManagedGateway()..failReadAfterConnect = true;
      final controller = DeviceController(
        repository: repository,
        gateway: gateway,
        isDemo: false,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      final previous = controller.device!;
      await expectLater(
        controller.pair(
          const DiscoveredBand(transportId: 'another', name: 'V5', rssi: -55),
        ),
        throwsA(isA<DeviceFailure>()),
      );
      expect(controller.device!.serialNumber, previous.serialNumber);
      expect(controller.device!.connected, false);
      expect((await repository.restore())!.serialNumber, previous.serialNumber);
    },
  );
}
