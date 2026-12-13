import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/core/auth/auth_session.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:new_jcvital/features/heart/application/heart_recording_controller.dart';
import '../../support/auth_fakes.dart' show MemoryAccessStorage;
import 'heart_test_support.dart';

const device = DeviceSnapshot(
  id: 'cloud-id',
  serialNumber: 'B1',
  transportId: 'BLE-ID',
  connected: true,
);

class LateStartGateway extends FakeHeartGateway {
  final firstStart = Completer<void>();
  @override
  Future<void> start(DeviceSnapshot device) async {
    startedDevices.add(device);
    if (startedDevices.length == 1) {
      await firstStart.future;
    } else {
      emit({'event': 'ecg_started'});
    }
  }
}

void main() {
  test('a change in waveform modality discards the capture', () async {
    final repo = MemoryHeartRepository();
    final gateway = FakeHeartGateway();
    final controller = HeartRecordingController(
      repository: repo,
      gateway: gateway,
      device: device,
    );
    addTearDown(controller.dispose);
    await controller.start();
    gateway.emit({
      'event': 'ecg_waveform',
      'waveformKind': 'ppg',
      'samples': [1, 4, 1],
    });
    gateway.emit({
      'event': 'ecg_waveform',
      'waveformKind': 'unknown',
      'samples': [2, 1, 5],
    });
    await Future<void>.delayed(Duration.zero);
    expect(controller.errorCode, 'mixed_waveform');
    expect(controller.samples, isEmpty);
    expect(repo.payloads, isEmpty);
  });

  test(
    'a native weak signal discards the iOS waveform and metric values',
    () async {
      final repo = MemoryHeartRepository();
      final gateway = FakeHeartGateway();
      final controller = HeartRecordingController(
        repository: repo,
        gateway: gateway,
        device: device,
      );
      addTearDown(controller.dispose);
      await controller.start();
      gateway.emit({
        'event': 'ecg_waveform',
        'waveformKind': 'ppg',
        'samples': [2, 4, 1],
      });
      gateway.emit({'event': 'ecg_metrics', 'hrv': 42});
      gateway.emit({'event': 'ecg_failed', 'code': 'weak_signal'});
      await Future<void>.delayed(Duration.zero);
      expect(controller.errorCode, 'weak_signal');
      expect(controller.samples, isEmpty);
      expect(controller.metrics, isEmpty);
      expect(repo.payloads, isEmpty);
    },
  );
  test(
    'a cancelled start returning late cannot stop its replacement',
    () async {
      final gateway = LateStartGateway();
      final c = HeartRecordingController(
        repository: MemoryHeartRepository(),
        gateway: gateway,
        device: device,
      );
      addTearDown(c.dispose);
      final oldStart = c.start();
      await Future<void>.delayed(Duration.zero);
      await c.cancel();
      await c.start();
      final stops = gateway.stops;
      gateway.firstStart.complete();
      await oldStart;
      expect(gateway.stops, stops);
      expect(c.status, HeartRecordingStatus.starting);
    },
  );
  test(
    'drifting PPG with complete pulses saves the untouched raw samples',
    () async {
      final repo = MemoryHeartRepository(), gateway = FakeHeartGateway();
      final c = HeartRecordingController(
        repository: repo,
        gateway: gateway,
        device: device,
      );
      addTearDown(c.dispose);
      await c.start();
      final pulse = validCaptureWaveform();
      final raw = [
        for (var i = 0; i < pulse.length; i++) 1000000 + pulse[i] + i * 4,
      ];
      gateway.emit({
        'event': 'ecg_waveform',
        'waveformKind': 'ppg',
        'samples': raw,
      });
      gateway.emit({'event': 'ecg_completed', 'durationMillis': 30000});
      await Future<void>.delayed(Duration.zero);
      expect(c.status, HeartRecordingStatus.complete);
      expect(repo.payloads.single['samples'], raw);
      expect(repo.payloads.single.containsKey('sampleRateHz'), isFalse);
    },
  );
  test(
    'retry waits for old cancellation and uses the current device snapshot',
    () async {
      final repo = MemoryHeartRepository(), gateway = FakeHeartGateway();
      final c = HeartRecordingController(
        repository: repo,
        gateway: gateway,
        device: device,
      );
      addTearDown(c.dispose);
      await c.start();
      gateway.stopWait = Completer<void>();
      final cancel = c.cancel();
      const replacement = DeviceSnapshot(
        id: 'cloud-b',
        serialNumber: 'B2',
        transportId: 'NEW-BLE',
        connected: true,
      );
      final retry = c.start(device: replacement);
      await Future<void>.delayed(Duration.zero);
      expect(gateway.startedDevices.length, 1);
      gateway.stopWait!.complete();
      await cancel;
      await retry;
      expect(gateway.startedDevices.last.transportId, 'NEW-BLE');
      gateway.emit({
        'event': 'ecg_waveform',
        'samples': validCaptureWaveform(),
        'waveformKind': 'ppg',
      });
      gateway.emit({'event': 'ecg_completed', 'durationMillis': 30000});
      await Future<void>.delayed(Duration.zero);
      expect(repo.payloads.single['deviceSerial'], 'B2');
      expect(c.status, HeartRecordingStatus.complete);
    },
  );
  test(
    'immediate cancellation never starts native collection after an await',
    () async {
      final gateway = FakeHeartGateway();
      final c = HeartRecordingController(
        repository: MemoryHeartRepository(),
        gateway: gateway,
        device: device,
      );
      addTearDown(c.dispose);
      final start = c.start();
      await c.cancel();
      await start;
      expect(gateway.startedDevices, isEmpty);
      expect(c.status, HeartRecordingStatus.cancelled);
    },
  );
  test(
    'real waveform kind and fresh metrics are preserved; retry uses the same idempotency key',
    () async {
      final repo = MemoryHeartRepository()..failCreate = true,
          gateway = FakeHeartGateway();
      final c = HeartRecordingController(
        repository: repo,
        gateway: gateway,
        device: device,
      );
      addTearDown(c.dispose);
      await c.start();
      gateway.emit({
        'event': 'ecg_waveform',
        'samples': validCaptureWaveform(),
        'waveformKind': 'ppg',
      });
      gateway.emit({'event': 'ecg_metrics', 'heartRate': 70, 'hrv': 42});
      gateway.emit({
        'event': 'ecg_completed',
        'durationMillis': 30000,
        'heartRate': 200,
      });
      await Future<void>.delayed(Duration.zero);
      expect(c.status, HeartRecordingStatus.saveFailed);
      expect(c.samples, validCaptureWaveform());
      expect(repo.payloads.single['heartRate'], 70);
      expect(repo.payloads.single['deviceSerial'], 'B1');
      expect(repo.payloads.single['waveformKind'], 'ppg');
      expect(repo.payloads.single['hrvMs'], 42);
      repo.failCreate = false;
      await c.save();
      expect(c.status, HeartRecordingStatus.complete);
      expect(
        repo.payloads[0]['clientRequestId'],
        repo.payloads[1]['clientRequestId'],
      );
      expect(repo.payloads[1].containsKey('classification'), isFalse);
    },
  );
  test(
    'no waveform, cancellation and late completion never create successful reports',
    () async {
      final repo = MemoryHeartRepository(), gateway = FakeHeartGateway();
      final c = HeartRecordingController(
        repository: repo,
        gateway: gateway,
        device: device,
      );
      addTearDown(c.dispose);
      await c.start();
      gateway.emit({'event': 'ecg_completed', 'durationMillis': 30000});
      expect(c.status, HeartRecordingStatus.failed);
      expect(repo.creates, 0);
      await c.start();
      gateway.emit({
        'event': 'ecg_waveform',
        'samples': [1, 2],
      });
      await c.cancel();
      gateway.emit({'event': 'ecg_completed', 'durationMillis': 30000});
      await Future<void>.delayed(Duration.zero);
      expect(repo.creates, 0);
      expect(c.samples, isEmpty);
    },
  );
  test(
    'account change clears private capture and stops native collection',
    () async {
      final session = AuthSession(storage: MemoryAccessStorage());
      await session.setAccessToken('account-a');
      final repo = MemoryHeartRepository(), gateway = FakeHeartGateway();
      final c = HeartRecordingController(
        repository: repo,
        gateway: gateway,
        device: device,
        session: session,
      );
      addTearDown(() {
        c.dispose();
        session.dispose();
        AuthTokenStore.instance.clear();
      });
      await c.start();
      gateway.emit({
        'event': 'ecg_waveform',
        'samples': [1, 2],
      });
      await session.setAccessToken('account-b');
      gateway.emit({'event': 'ecg_completed', 'durationMillis': 30000});
      await Future<void>.delayed(Duration.zero);
      expect(repo.creates, 0);
      expect(c.samples, isEmpty);
      expect(c.errorCode, 'account_changed');
      expect(gateway.stops, greaterThan(0));
    },
  );
  testWidgets(
    'the countdown starts with the waveform and a stalled capture is discarded',
    (tester) async {
      var now = DateTime(2026, 11, 14, 12);
      final gateway = FakeHeartGateway()..startWait = Completer<void>();
      final c = HeartRecordingController(
        repository: MemoryHeartRepository(),
        gateway: gateway,
        device: device,
        clock: () => now,
      );
      addTearDown(c.dispose);
      final start = c.start();
      await tester.pump();
      now = now.add(const Duration(seconds: 15));
      gateway.startWait!.complete();
      await start;
      now = now.add(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 10));
      expect(c.status, HeartRecordingStatus.starting);
      expect(c.elapsedSeconds, 0);
      gateway.emit({
        'event': 'ecg_waveform',
        'samples': validCaptureWaveform(),
      });
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(c.status, HeartRecordingStatus.measuring);
      expect(c.elapsedSeconds, 1);
      now = now.add(c.stallTimeout);
      await tester.pump(const Duration(seconds: 1));
      expect(c.status, HeartRecordingStatus.failed);
      expect(c.errorCode, 'capture_interrupted');
    },
  );
}
