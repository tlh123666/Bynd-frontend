import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';

class FakeLocationSource implements ActivityLocationSource {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  Completer<bool>? serviceResult;
  final stream = StreamController<Position>.broadcast(sync: true);
  @override
  Future<bool> serviceEnabled() =>
      serviceResult?.future ?? Future.value(enabled);
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async => permission;
  @override
  Stream<Position> positions() => stream.stream;
}

Position point(
  double longitude,
  int seconds, {
  double accuracy = 5,
  double speed = 0,
  DateTime? timestamp,
}) => Position(
  latitude: 0,
  longitude: longitude,
  timestamp: timestamp ?? DateTime.utc(2026).add(Duration(seconds: seconds)),
  accuracy: accuracy,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: speed,
  speedAccuracy: 0,
);

void main() {
  for (final id in ['corrida', 'ciclismo']) {
    test(
      '$id isolates GPS loss, delayed callbacks and pause from mileage',
      () async {
        final source = FakeLocationSource();
        var now = DateTime.utc(2026);
        final controller = ActivityLocationController(
          source: source,
          policy: ActivityLocationPolicy.forActivityId(id),
          now: () => now,
        );
        await controller.enable();
        controller.startRecording();
        void feed(int sec, double lon, {double accuracy = 4}) {
          final sample = point(lon, sec, accuracy: accuracy, speed: 5);
          now = sample.timestamp;
          source.stream.add(sample);
        }

        for (var i = 0; i <= 6; i++) {
          feed(i, i * .00005);
        }
        final first = controller.distanceMeters;
        expect(first, greaterThan(10));
        feed(7, .1, accuracy: 79);
        for (var i = 8; i <= 10; i++) {
          feed(i, .2);
        }
        expect(controller.segments.length, 2);
        expect(controller.distanceMeters, first);
        feed(11, .2001);
        final second = controller.distanceMeters;
        expect(second, greaterThan(first));
        // A suspended event loop can deliver the next fix before the expiry timer.
        feed(24, .3);
        expect(controller.hasFreshPosition, isFalse);
        feed(25, .3);
        feed(26, .3);
        expect(controller.distanceMeters, second);
        expect(controller.segments.length, 3);
        controller.pauseRecording();
        feed(27, .30005);
        controller.resumeRecording(resumedAt: point(0, 29).timestamp);
        feed(28, .30010);
        feed(29, .4);
        expect(controller.segments.length, 4);
        expect(controller.distanceMeters, second);
        feed(30, .4001);
        expect(controller.distanceMeters, greaterThan(second));
        expect(controller.distanceMeters, lessThan(40));
        controller.dispose();
        await source.stream.close();
      },
    );
  }

  testWidgets('weather fallback previews the map without making GPS ready', (
    tester,
  ) async {
    final source = FakeLocationSource();
    final controller = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026),
    );
    await controller.enable();
    final rough = point(.01, 0, accuracy: 79);
    final result = controller.weatherPosition(() async => rough);
    await tester.pump(const Duration(seconds: 2));
    expect(await result, same(rough));
    expect(controller.mapCenter, same(rough));
    expect(controller.position, isNull);
    expect(controller.hasFreshPosition, isFalse);
    expect(controller.route, isEmpty);
    controller.dispose();
    await source.stream.close();
  });
  testWidgets('a late weather fix cannot restore the map after disabling GPS', (
    tester,
  ) async {
    final source = FakeLocationSource();
    final controller = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026),
    );
    await controller.enable();
    final lookup = Completer<Position>();
    final result = controller.weatherPosition(() => lookup.future);
    await tester.pump(const Duration(seconds: 2));
    final stopping = controller.disable();
    lookup.complete(point(0, 0));
    await tester.pump();
    expect(await result, isNull);
    expect(controller.mapCenter, isNull);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await stopping;
    controller.dispose();
    await source.stream.close();
  });

  test(
    '79 m preview is shared with weather but never enters the route',
    () async {
      final source = FakeLocationSource();
      var now = DateTime.utc(2026);
      final controller = ActivityLocationController(
        source: source,
        now: () => now,
      );
      await controller.enable();
      controller.startRecording();
      final pending = controller.weatherPosition(
        () async => fail('duplicate lookup'),
      );
      final rough = point(.001, 0, accuracy: 79);
      source.stream.add(rough);
      expect(await pending, same(rough));
      expect(controller.mapCenter, same(rough));
      expect(controller.position, isNull);
      expect(controller.route, isEmpty);
      expect(controller.hasFreshPosition, isFalse);
      for (var i = 1; i <= 3; i++) {
        now = point(0, i).timestamp;
        source.stream.add(point(0, i));
        expect(controller.hasFreshPosition, i == 3);
        expect(controller.route.length, i == 3 ? 1 : 0);
      }
      expect(controller.distanceMeters, 0);
      await controller.disable();
      expect(controller.mapCenter, isNull);
      controller.dispose();
      await source.stream.close();
    },
  );
  testWidgets(
    'timeout automatically restarts GPS and stops on permission denial',
    (tester) async {
      final source = FakeLocationSource();
      final controller = ActivityLocationController(
        source: source,
        policy: const ActivityLocationPolicy(
          acquisitionTimeout: Duration(seconds: 5),
        ),
      );
      await controller.enable();
      await tester.pump(const Duration(seconds: 5));
      expect(controller.status, ActivityGpsStatus.timedOut);
      source.permission = LocationPermission.denied;
      await tester.pump(const Duration(seconds: 3));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(controller.status, ActivityGpsStatus.denied);
      expect(source.stream.hasListener, isFalse);
      source.permission = LocationPermission.whileInUse;
      await tester.pump(const Duration(minutes: 1));
      expect(source.stream.hasListener, isFalse);
      controller.dispose();
      await source.stream.close();
    },
  );

  test('关闭时取消异步权限请求，避免重新启动定位', () async {
    final source = FakeLocationSource()..serviceResult = Completer<bool>();
    final controller = ActivityLocationController(source: source);
    final enabling = controller.enable();
    await Future<void>.delayed(Duration.zero);
    await controller.disable();
    source.serviceResult!.complete(true);
    await enabling;
    expect(controller.status, ActivityGpsStatus.off);
    expect(source.stream.hasListener, false);
    controller.dispose();
    await source.stream.close();
  });

  test('权限拒绝时不订阅位置', () async {
    final source = FakeLocationSource()
      ..permission = LocationPermission.deniedForever;
    final controller = ActivityLocationController(source: source);
    await controller.enable();
    expect(controller.status, ActivityGpsStatus.deniedForever);
    expect(source.stream.hasListener, false);
    controller.dispose();
    await source.stream.close();
  });

  test('只记录会话有效定位，暂停期间不累计距离，恢复后分段', () async {
    final source = FakeLocationSource();
    final controller = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026),
      policy: const ActivityLocationPolicy(
        maxAge: Duration(minutes: 1),
        futureTolerance: Duration(minutes: 1),
        readySampleCount: 1,
      ),
    );
    await controller.enable();
    source.stream.add(point(0, 0));
    expect(controller.status, ActivityGpsStatus.ready);
    expect(controller.route, isEmpty);
    controller.startRecording();
    expect(controller.route, isEmpty);
    source.stream.add(point(0, 1));
    source.stream.add(point(.0001, 11, speed: 2));
    final distance = controller.distanceMeters;
    expect(distance, greaterThan(8));
    source.stream.add(point(.2, 12));
    source.stream.add(point(.0002, 13, accuracy: 200));
    expect(controller.distanceMeters, distance);
    controller.pauseRecording();
    source.stream.add(point(.01, 20));
    controller.resumeRecording();
    source.stream.add(point(.02, 30));
    expect(controller.distanceMeters, distance);
    expect(controller.segments.length, 2);
    await controller.disable();
    expect(source.stream.hasListener, false);
    controller.dispose();
    await source.stream.close();
  });
  test('开始前的定位不进入轨迹或里程', () async {
    final source = FakeLocationSource();
    final controller = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026).add(const Duration(seconds: 15)),
      policy: const ActivityLocationPolicy(readySampleCount: 1),
    );
    await controller.enable();
    source.stream.add(point(0, 14));
    expect(controller.hasFreshPosition, isTrue);

    controller.startRecording();
    expect(controller.route, isEmpty);
    source.stream.add(point(.0001, 16, speed: 2));
    expect(controller.route.single.timestamp, point(0, 16).timestamp);
    expect(controller.distanceMeters, 0);
    source.stream.add(point(.0002, 17, speed: 2));
    expect(controller.distanceMeters, greaterThan(8));

    controller.pauseRecording();
    controller.resumeRecording(resumedAt: point(0, 19).timestamp);
    source.stream.add(point(.0003, 18));
    expect(controller.distanceMeters, lessThan(15));
    source.stream.add(point(.0004, 20, speed: 2));
    expect(controller.segments.length, 2);

    controller.dispose();
    await source.stream.close();
  });
  testWidgets('过期、低精度和超时不会标记就绪，新位置可恢复', (tester) async {
    var now = DateTime.utc(2026).add(const Duration(seconds: 30));
    final source = FakeLocationSource();
    final controller = ActivityLocationController(
      source: source,
      now: () => now,
      policy: const ActivityLocationPolicy(
        maxAge: Duration(seconds: 10),
        acquisitionTimeout: Duration(seconds: 5),
        readySampleCount: 1,
      ),
    );
    await controller.enable();
    source.stream.add(point(0, 10));
    source.stream.add(point(0, 30, accuracy: 101));
    expect(controller.status, ActivityGpsStatus.lowAccuracy);
    await tester.pump(const Duration(seconds: 10));
    expect(controller.status, ActivityGpsStatus.signalLost);
    source.stream.add(point(0, 31));
    expect(controller.hasFreshPosition, isTrue);
    now = now.add(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 11));
    expect(controller.hasFreshPosition, isFalse);
    expect(controller.position, isNull);
    expect(controller.reportedAccuracy, isNull);
    expect(controller.lastKnownPosition?.longitude, 0);
    controller.startRecording();
    expect(controller.route, isEmpty);
    source.stream.add(point(.001, 42, speed: 2));
    expect(controller.status, ActivityGpsStatus.ready);
    expect(controller.route.length, 1);
    expect(controller.lastKnownPosition?.longitude, .001);
    controller.dispose();
    await source.stream.close();
  });

  test('定位流结束时清除就绪状态，关闭服务时不订阅', () async {
    final source = FakeLocationSource()..enabled = false;
    final controller = ActivityLocationController(source: source);
    await controller.enable();
    expect(controller.status, ActivityGpsStatus.serviceDisabled);
    expect(source.stream.hasListener, isFalse);
    source.enabled = true;
    await controller.enable();
    await source.stream.close();
    expect(controller.status, ActivityGpsStatus.timedOut);
    controller.dispose();
  });

  testWidgets('默认需要连续三次优质定位，过期后重新连续定位才恢复', (tester) async {
    var now = DateTime.utc(2026);
    final source = FakeLocationSource();
    final controller = ActivityLocationController(
      source: source,
      now: () => now,
    );
    await controller.enable();
    source.stream.add(point(0, 0));
    source.stream.add(point(0, 1));
    expect(controller.status, ActivityGpsStatus.locating);
    source.stream.add(point(0, 2));
    expect(controller.status, ActivityGpsStatus.ready);
    now = now.add(const Duration(seconds: 15));
    await tester.pump(const Duration(seconds: 15));
    expect(controller.status, ActivityGpsStatus.signalLost);
    source.stream.add(point(.0001, 15));
    expect(controller.status, ActivityGpsStatus.locating);
    source.stream.add(point(.0001, 16));
    source.stream.add(point(.0001, 17));
    expect(controller.status, ActivityGpsStatus.ready);
    controller.dispose();
    await source.stream.close();
  });

  test('长轨迹数据转换耗时测量', () async {
    final source = FakeLocationSource();
    final controller = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026),
      policy: const ActivityLocationPolicy(
        maxAge: Duration(hours: 2),
        futureTolerance: Duration(hours: 2),
      ),
    );
    await controller.enable();
    controller.startRecording();
    for (var i = 0; i < 3000; i++) {
      source.stream.add(point(i * .00004, i, speed: 4.4));
    }
    final timer = Stopwatch()..start();
    final snapshot = controller.segments;
    timer.stop();
    expect(snapshot.single.length, greaterThan(2990));
    // 基础数据层测量；地图渲染帧率仍需在真机上验证。
    // ignore: avoid_print
    print('3000 GPS points snapshot: ${timer.elapsedMicroseconds} µs');
    controller.dispose();
    await source.stream.close();
  });
}
