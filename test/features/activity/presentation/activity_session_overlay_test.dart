import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/design_system/components/app_bottom_nav.dart';
import 'package:new_jcvital/design_system/components/app_bottom_action_visibility.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import '../fixtures/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/format_activity_time.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_preparation_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_session_overlay.dart';
import '../application/activity_location_controller_test.dart'
    show FakeLocationSource, point;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('实时页面和底部入口共用会话时长，只在分钟补零上不同', () {
    expect(formatActivityTime(const Duration(seconds: 27)), '00:27');
    expect(
      formatActivityTime(const Duration(seconds: 27), compactMinutes: true),
      '0:27',
    );
    expect(formatActivityTime(const Duration(hours: 1, seconds: 2)), '1:00:02');
    expect(
      formatActivityTime(
        const Duration(hours: 1, seconds: 2),
        compactMinutes: true,
      ),
      '1:00:02',
    );
  });
  testWidgets('倒计时期间系统返回取消会话并释放悬浮层', (tester) async {
    final location = ActivityLocationController();
    var disposed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => ActivitySessionOverlay.show(
                context,
                location: location,
                recordRoute: false,
                activityName: 'Musculação',
                activity: ActivityTypeCatalog.findById('musculacao')!,
                workout: null,
                onMinimized: () {},
                onDisposed: () => disposed = true,
              ),
              child: const Text('Abrir'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pump();
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(ActivitySessionOverlay.isActive, isFalse);
    expect(disposed, isTrue);
    expect(tester.takeException(), isNull);
    location.dispose();
  });
  testWidgets('最小化跑步会话不会取消 GPS 订阅或丢失已记录路线', (tester) async {
    final source = FakeLocationSource();
    final location = ActivityLocationController(
      source: source,
      now: () => DateTime.utc(2026).add(const Duration(seconds: 10)),
    );
    await location.enable();
    source.stream.add(point(0, 8));
    source.stream.add(point(0, 9));
    source.stream.add(point(0, 10));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            bottomNavigationBar: AppBottomNav(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              onMorePressed: () {},
              moreButtonKey: const ValueKey('main-more'),
            ),
            body: TextButton(
              onPressed: () => ActivitySessionOverlay.show(
                context,
                location: location,
                recordRoute: true,
                activityName: 'Corrida',
                activity: ActivityTypeCatalog.findById('corrida')!,
                workout: null,
                onMinimized: () {},
                onDisposed: () {},
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    await tester.pump(const Duration(milliseconds: 750));
    // 会话开始前的定位不算路线；倒计时结束后到达的新点才是轨迹起点。
    source.stream.add(point(.0001, 11));
    await tester.pump();
    expect(location.route.length, 1);
    await tester.tap(find.byTooltip('Fechar preparação').last);
    await tester.pump();
    expect(source.stream.hasListener, isTrue);
    expect(location.route.length, 1);
    await tester.tap(find.byKey(const ValueKey('activity-session-bubble')));
    await tester.pump();
    expect(location.route.length, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Continuar'), findsNothing);
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    // 返回先关闭会话内弹层，不能最小化或结束运动。
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Descartar'), findsNothing);
    expect(find.text('Continuar'), findsNothing);
    expect(ActivitySessionOverlay.isActive, isTrue);
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(ActivitySessionOverlay.isActive, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    location.dispose();
    await source.stream.close();
  });
  testWidgets('新训练需先确认，取消保留原会话，确认后仅保存一次再开始', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => ActivityPreparationPage(
                    initialActivity: ActivityTypeCatalog.findById(
                      'musculacao',
                    )!,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    Future<void> start() async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Iniciar atividade'));
      await tester.pump();
    }

    await start();
    await tester.pump(const Duration(milliseconds: 2700));
    await tester.pump(const Duration(milliseconds: 800));
    final original = tester.state(find.byType(ActivityLiveDashboard));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await start();
    await tester.pumpAndSettle();
    expect(find.text('Treino em andamento'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(ActivityLiveDashboard)), same(original));
    final store = LocalActivitySessionStore(null);
    expect(await store.load(), isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await start();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Encerrar e começar'));
    await tester.pumpAndSettle();
    final saved = await store.load();
    expect(saved.single['activityId'], 'musculacao');
    expect((saved.single['activityProgress'] as Map?)?['targetLoad'], isNull);
    expect(ActivitySessionOverlay.isActive, isTrue);
    expect(find.byKey(const ValueKey('activity-session-bubble')), findsNothing);
    ActivitySessionOverlay.dismiss();
    await tester.pumpAndSettle();
  });

  testWidgets('最小化回原页面并恢复同一会话，结束后移除悬浮入口', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            bottomNavigationBar: AppBottomNav(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              onMorePressed: () {},
              moreButtonKey: const ValueKey('main-more'),
            ),
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActivityPreparationPage(
                    initialActivity: ActivityTypeCatalog.findById(
                      'musculacao',
                    )!,
                  ),
                ),
              ),
              child: const Text('原页面'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('原页面'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar atividade'));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    await tester.pump(const Duration(milliseconds: 750));
    final state = tester.state(find.byType(ActivityLiveDashboard));
    await tester.tap(find.byTooltip('Fechar preparação').last);
    await tester.pumpAndSettle();
    expect(find.text('原页面'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('activity-session-bubble')),
      findsOneWidget,
    );
    expect(ActivitySessionOverlay.isActive, isTrue);
    expect(AppBottomActionVisibility.replaced.value, isTrue);
    expect(
      tester.getRect(find.byKey(const ValueKey('activity-session-bubble'))),
      tester.getRect(find.byKey(const ValueKey('main-more'))),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await tester.pump(const Duration(seconds: 1));
    final timer = find.descendant(
      of: find.byKey(const ValueKey('activity-session-bubble')),
      matching: find.byType(Text),
    );
    expect(tester.widget<Text>(timer).data, isNot('0:00'));
    await tester.tap(find.byKey(const ValueKey('activity-session-bubble')));
    await tester.pump();
    expect(tester.state(find.byType(ActivityLiveDashboard)), same(state));
    // 系统返回键也应最小化当前会话，而不是退出底层页面。
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('activity-session-bubble')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('activity-session-bubble')));
    await tester.pump();
    expect(tester.state(find.byType(ActivityLiveDashboard)), same(state));
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(find.text('Continuar'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar preparação').last);
    await tester.pump();
    final pausedTime = tester.widget<Text>(timer).data;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Text>(timer).data, pausedTime);
    await tester.tap(find.byKey(const ValueKey('activity-session-bubble')));
    await tester.pump();
    expect(find.text('Continuar'), findsOneWidget);
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(ActivitySessionOverlay.isActive, isFalse);
    expect(AppBottomActionVisibility.replaced.value, isFalse);
    expect(find.byKey(const ValueKey('activity-session-bubble')), findsNothing);
    expect(find.text('原页面'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
