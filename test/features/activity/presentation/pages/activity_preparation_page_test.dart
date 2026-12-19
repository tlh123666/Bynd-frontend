import 'package:new_jcvital/design_system/theme/app_theme.dart';
import 'dart:async';
import 'package:new_jcvital/features/activity/data/training_goal.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'package:new_jcvital/features/device/application/device_controller.dart';
import 'package:new_jcvital/features/device/application/device_scope.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import '../../../device/device_test_support.dart';
import '../../application/activity_location_controller_test.dart'
    show FakeLocationSource, point;

import 'package:new_jcvital/features/activity/presentation/pages/activity_preparation_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_preparation_controls.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_session_overlay.dart';
import '../../activity_type_directory_test_support.dart';

class _BatteryGateway extends TestDeviceGateway {
  bool connected = true;

  @override
  Future<DeviceSnapshot> read(DeviceSnapshot device) async =>
      device.copyWith(batteryPercent: 37, connected: connected);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt_BR');
  });
  tearDown(removeActivityTypeDirectoryTestLoader);

  testWidgets('准备页随手环配对、电量更新和断开同步显示', (tester) async {
    final gateway = _BatteryGateway();
    final controller = DeviceController(
      repository: TestDeviceRepository(testDeviceStore()),
      gateway: gateway,
      isDemo: false,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: DeviceScope(
          controller: controller,
          child: ActivityPreparationPage(
            initialActivity: ActivityDirectoryStore.instance.findById(
              'musculacao',
            )!,
          ),
        ),
      ),
    );
    expect(find.text('Pulseira desconectada'), findsOneWidget);
    await controller.pair((await controller.gateway.scan()).first);
    await tester.pump();
    expect(find.text('Pulseira 82%'), findsOneWidget);
    await controller.refresh();
    await tester.pump();
    expect(find.text('Pulseira 37%'), findsOneWidget);
    gateway.connected = false;
    await controller.refresh();
    await tester.pump();
    expect(find.text('Pulseira desconectada'), findsOneWidget);
    expect(find.textContaining('37%'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('失败可重试，迟到的推荐不会覆盖手动目标', (tester) async {
    final pending = Completer<TrainingGoal?>();
    final starts = <int?>[];
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityPreparationControls(
            activity: ActivityDirectoryStore.instance.findById('corrida')!,
            owner: 'u',
            onStart: starts.add,
            loadGoal: () async {
              if (++calls == 1) throw StateError('offline');
              return pending.future;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar atividade'));
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('load-goal-editor')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    pending.complete(
      const TrainingGoal(
        suggested: 65,
        current: 0,
        recovery: 80,
        low: 55,
        high: 75,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar atividade'));
    expect(starts, [null, 50]);
    expect(calls, 2);
  });

  testWidgets('负荷开关不弹窗，停用传空值，恢复时保留自选目标', (tester) async {
    final starts = <int?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActivityPreparationControls(
            activity: ActivityDirectoryStore.instance.findById('corrida')!,
            owner: 'owner',
            loadGoal: () async => const TrainingGoal(
              suggested: 45,
              current: 0,
              recovery: 60,
              low: 35,
              high: 55,
            ),
            onStart: starts.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('load-goal-switch'));
    final start = find.text('Iniciar atividade');
    await tester.tap(start);
    await tester.tap(find.byKey(const ValueKey('load-goal-editor')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Recuperação 60 · Hoje 0 → 45 · Alvo do dia 35–55. Carga sugerida 45.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Carga escolhida · MODERADA', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
      find.text('Carga escolhida · desligada', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(start);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(Slider), findsNothing);
    await tester.tap(start);
    expect(starts, [45, null, 50]);
  });

  for (final bottomInset in [0.0, 24.0, 34.0]) {
    testWidgets('准备面板铺满底部并避让 $bottomInset 安全区', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: EdgeInsets.only(top: 44, bottom: bottomInset),
              viewPadding: EdgeInsets.only(top: 44, bottom: bottomInset),
            ),
            child: child!,
          ),
          home: ActivityPreparationPage(
            initialActivity: ActivityDirectoryStore.instance.findById(
              'corrida',
            )!,
            locationSource: FakeLocationSource()..enabled = false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final panel = tester.getRect(
        find.byKey(const ValueKey('activity-preparation-controls')),
      );
      final button = tester.getRect(find.text('Iniciar atividade'));
      expect(panel.bottom, closeTo(900, .01));
      expect(button.bottom, lessThanOrEqualTo(900 - bottomInset - 24));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('路线运动结束后不会在组件卸载时通知定位监听器', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = FakeLocationSource();
    addTearDown(source.stream.close);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById('corrida')!,
          locationSource: source,
        ),
      ),
    );
    await tester.pump();
    final fixTime = DateTime.now();
    for (var i = 0; i < 3; i++) {
      source.stream.add(
        point(0, i, timestamp: fixTime.add(Duration(milliseconds: i * 100))),
      );
    }
    await tester.pump();
    await tester.ensureVisible(find.text('Iniciar atividade'));
    await tester.tap(find.text('Iniciar atividade'));
    await tester.pump();
    expect(ActivitySessionOverlay.isActive, isTrue);
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(ActivitySessionOverlay.isActive, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('较小屏幕放大文字时心率环和面板不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById(
            'musculacao',
          )!,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('下拉时导航固定，仪表盘和底部面板保持同步位移', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 24),
            viewPadding: const EdgeInsets.only(top: 24),
          ),
          child: child!,
        ),
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById(
            'musculacao',
          )!,
        ),
      ),
    );
    final header = find.text('Musculação');
    final heart = find.byKey(const ValueKey('preparation-heart-rate'));
    final panel = find.byKey(const ValueKey('activity-preparation-controls'));
    final unavailable = find.text('Obter clima local');
    final button = find.text('Iniciar atividade');
    final before = [
      header,
      heart,
      panel,
      unavailable,
      button,
    ].map((finder) => tester.getTopLeft(finder).dy).toList();
    final gesture = await tester.startGesture(const Offset(200, 230));
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(tester.getTopLeft(header).dy, before[0]);
    final displacement = tester.getTopLeft(heart).dy - before[1];
    expect(displacement, greaterThan(0));
    for (var i = 2; i < before.length; i++) {
      final finder = [header, heart, panel, unavailable, button][i];
      expect(
        tester.getTopLeft(finder).dy - before[i],
        closeTo(displacement, .01),
      );
    }
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, before[0]);
    expect(tester.getTopLeft(heart).dy, closeTo(before[1], .01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('准备页没有真实刷新源时不会报告成功', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById(
            'musculacao',
          )!,
        ),
      ),
    );
    await tester.dragFrom(const Offset(200, 200), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('Não foi possível atualizar'), findsOneWidget);
    expect(find.text('Atualizado'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('小屏准备页缺少天气和负荷接口数据时显示缺数状态并可开始', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById('corrida')!,
        ),
      ),
    );

    // 手动关闭默认启用的路线，验证无 GPS 时仍可开始运动。
    await tester.tap(find.byKey(const ValueKey('route-recording-switch')));
    await tester.pumpAndSettle();
    expect(find.text('Pulseira desconectada'), findsOneWidget);
    expect(find.text('Dados ilustrativos · não conectados'), findsNothing);
    expect(find.text('Frequência cardíaca indisponível'), findsWidgets);
    expect(find.text('Obter clima local'), findsOneWidget);
    expect(find.text('26°'), findsNothing);
    expect(find.text('Brasília'), findsNothing);
    expect(
      find.text('Sem sugestão · ajustar', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Preparação'), findsNothing);
    final startButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Iniciar atividade'),
    );
    expect(startButton.onPressed, isNotNull);
    await tester.ensureVisible(find.text('Iniciar atividade'));
    await tester.tap(find.text('Iniciar atividade'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('较矮屏幕可滚动查看缺数状态并开始运动', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById(
            'musculacao',
          )!,
        ),
      ),
    );
    expect(find.byType(Scrollable), findsWidgets);
    await tester.ensureVisible(find.text('Obter clima local'));
    expect(
      find.text('Sem sugestão · ajustar', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('26°'), findsNothing);
    await tester.ensureVisible(find.text('Iniciar atividade'));
    expect(tester.takeException(), isNull);
  });

  for (final id in ['corrida', 'ciclismo']) {
    testWidgets(
      '$id starts countdown without a GPS sheet even with low accuracy',
      (tester) async {
        final source = FakeLocationSource();
        await tester.pumpWidget(
          MaterialApp(
            home: ActivityPreparationPage(
              initialActivity: ActivityDirectoryStore.instance.findById(id)!,
              locationSource: source,
            ),
          ),
        );
        await tester.pumpAndSettle();
        source.stream.add(point(0, 0, accuracy: 79, timestamp: DateTime.now()));
        await tester.pump();
        expect(find.textContaining('Baixa precisão do GPS'), findsOneWidget);
        final start = find.text('Iniciar atividade');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.pump();
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(ActivitySessionOverlay.isActive, isTrue);
        expect(source.stream.hasListener, isTrue);
        expect(find.text('3'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await source.stream.close();
      },
    );
  }

  testWidgets('GPS 运动默认启用路线，关闭后恢复心率预览', (tester) async {
    final source = FakeLocationSource()..enabled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById('corrida')!,
          locationSource: source,
        ),
      ),
    );
    await tester.pump();
    final routeSwitch = find.byKey(const ValueKey('route-recording-switch'));
    expect(tester.widget<ActivityPreparationSwitch>(routeSwitch).value, isTrue);
    expect(find.byKey(const ValueKey('route-background')), findsOneWidget);
    expect(find.byKey(const ValueKey('preparation-heart-rate')), findsNothing);
    final goal = find.byKey(const ValueKey('load-goal-switch'));
    await tester.ensureVisible(goal);
    await tester.tap(goal);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    await tester.tap(routeSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<ActivityPreparationSwitch>(goal).value, isTrue);
    expect(find.text('50'), findsOneWidget);
    expect(
      tester.widget<ActivityPreparationSwitch>(routeSwitch).value,
      isFalse,
    );
    expect(
      find.byKey(const ValueKey('preparation-heart-rate')),
      findsOneWidget,
    );
    expect(source.stream.hasListener, isFalse);
    await tester.pumpWidget(const SizedBox());
    await source.stream.close();
  });

  testWidgets('定位初始化期间关闭开关不会在请求完成后重新订阅', (tester) async {
    final source = FakeLocationSource()..serviceResult = Completer<bool>();
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById(
            'ciclismo',
          )!,
          locationSource: source,
        ),
      ),
    );
    await tester.pump();
    final routeSwitch = find.byKey(const ValueKey('route-recording-switch'));
    expect(tester.widget<ActivityPreparationSwitch>(routeSwitch).value, isTrue);
    await tester.tap(routeSwitch);
    await tester.pump();
    source.serviceResult!.complete(true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<ActivityPreparationSwitch>(routeSwitch).value,
      isFalse,
    );
    expect(source.stream.hasListener, isFalse);
    expect(
      find.byKey(const ValueKey('preparation-heart-rate')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await source.stream.close();
  });

  testWidgets('从室内运动切换至骑行后默认开启路线', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = FakeLocationSource();
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById('esteira')!,
          locationSource: source,
        ),
      ),
    );
    await tester.tap(find.text('Esteira'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ciclismo');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ciclismo').last);
    await tester.pumpAndSettle();
    final routeSwitch = find.byKey(const ValueKey('route-recording-switch'));
    expect(tester.widget<ActivityPreparationSwitch>(routeSwitch).value, isTrue);
    expect(find.byKey(const ValueKey('route-background')), findsOneWidget);
    expect(source.stream.hasListener, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await source.stream.close();
  });

  testWidgets('非 GPS 运动不会启动定位或展示路线开关', (tester) async {
    final source = FakeLocationSource();
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById(
            'musculacao',
          )!,
          locationSource: source,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('route-recording-switch')), findsNothing);
    expect(
      find.byKey(const ValueKey('preparation-heart-rate')),
      findsOneWidget,
    );
    expect(source.stream.hasListener, isFalse);
    await tester.pumpWidget(const SizedBox());
    await source.stream.close();
  });

  testWidgets('常规屏幕的准备控制面板贴齐底部', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById('corrida')!,
        ),
      ),
    );

    final panel = tester.getRect(
      find.byKey(const ValueKey('activity-preparation-controls')),
    );
    final routeSwitch = tester.getRect(
      find.byKey(const ValueKey('route-recording-switch')),
    );
    expect(routeSwitch.bottom, lessThan(panel.top));
    expect(panel.bottom, greaterThan(1200));
    expect(tester.takeException(), isNull);
  });
  testWidgets('面板拖动跟手并吸附到收起位置', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById('corrida')!,
        ),
      ),
    );
    final panel = find.byKey(const ValueKey('activity-preparation-controls'));
    final before = tester.getTopLeft(panel).dy;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('activity-panel-handle'))),
    );
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();
    final during = tester.getTopLeft(panel).dy;
    expect(during, greaterThan(before + 30));
    await gesture.moveBy(const Offset(0, 150));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(panel).dy, greaterThan(during));
    expect(find.text('Iniciar atividade'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS 准备页地图可拖动，左边缘滑动返回上一级', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = FakeLocationSource();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark.copyWith(platform: TargetPlatform.iOS),
        home: const Scaffold(),
      ),
    );
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => ActivityPreparationPage(
          initialActivity: ActivityDirectoryStore.instance.findById('corrida')!,
          locationSource: source,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    source.stream.add(point(0, 0, timestamp: DateTime.now().toUtc()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(FlutterMap), findsOneWidget);
    await tester.dragFrom(const Offset(180, 300), const Offset(100, 0));
    await tester.pump();
    expect(find.byIcon(Icons.location_searching), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('activity-recenter-map')));
    await tester.pump();
    expect(find.byIcon(Icons.my_location), findsOneWidget);
    await tester.dragFrom(const Offset(2, 300), const Offset(330, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(ActivityPreparationPage), findsNothing);
    expect(nav.canPop(), isFalse);
    await tester.pumpWidget(const SizedBox());
    await source.stream.close();
  });
  testWidgets('真实设备控制器没有配对设备时刷新不会报告成功', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = TestDeviceRepository(testDeviceStore());
    final initial = await repository.restore();
    await repository.unbind(initial!.id);
    final controller = DeviceController(
      repository: repository,
      gateway: TestDeviceGateway(),
      isDemo: false,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: DeviceScope(
          controller: controller,
          child: ActivityPreparationPage(
            initialActivity: ActivityDirectoryStore.instance.findById(
              'musculacao',
            )!,
          ),
        ),
      ),
    );
    await tester.dragFrom(const Offset(200, 200), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('Não foi possível atualizar'), findsOneWidget);
    expect(find.text('Atualizado'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('准备页刷新等待设备数据读取并显示真实成功', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = DeviceController(
      repository: TestDeviceRepository(testDeviceStore()),
      gateway: TestDeviceGateway(),
      isDemo: false,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: DeviceScope(
          controller: controller,
          child: ActivityPreparationPage(
            initialActivity: ActivityDirectoryStore.instance.findById(
              'musculacao',
            )!,
          ),
        ),
      ),
    );
    await tester.dragFrom(const Offset(200, 200), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(controller.initialized, isTrue);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Atualizado'), findsOneWidget);
    expect(find.text('Demonstração atualizada'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1201));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
