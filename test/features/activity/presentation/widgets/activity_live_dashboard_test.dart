import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../application/activity_location_controller_test.dart'
    show FakeLocationSource, point;
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';

void main() {
  testWidgets('共享页面展示缺失数据，拳击使用标记清楚的回合演示', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Boxe fitness',
          activity: ActivityTypeCatalog.findById('box-fitness'),
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 12),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    expect(find.text('Frequência cardíaca indisponível'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Carga da atividade').last);
    await tester.pumpAndSettle();
    expect(find.text('Carga da atividade indisponível'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Rounds').last);
    await tester.pumpAndSettle();
    expect(find.text('Round 1'), findsOneWidget);
    expect(
      find.text('Demonstração · os tempos são ilustrativos'),
      findsOneWidget,
    );
    expect(find.text('Encerrar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('GPS 运动第三屏显示地图，关闭轨迹则显示概览', (tester) async {
    final source = FakeLocationSource();
    final location = ActivityLocationController(source: source);
    await location.enable();
    source.stream.add(point(0, 0, timestamp: DateTime.now().toUtc()));
    final activity = ActivityTypeCatalog.findById('corrida');
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          activityName: 'Corrida',
          activity: activity,
          location: location,
          recordRoute: true,
          elapsed: const Duration(seconds: 8),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Mapa').last);
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveDashboard(
          key: const ValueKey('without-route'),
          activityName: 'Corrida',
          activity: activity,
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 8),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Visão geral').last);
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsNothing);
    await tester.pumpWidget(const SizedBox());
    location.dispose();
    await source.stream.close();
  });

  testWidgets('小屏大字体下第三屏不发生布局异常', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ActivityLiveDashboard(
          activityName: 'Boxe fitness',
          activity: ActivityTypeCatalog.findById('box-fitness'),
          location: location,
          recordRoute: false,
          elapsed: const Duration(seconds: 12),
          running: true,
          pausedInBackground: false,
          onFinish: () {},
          onPause: () {},
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Rounds').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('回合与休息边界展示正确的时间和时长', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    Widget dashboard(int seconds) => MaterialApp(
      home: ActivityLiveDashboard(
        activityName: 'Boxe fitness',
        activity: ActivityTypeCatalog.findById('box-fitness'),
        location: location,
        recordRoute: false,
        elapsed: Duration(seconds: seconds),
        running: true,
        pausedInBackground: false,
        onFinish: () {},
        onPause: () {},
      ),
    );
    await tester.pumpWidget(dashboard(179));
    await tester.tap(find.bySemanticsLabel('Rounds').last);
    await tester.pumpAndSettle();
    expect(find.text('Round 1'), findsOneWidget);
    expect(find.text('Boxe fitness · 3 min'), findsOneWidget);
    await tester.pumpWidget(dashboard(180));
    await tester.pump();
    expect(find.text('Descanso'), findsOneWidget);
    expect(find.text('Boxe fitness · 1 min'), findsOneWidget);
    await tester.pumpWidget(dashboard(240));
    await tester.pump();
    expect(find.text('Round 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
