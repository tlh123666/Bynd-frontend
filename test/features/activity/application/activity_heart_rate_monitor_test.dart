import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/application/activity_heart_rate_monitor.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:flutter/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const method = MethodChannel('com.bynd/workout_pulse');
  const device = DeviceSnapshot(
    id: 'cloud',
    transportId: 'uuid',
    serialNumber: 'SERIAL',
    connected: true,
  );
  final calls = <MethodCall>[];
  final samples = <int>[];
  late DateTime now;
  late ActivityHeartRateMonitor monitor;
  Completer<void>? pending;
  Future<void> emit(int bpm, {int? at, String? error}) async {
    final packet = error == null
        ? method.codec.encodeSuccessEnvelope({
            'at': at ?? now.millisecondsSinceEpoch,
            'bpm': bpm,
          })
        : method.codec.encodeErrorEnvelope(code: error);
    await messenger.handlePlatformMessage(method.name, packet, null);
  }

  setUp(() {
    now = DateTime.utc(2026, 1, 1);
    pending = null;
    samples.clear();
    calls.clear();
    messenger.setMockMethodCallHandler(method, (call) async {
      calls.add(call);
      return null;
    });
    monitor = ActivityHeartRateMonitor(
      device: device,
      clock: () => now,
      onSample: (sample) async {
        samples.add(sample.bpm);
        if (pending != null) await pending!.future;
      },
    );
  });
  tearDown(() async {
    await monitor.dispose();
    messenger.setMockMethodCallHandler(method, null);
  });
  test('subscribes using transport and hardware identity only once', () async {
    await monitor.start();
    await monitor.start();
    expect(calls.single.arguments, {
      'deviceId': 'uuid',
      'serialNumber': 'SERIAL',
      'workout': true,
    });
    await monitor.stop();
    expect(calls.last.method, 'cancel');
  });
  test('live readings arrive without a completion event', () async {
    await monitor.start();
    await emit(138);
    now = now.add(const Duration(seconds: 1));
    await emit(139);
    expect(samples, [138, 139]);
  });
  test('reject dropout, out-of-range and duplicate packets', () async {
    await monitor.start();
    for (final value in [0, 19, 251, 255, 20, 20]) {
      await emit(value);
    }
    now = now.add(const Duration(seconds: 1));
    await emit(250);
    expect(samples, [20, 250]);
  });
  test('pause stops data and resume rejects older packets', () async {
    await monitor.start();
    await monitor.stop();
    await emit(110);
    await monitor.start();
    await emit(125, at: now.millisecondsSinceEpoch - 1);
    await emit(120);
    expect(samples, [120]);
  });
  test('slow save does not block resume', () async {
    pending = Completer<void>();
    await monitor.start();
    await emit(100);
    await monitor.stop();
    now = now.add(const Duration(seconds: 2));
    await monitor.start();
    await emit(125);
    pending!.complete();
    expect(samples, [100, 125]);
  });
  for (final code in [
    'busy',
    'identity_mismatch',
    'unsupported_platform',
    'invalid_device',
  ]) {
    test('stream failure: $code', () async {
      await monitor.start();
      await emit(0, error: code);
      await Future<void>.delayed(const Duration(milliseconds: 5100));
      expect(
        calls.where((e) => e.method == 'listen').length,
        code == 'busy' ? 2 : 1,
      );
      expect(samples, isEmpty);
      await monitor.dispose();
    });
  }
}
