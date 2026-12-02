import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_route_map.dart';

import '../../application/activity_location_controller_test.dart'
    show FakeLocationSource, point;

void main() {
  testWidgets('瓦片不可用时地图仍绘制深色背景', (tester) async {
    // 像素读取需进入真实异步区，给地图缓存提供隔离目录，避免依赖原生插件。
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('bynd-map-test-'),
    );
    final cache = await tester.runAsync(
      () async => BuiltInMapCachingProvider.getOrCreateInstance(
        cacheDirectory: directory!.path,
      ),
    );
    addTearDown(() async {
      await tester.runAsync(() async {
        await cache!.destroy(deleteCache: true);
        await directory!.delete(recursive: true);
      });
    });
    final source = FakeLocationSource();
    final location = ActivityLocationController(source: source);
    final boundaryKey = GlobalKey();
    await location.enable();
    source.stream.add(point(0, 1, timestamp: DateTime.now()));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: boundaryKey,
            child: ActivityRouteMap(location: location),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Widget 测试的网络请求返回 400，实际检查无瓦片时绘制的像素，而非只检查配置。
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final offset = (10 * image.width + 10) * 4;
        expect(List.generate(4, (index) => bytes.getUint8(offset + index)), [
          0x17,
          0x1b,
          0x1d,
          0xff,
        ]);
      } finally {
        image.dispose();
      }
    });
    await tester.pumpWidget(const SizedBox());
    location.dispose();
    await source.stream.close();
  });

  testWidgets('拖动地图停止跟随，点击定位恢复跟随且不停止定位', (tester) async {
    final source = FakeLocationSource();
    final location = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026).add(const Duration(seconds: 10)),
    );
    await location.enable();
    source.stream.add(point(0, 10));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ActivityRouteMap(location: location)),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.my_location), findsOneWidget);
    final mapState = tester.state(find.byType(FlutterMap));
    await tester.drag(find.byType(FlutterMap), const Offset(100, 0));
    await tester.pump();
    expect(find.byIcon(Icons.location_searching), findsOneWidget);
    source.stream.add(point(.0001, 11));
    await tester.pump();
    expect(find.byIcon(Icons.location_searching), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('activity-recenter-map')));
    await tester.pump();
    expect(find.byIcon(Icons.my_location), findsOneWidget);
    expect(source.stream.hasListener, isTrue);
    source.stream.addError(StateError('GPS unavailable'));
    await tester.pump();
    expect(location.status, ActivityGpsStatus.unavailable);
    expect(location.hasFreshPosition, isFalse);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(tester.state(find.byType(FlutterMap)), same(mapState));
    expect(find.byType(MarkerLayer), findsNothing);
    source.stream.add(point(.0002, 12));
    await tester.pump();
    await tester.pump();
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(tester.state(find.byType(FlutterMap)), same(mapState));
    expect(find.byType(MarkerLayer), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    location.dispose();
    await source.stream.close();
  });

  testWidgets('首次无定位不显示虚构坐标，失效后继续使用真实地图', (tester) async {
    final source = FakeLocationSource();
    final location = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026).add(const Duration(seconds: 10)),
    );
    await location.enable();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ActivityRouteMap(location: location)),
      ),
    );
    expect(find.byType(FlutterMap), findsNothing);
    source.stream.add(point(0, 10));
    await tester.pump();
    expect(find.byType(FlutterMap), findsOneWidget);
    source.stream.addError(StateError('GPS unavailable'));
    await tester.pump();
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(MarkerLayer), findsNothing);
    await tester.pumpWidget(const SizedBox());
    location.dispose();
    await source.stream.close();
  });
}
