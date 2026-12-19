import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/device/application/device_controller.dart';
import 'package:new_jcvital/features/device/application/device_scope.dart';
import 'package:new_jcvital/features/device/presentation/pages/device_pairing_page.dart';
import 'package:new_jcvital/features/profile/profile_edit_widgets.dart';
import 'features/device/device_test_support.dart';

Future<void> systemGesture(
  WidgetTester tester,
  String method, [
  double progress = 0,
]) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    const StandardMethodCodec().encodeMethodCall(
      MethodCall(method, {
        'touchOffset': [5.0, 300.0],
        'progress': progress,
        'swipeEdge': 0,
      }),
    ),
    (_) {},
  );
  await tester.pump();
}

Future<void> swipe(WidgetTester t, {bool cancel = false}) async {
  final drag = await t.startGesture(const Offset(2, 280));
  await drag.moveBy(const Offset(30, 0));
  await t.pump();
  await drag.moveBy(Offset(cancel ? 70 : 550, 0));
  await t.pump(const Duration(milliseconds: 200));
  final nav = t.state<NavigatorState>(find.byType(Navigator).last);
  expect(nav.userGestureInProgress, isTrue);
  final top = find.byType(Scaffold).last;
  expect(t.getTopLeft(top).dx, greaterThan(0));
  await drag.up();
  await t.pumpAndSettle();
}

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('$platform: cancel, complete and close only one route', (
      t,
    ) async {
      final controller = DeviceController(
        repository: TestDeviceRepository(testDeviceStore()),
        gateway: TestDeviceGateway(),
        isDemo: true,
      );
      addTearDown(controller.dispose);
      final key = GlobalKey<NavigatorState>();
      await t.pumpWidget(
        DeviceScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.dark.copyWith(platform: platform),
            home: Builder(
              builder: (context) => NavigatorPopHandler<Object?>(
                onPopWithResult: (value) => key.currentState!.maybePop(value),
                child: AppNavigatorVisibility(
                  active: ModalRoute.isCurrentOf(context)!,
                  child: Navigator(
                    key: key,
                    onGenerateRoute: (_) => MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(body: Text('base')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final nav = key.currentState!;
      Future<void> open() async {
        nav.push(
          MaterialPageRoute<void>(builder: (_) => const DevicePairingPage()),
        );
        await t.pumpAndSettle();
      }

      await open();
      final page = find.byType(DevicePairingPage);
      final original = t.state(page);
      if (platform == TargetPlatform.iOS) {
        await t.dragFrom(const Offset(180, 280), const Offset(550, 0));
        await t.pumpAndSettle();
        expect(page, findsOneWidget);
        await swipe(t, cancel: true);
        expect(t.state(page), same(original));
        expect(t.getTopLeft(page).dx, 0);
        await swipe(t);
      } else {
        showDialog<void>(
          context: t.element(page),
          builder: (_) => const AlertDialog(title: Text('top')),
        );
        await t.pumpAndSettle();
        await systemGesture(t, 'startBackGesture');
        expect(nav.userGestureInProgress, isFalse);
        await systemGesture(t, 'commitBackGesture');
        await t.pumpAndSettle();
        expect(find.text('top'), findsNothing);
        expect(page, findsOneWidget);
        await systemGesture(t, 'startBackGesture');
        await systemGesture(t, 'updateBackGestureProgress', .35);
        expect(nav.userGestureInProgress, isTrue);
        await systemGesture(t, 'cancelBackGesture');
        await t.pumpAndSettle();
        expect(t.state(page), same(original));
        await systemGesture(t, 'startBackGesture');
        await systemGesture(t, 'updateBackGestureProgress', .85);
        await systemGesture(t, 'commitBackGesture');
        await t.pumpAndSettle();
      }
      expect(find.text('base'), findsOneWidget);
      expect(nav.canPop(), isFalse);
      await open();
      await t.tap(find.byTooltip('Fechar'));
      await t.pumpAndSettle();
      expect(nav.canPop(), isFalse);
      expect(find.text('base'), findsOneWidget);
      if (platform == TargetPlatform.android) {
        await open();
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(nav.canPop(), isFalse);
      }
    });
  }

  testWidgets(
    'iOS profile editor protects pending edits then allows gestures',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark.copyWith(platform: TargetPlatform.iOS),
          home: const Scaffold(),
        ),
      );
      final nav = t.state<NavigatorState>(find.byType(Navigator));
      final route = MaterialPageRoute<void>(
        builder: (_) => ProfileNameEditor(
          title: 'Edit',
          initial: 'A',
          onSave: (_) async {},
        ),
      );
      nav.push(route);
      await t.pumpAndSettle();
      expect(route.popGestureEnabled, isTrue);
      await t.enterText(find.byType(TextField), 'B');
      await t.pump();
      expect(route.popGestureEnabled, isFalse);
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(route.popGestureEnabled, isTrue);
      await swipe(t);
      expect(nav.canPop(), isFalse);
    },
  );

  testWidgets('iOS keeps horizontal paging outside the edge', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark.copyWith(platform: TargetPlatform.iOS),
        home: const Scaffold(),
      ),
    );
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    final pages = PageController(initialPage: 1);
    addTearDown(pages.dispose);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: PageView(
            controller: pages,
            children: const [Text('a'), Text('b')],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.dragFrom(const Offset(150, 280), const Offset(530, 0));
    await t.pumpAndSettle();
    expect(pages.page, 0);
    expect(nav.canPop(), isTrue);
    await swipe(t);
    expect(nav.canPop(), isFalse);
  });
}
