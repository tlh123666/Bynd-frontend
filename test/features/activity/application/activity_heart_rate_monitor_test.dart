import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/application/activity_heart_rate_monitor.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:new_jcvital/features/heart/data/heart_band_gateway.dart';

void main() {
  test('a delayed save cannot cancel a resumed capture', () async {
    final gateway = _FakeHeartBandGateway((_) {});
    final saved = Completer<void>();
    final samples = <int>[];
    final monitor = ActivityHeartRateMonitor(
      gateway: gateway,
      device: _connectedDevice,
      onSample: (sample) async {
        samples.add(sample.bpm);
        await saved.future;
      },
    );
    addTearDown(monitor.dispose);
    await monitor.start();
    gateway._controller
      ..add({'event': 'ecg_metrics', 'heartRate': 100})
      ..add({'event': 'ecg_completed'});
    await Future<void>.delayed(Duration.zero);
    await monitor.stop();
    await monitor.start();
    saved.complete();
    await Future<void>.delayed(Duration.zero);
    gateway._controller
      ..add({'event': 'ecg_metrics', 'heartRate': 125})
      ..add({'event': 'ecg_completed'});
    await Future<void>.delayed(Duration.zero);
    expect(samples, [100, 125]);
  });

  test('a stream error after resume invalidates pending heart rate', () async {
    final gateway = _FakeHeartBandGateway((_) {});
    final samples = <int>[];
    final monitor = ActivityHeartRateMonitor(
      gateway: gateway,
      device: _connectedDevice,
      onSample: (sample) => samples.add(sample.bpm),
    );
    addTearDown(monitor.dispose);
    await monitor.start();
    await monitor.stop();
    await monitor.start();
    gateway._controller
      ..add({'event': 'ecg_metrics', 'heartRate': 125})
      ..addError(StateError('disconnected'))
      ..add({'event': 'ecg_completed'});
    await Future<void>.delayed(Duration.zero);
    expect(samples, isEmpty);
  });

  test('只在手环测量成功后输出真实心率并保留测量时间', () async {
    final measuredAt = DateTime.utc(2026, 12, 7, 8, 30);
    final gateway = _FakeHeartBandGateway((events) {
      events
        ..add({'event': 'ecg_started'})
        ..add({'event': 'ecg_metrics', 'heartRate': 143})
        ..add({'event': 'ecg_completed'});
    });
    final samples = <({DateTime measuredAt, int bpm})>[];
    final monitor = ActivityHeartRateMonitor(
      gateway: gateway,
      device: _connectedDevice,
      clock: () => measuredAt,
      onSample: (sample) =>
          samples.add((measuredAt: sample.measuredAt, bpm: sample.bpm)),
    );
    addTearDown(monitor.dispose);

    await monitor.start();
    await Future<void>.delayed(Duration.zero);

    expect(samples, hasLength(1));
    expect(samples.single.bpm, 143);
    expect(samples.single.measuredAt, measuredAt);
    expect(gateway.startCount, 1);
  });

  test('失败、缺少有效心率或暂停时不生成样本', () async {
    final gateway = _FakeHeartBandGateway((events) {
      events
        ..add({'event': 'ecg_started'})
        ..add({'event': 'ecg_metrics', 'heartRate': 0})
        ..add({'event': 'ecg_completed'});
    });
    final samples = <Object>[];
    final monitor = ActivityHeartRateMonitor(
      gateway: gateway,
      device: _connectedDevice,
      onSample: samples.add,
    );
    addTearDown(monitor.dispose);

    await monitor.start();
    await Future<void>.delayed(Duration.zero);
    await monitor.stop();

    expect(samples, isEmpty);
    expect(monitor.isRunning, isFalse);
  });

  test('暂停后继续会启动新的测量', () async {
    final gateway = _FakeHeartBandGateway((events) {
      events
        ..add({'event': 'ecg_metrics', 'heartRate': 135})
        ..add({'event': 'ecg_completed'});
    });
    final monitor = ActivityHeartRateMonitor(
      gateway: gateway,
      device: _connectedDevice,
      onSample: (_) {},
    );
    addTearDown(monitor.dispose);

    await monitor.start();
    await Future<void>.delayed(Duration.zero);
    await monitor.stop();
    await monitor.start();

    expect(gateway.startCount, 2);
  });

  test('重复收到测量完成事件只保存一次样本', () async {
    final measuredAt = DateTime.utc(2026, 12, 7, 8, 30);
    final gateway = _FakeHeartBandGateway((events) {
      events
        ..add({'event': 'ecg_metrics', 'heartRate': 138})
        ..add({'event': 'ecg_completed'})
        ..add({'event': 'ecg_completed'});
    });
    var saveCount = 0;
    final monitor = ActivityHeartRateMonitor(
      gateway: gateway,
      device: _connectedDevice,
      clock: () => measuredAt,
      onSample: (_) async {
        saveCount++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
    );
    addTearDown(monitor.dispose);

    await monitor.start();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(saveCount, 1);
  });
}

const _connectedDevice = DeviceSnapshot(
  id: 'band-1',
  serialNumber: 'SERIAL-1',
  connected: true,
  transportId: 'transport-1',
);

class _FakeHeartBandGateway implements HeartBandGateway {
  _FakeHeartBandGateway(this.onStart);

  final void Function(StreamController<Map<String, dynamic>> events) onStart;
  final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();
  int startCount = 0;

  @override
  bool get supported => true;

  @override
  Stream<Map<String, dynamic>> get events => _controller.stream;

  @override
  Future<void> start(DeviceSnapshot device) async {
    startCount++;
    onStart(_controller);
  }

  @override
  Future<void> stop() async {
    _controller.add({'event': 'ecg_cancelled'});
  }

  @override
  Future<Map<String, dynamic>> readHistory(DeviceSnapshot device) async => {};

  @override
  Future<Map<String, dynamic>> measureSpo2Now(DeviceSnapshot device) async =>
      {};

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
