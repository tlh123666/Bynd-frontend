import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/components/elastic_refresh_container.dart';

void main() {
  testWidgets('未到阈值回弹，达到阈值后等待真实任务并只请求一次', (tester) async {
    final pending = Completer<void>();
    final control = ElasticRefreshController();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const SizedBox(height: 50, child: Text('Header')),
              Expanded(
                child: ElasticRefreshContainer(
                  controller: control,
                  enableHapticFeedback: false,
                  onRefresh: () {
                    calls++;
                    return pending.future;
                  },
                  footer: const SizedBox(height: 50, child: Text('Footer')),
                  child: const SizedBox(height: 200, child: Text('Body')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final before = tester.getTopLeft(find.text('Header')).dy;
    final bodyBefore = tester.getTopLeft(find.text('Body')).dy;
    final footerBefore = tester.getTopLeft(find.text('Footer')).dy;
    await tester.drag(find.text('Body'), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(tester.getTopLeft(find.text('Header')).dy, before);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Body')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    expect(tester.getTopLeft(find.text('Header')).dy, before);
    final bodyDelta = tester.getTopLeft(find.text('Body')).dy - bodyBefore;
    final footerDelta =
        tester.getTopLeft(find.text('Footer')).dy - footerBefore;
    expect(bodyDelta, greaterThan(0));
    expect(footerDelta, closeTo(bodyDelta, .01));
    expect(control.state, ElasticRefreshState.armed);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(calls, 1);
    expect(control.state, ElasticRefreshState.refreshing);
    unawaited(control.refresh());
    await tester.pump();
    expect(calls, 1);
    pending.complete();
    await tester.pump();
    expect(control.state, ElasticRefreshState.completing);
    await tester.pump(const Duration(milliseconds: 350));
    expect(control.state, ElasticRefreshState.success);
    expect(tester.takeException(), isNull, reason: '成功胶囊');
    expect(find.text('Atualizado'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text('Atualizado')).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.text('Body')).dy),
    );
    await tester.pump(const Duration(milliseconds: 1201));
    await tester.pump(const Duration(milliseconds: 400));
    expect(control.state, ElasticRefreshState.idle);
    expect(tester.getTopLeft(find.text('Header')).dy, before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('异常显示失败且保留上次成功时间', (tester) async {
    final control = ElasticRefreshController();
    var fail = false;
    DateTime? seen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            enableHapticFeedback: false,
            onRefresh: () async {
              if (fail) throw StateError('failed');
            },
            indicatorBuilder: (context, state, progress, updated) {
              seen = updated;
              return Text(state.name);
            },
            child: const Text('Body'),
          ),
        ),
      ),
    );
    unawaited(control.refresh());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(control.state, ElasticRefreshState.success);
    final first = seen;
    expect(first, isNotNull);
    await tester.pump(const Duration(milliseconds: 1201));
    await tester.pump(const Duration(milliseconds: 400));
    fail = true;
    unawaited(control.refresh());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(control.state, ElasticRefreshState.failure);
    expect(seen, first);
    await tester.pump(const Duration(milliseconds: 1501));
    await tester.pump(const Duration(milliseconds: 400));
    expect(control.state, ElasticRefreshState.idle);
  });

  testWidgets('完成阶段展示可定制品牌，成功后显示真实时间', (tester) async {
    final pending = Completer<void>();
    final control = ElasticRefreshController();
    DateTime? seen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            onRefresh: () => pending.future,
            brandIcon: const Text('Brand'),
            successBuilder: (context, updatedAt) {
              seen = updatedAt;
              return const Text('Custom success');
            },
            child: const Text('Body'),
          ),
        ),
      ),
    );
    unawaited(control.refresh());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(control.state, ElasticRefreshState.refreshing);
    expect(find.text('Brand'), findsNothing);
    final before = DateTime.now();
    pending.complete();
    await tester.pump();
    expect(control.state, ElasticRefreshState.completing);
    expect(find.text('Brand'), findsOneWidget);
    expect(find.text('Custom success'), findsNothing);
    unawaited(control.refresh());
    await tester.pump(const Duration(milliseconds: 350));
    expect(control.state, ElasticRefreshState.success);
    expect(find.text('Custom success'), findsOneWidget);
    expect(seen, isNotNull);
    expect(seen!.isBefore(before), isFalse);
    await tester.pump(const Duration(milliseconds: 1201));
    await tester.pump(const Duration(milliseconds: 400));
    expect(control.state, ElasticRefreshState.idle);
  });

  testWidgets('完成阶段退出页面不会触发成功更新', (tester) async {
    final control = ElasticRefreshController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            onRefresh: () async {},
            child: const Text('Body'),
          ),
        ),
      ),
    );
    unawaited(control.refresh());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(control.state, ElasticRefreshState.completing);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump(const Duration(milliseconds: 400));
    expect(control.state, ElasticRefreshState.idle);
    expect(tester.takeException(), isNull);
  });

  testWidgets('关闭成功提示后完成过渡并自动回弹', (tester) async {
    final control = ElasticRefreshController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            showSuccessIndicator: false,
            onRefresh: () async {},
            child: const Text('Body'),
          ),
        ),
      ),
    );
    unawaited(control.refresh());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(control.state, ElasticRefreshState.completing);
    await tester.pump(const Duration(milliseconds: 350));
    expect(control.state, ElasticRefreshState.settling);
    expect(find.text('Atualizado'), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    expect(control.state, ElasticRefreshState.idle);
  });

  testWidgets('内容位移不超过最大距离，取消后无残留空白', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            enableHapticFeedback: false,
            maxPullDistance: 140,
            onRefresh: () async {},
            child: const SizedBox(height: 200, child: Text('Body')),
          ),
        ),
      ),
    );
    final before = tester.getTopLeft(find.text('Body')).dy;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Body')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 1000));
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('Body')).dy - before,
      lessThanOrEqualTo(140),
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Body')).dy, closeTo(before, .01));
  });

  testWidgets('手势取消不会触发刷新', (tester) async {
    final control = ElasticRefreshController();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            enableHapticFeedback: false,
            onRefresh: () async {
              calls++;
            },
            child: const SizedBox(height: 250, child: Text('Body')),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Body')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    expect(control.state, ElasticRefreshState.armed);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(control.state, ElasticRefreshState.idle);
  });

  testWidgets('销毁后完成请求安全且控制器可重新绑定', (tester) async {
    final pending = Completer<void>();
    final control = ElasticRefreshController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            onRefresh: () => pending.future,
            child: const Text('Body'),
          ),
        ),
      ),
    );
    unawaited(control.refresh());
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    pending.complete();
    await tester.pump();
    expect(control.state, ElasticRefreshState.idle);
    expect(tester.takeException(), isNull);
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            onRefresh: () async {
              calls++;
            },
            child: const Text('Second'),
          ),
        ),
      ),
    );
    unawaited(control.refresh());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 350));
    expect(control.state, ElasticRefreshState.success);
    await tester.pump(const Duration(milliseconds: 1201));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('列表未到顶部时不会触发刷新', (tester) async {
    var calls = 0;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            childIsScrollable: true,
            onRefresh: () async {
              calls++;
            },
            child: ListView(
              controller: scroll,
              children: List.generate(
                30,
                (i) => SizedBox(height: 80, child: Text('Row $i')),
              ),
            ),
          ),
        ),
      ),
    );
    scroll.jumpTo(800);
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(calls, 0);
  });
  testWidgets('iOS 短 CustomScrollView 支持下拉，禁用时不刷新', (tester) async {
    final control = ElasticRefreshController();
    var calls = 0;
    Widget make(bool enabled) => MaterialApp(
      theme: ThemeData(platform: TargetPlatform.iOS),
      home: Scaffold(
        body: ElasticRefreshContainer(
          controller: control,
          enabled: enabled,
          childIsScrollable: true,
          enableHapticFeedback: false,
          onRefresh: () async {
            calls++;
          },
          child: CustomScrollView(
            slivers: const [
              SliverToBoxAdapter(
                child: SizedBox(height: 200, child: Text('Body')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(make(false));
    await tester.drag(find.text('Body'), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.pumpWidget(make(true));
    await tester.drag(find.text('Body'), const Offset(0, 350));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 1201));
    await tester.pump(const Duration(milliseconds: 400));
    expect(control.state, ElasticRefreshState.idle);
    expect(tester.takeException(), isNull);
  });
  testWidgets('拉开后向上回收时列表不应提前滚动', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            childIsScrollable: true,
            enableHapticFeedback: false,
            onRefresh: () async {},
            child: ListView(
              controller: scroll,
              children: List.generate(
                30,
                (i) => SizedBox(height: 80, child: Text('Row $i')),
              ),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Row 2')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -100));
    await tester.pump();
    expect(scroll.offset, 0);
    await gesture.cancel();
    await tester.pumpAndSettle();
  });
  testWidgets('箭头下拉时向上，跨阈值及回收时平滑反转', (tester) async {
    final control = ElasticRefreshController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            controller: control,
            enableHapticFeedback: false,
            onRefresh: () async {},
            child: const SizedBox(height: 200, child: Text('Body')),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Body')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump();
    expect(control.state, ElasticRefreshState.pulling);
    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      0,
    );
    await gesture.moveBy(const Offset(0, 220));
    await tester.pump();
    expect(control.state, ElasticRefreshState.armed);
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      .5,
    );
    await gesture.moveBy(const Offset(0, -240));
    await tester.pump();
    expect(control.state, ElasticRefreshState.pulling);
    expect(
      tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
      0,
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(control.state, ElasticRefreshState.idle);
    expect(tester.takeException(), isNull);
  });

  testWidgets('同一次手势多次跨越阈值只触觉反馈一次', (tester) async {
    var feedbacks = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') feedbacks++;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElasticRefreshContainer(
            onRefresh: () async {},
            child: const SizedBox(height: 200, child: Text('Body')),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Body')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -120));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 150));
    await tester.pump();
    expect(feedbacks, 1);
    await gesture.cancel();
    await tester.pumpAndSettle();
  });
}
