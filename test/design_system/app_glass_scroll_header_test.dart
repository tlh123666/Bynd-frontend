import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/components/app_glass_scroll_header.dart';
import 'package:new_jcvital/design_system/components/app_header_scrim.dart';

void main() {
  testWidgets(
    'pinned header fades in and shortens its blur on downward scroll',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: AppGlassScrollHeader(
                topExtension: 24,
                height: 58,
                header: const Center(child: Text('Settings')),
                body: (inset) => ListView.builder(
                  controller: controller,
                  padding: EdgeInsets.only(top: inset),
                  itemCount: 40,
                  itemExtent: 32,
                  itemBuilder: (_, index) => Text('Setting $index'),
                ),
              ),
            ),
          ),
        ),
      );

      final scrim = find.byType(AppHeaderScrim);
      final title = tester.getRect(find.text('Settings'));
      expect(scrim, findsNothing);

      controller.jumpTo(35);
      await tester.pumpAndSettle();
      expect(tester.widget<AppHeaderScrim>(scrim).reveal, .5);
      expect(tester.getRect(scrim).top, 0);
      expect(tester.getSize(scrim).height, 24 + 58 + 80);
      expect(find.byType(BackdropFilter), findsNWidgets(6));

      controller.jumpTo(150);
      await tester.pumpAndSettle();
      expect(tester.widget<AppHeaderScrim>(scrim).reveal, 1);
      expect(tester.getSize(scrim).height, 24 + 58 + 40);
      expect(tester.getRect(find.text('Settings')), title);

      controller.jumpTo(140);
      await tester.pumpAndSettle();
      expect(tester.getSize(scrim).height, 24 + 58 + 80);
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(scrim, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
