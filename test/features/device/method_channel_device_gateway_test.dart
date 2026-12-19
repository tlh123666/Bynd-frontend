import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:new_jcvital/features/device/presentation/pages/device_pairing_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/device/data/device_gateways.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:new_jcvital/features/heart/data/heart_band_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('only valid MAC spellings are aliases', () {
    expect(sameBandIdentity('aa-bb-cc-dd-ee-ff', 'AABBCCDDEEFF'), isTrue);
    expect(sameBandIdentity('AA:BB:CC:DD:EE:FF', 'AA:BB-CC:DD:EE:FF'), isFalse);
    expect(sameBandIdentity('SN-123', 'SN123'), isFalse);
    expect(sameBandIdentity(' SN-123 ', 'SN-123'), isTrue);
    expect(sameBandIdentity(' ', ''), isFalse);
  });
  test('pairing diagnoses distinguish each failed stage in both languages', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final strings = lookupAppLocalizations(locale);
      final messages = {
        for (final code in [
          'permission_denied',
          'bluetooth_off',
          'unsupported_device',
          'service_discovery_failed',
          'characteristic_discovery_failed',
          'characteristic_missing',
          'connection_failed',
          'busy',
          'invalid_reply',
          'notification_failed',
          'identity_missing',
          'identity_mismatch',
          'connection_timeout',
          'disconnected',
          'http_409',
          'network_error',
          'http_401',
        ])
          pairingFailureMessage(strings, code),
      };
      expect(messages, hasLength(17));
      expect(messages, isNot(contains(null)));
      expect(pairingFailureMessage(strings, 'pair_cancelled'), isNull);
    }
  });
  const channel = MethodChannel('com.bynd/device_management');
  const gateway = MethodChannelDeviceGateway(channel: channel);
  final calls = <MethodCall>[];
  const address = 'AA:BB:CC:DD:EE:FF';
  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'scanDevices' => [
              {'deviceId': address, 'name': 'V5', 'rssi': -51},
            ],
            'connect' || 'readStatus' => {
              'deviceId': address,
              'serialNumber': address,
              'modelCode': 'V5',
              'firmwareVersion': '1.2.3',
              'batteryPercent': 0,
              'rssi': -51,
              'connected': true,
            },
            'capabilities' => {
              'restart': false,
              'eraseUnsyncedData': false,
              'installFirmware': false,
            },
            _ => null,
          };
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test(
    'scan and connection use the registered native contract and retain hardware identity',
    () async {
      final band = (await gateway.scan()).single;
      expect(band.transportId, address);
      expect(band.rssi, -51);
      final connected = await gateway.connect(band);
      expect(connected.serialNumber, address);
      expect(connected.transportId, address);
      expect(connected.modelCode, 'V5');
      expect(connected.batteryPercent, 0);
      expect(connected.lastSyncedAt, isNull);
      expect(calls.map((call) => call.method), ['scanDevices', 'connect']);
    },
  );
  test(
    'status refresh keeps cloud UUID separate from the local transport address',
    () async {
      final snapshot = DeviceSnapshot(
        id: 'cloud-uuid',
        serialNumber: address,
        transportId: address,
      );
      final updated = await gateway.read(snapshot);
      expect(updated.id, 'cloud-uuid');
      expect(updated.transportId, address);
      expect(updated.batteryPercent, 0);
      expect(updated.firmwareVersion, '1.2.3');
      expect(calls.single.arguments, {
        'deviceId': address,
        'serialNumber': address,
      });
    },
  );
  test(
    'iPhone uses its Bluetooth UUID for transport and the band MAC for identity',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const transport = '2D64B6F2-2D5B-42EF-8CD5-1A8FC197BDE7';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'scanDevices' => [
                {'deviceId': transport, 'name': 'JCV8B 9AC98D', 'rssi': -51},
              ],
              'connect' => {
                'deviceId': transport,
                'serialNumber': address,
                'batteryPercent': 0,
              },
              'readStatus' => {
                'deviceId': transport,
                'serialNumber': 'aabbccddeeff',
                'connected': true,
              },
              _ => null,
            };
          });
      final heart = NativeHeartBandGateway(channel: channel);
      expect(heart.supported, isTrue);
      final candidate = (await gateway.scan()).single;
      expect(candidate.name, 'JCV8B 9AC98D');
      expect(candidate.transportId, transport);
      final band = await gateway.connect(candidate);
      final refreshed = await gateway.read(band.copyWith(id: 'cloud-uuid'));
      expect(refreshed.id, 'cloud-uuid');
      expect(refreshed.transportId, transport);
      expect(refreshed.serialNumber, address);
      expect(refreshed.batteryPercent, 0);
      await heart.start(refreshed);
      expect(calls.last.arguments, {
        'deviceId': transport,
        'serialNumber': address,
        'durationSeconds': 30,
      });
    },
  );
  test('another bands identity cannot overwrite the bound device', () async {
    final snapshot = DeviceSnapshot(
      id: 'cloud-uuid',
      serialNumber: '11:22:33:44:55:66',
      transportId: address,
    );
    await expectLater(
      gateway.read(snapshot),
      throwsA(
        isA<DeviceFailure>().having((e) => e.code, 'code', 'identity_mismatch'),
      ),
    );
  });
  test(
    'permission and adapter failures remain actionable instead of claiming a missing SDK',
    () async {
      for (final code in [
        'permission_denied',
        'bluetooth_off',
        'location_disabled',
        'notification_failed',
        'service_discovery_failed',
        'characteristic_discovery_failed',
        'characteristic_missing',
        'connection_failed',
        'invalid_reply',
        'unsupported_device',
        'connection_timeout',
      ]) {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              channel,
              (_) async => throw PlatformException(code: code),
            );
        await expectLater(
          gateway.scan(),
          throwsA(isA<DeviceFailure>().having((e) => e.code, 'code', code)),
        );
      }
    },
  );
  test(
    'unsupported vendor writes are reported as unsupported capabilities',
    () async {
      for (final operation in DeviceOperationType.values) {
        expect(await gateway.supportsOperation(operation), false);
      }
    },
  );
  test(
    'a missing native driver reports firmware support as unavailable',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      expect(
        await gateway.supportsOperation(DeviceOperationType.firmwareUpdate),
        false,
      );
    },
  );
  test('firmware update cannot dispatch the data erasure command', () async {
    await expectLater(
      gateway.execute(
        const DeviceSnapshot(id: 'cloud-uuid', serialNumber: address),
        DeviceOperationType.firmwareUpdate,
      ),
      throwsArgumentError,
    );
    expect(calls, isEmpty);
  });
  test(
    'native scanning can be stopped and driver lifecycle can close cleanly',
    () async {
      await gateway.stopScan();
      await gateway.close();
      expect(calls.map((call) => call.method), ['stopScan', 'close']);
    },
  );

  test(
    'malformed native scan replies are not mistaken for an empty scan',
    () async {
      for (final reply in <Object?>[
        null,
        true,
        [null],
        [
          {'deviceId': '', 'rssi': -50},
        ],
        [
          {'deviceId': address, 'rssi': double.nan},
        ],
      ]) {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async => reply);
        await expectLater(
          gateway.scan(),
          throwsA(
            isA<DeviceFailure>().having((e) => e.code, 'code', 'invalid_reply'),
          ),
        );
      }
    },
  );

  test('invalid or stale status cannot replace a paired transport', () async {
    final device = DeviceSnapshot.reference();
    for (final value in <Map<String, dynamic>>[
      {'batteryPercent': double.infinity},
      {'rssi': 'unknown'},
      {'transportId': 'another-transport'},
      {'deviceId': 'another-transport'},
      {'serialNumber': 123},
      {'connected': 'true'},
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => {'serialNumber': device.serialNumber, ...value},
          );
      await expectLater(gateway.read(device), throwsA(isA<DeviceFailure>()));
    }
  });

  test(
    'unsupported firmware never opens an unregistered progress channel',
    () async {
      final release = FirmwareRelease(
        id: '1',
        version: '1',
        downloadUrl: Uri.https('example.invalid', '/fixture'),
        sha256: 'a' * 64,
        sizeBytes: 1,
      );
      await expectLater(
        gateway.installFirmware(
          DeviceSnapshot.reference(),
          release,
          (_) => fail('no progress expected'),
        ),
        throwsA(
          isA<DeviceFailure>().having(
            (e) => e.code,
            'code',
            'unsupported_operation',
          ),
        ),
      );
      expect(calls.map((e) => e.method), ['capabilities']);
    },
  );

  test(
    'native status can never override server ownership or binding time',
    () async {
      final device = DeviceSnapshot.reference().copyWith(bindingId: 'active');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => {
              'serialNumber': device.serialNumber,
              'bindingId': 'stale',
              'boundAt': '1999-01-01T00:00:00Z',
              'batteryPercent': 0,
            },
          );
      final result = await gateway.read(device);
      expect(result.bindingId, 'active');
      expect(result.boundAt, device.boundAt);
      expect(result.batteryPercent, 0);
    },
  );
}
