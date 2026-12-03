import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';

void main() {
  testWidgets(
    'the glass notice appears over a sheet and replaces its predecessor',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (sheet) => SizedBox(
                    height: 350,
                    child: Column(
                      children: [
                        TextButton(
                          onPressed: () =>
                              AppNotice.showGlassToast(sheet, 'Day saved'),
                          child: const Text('Save'),
                        ),
                        TextButton(
                          onPressed: () =>
                              AppNotice.showGlassToast(sheet, 'Meal saved'),
                          child: const Text('Save meal'),
                        ),
                      ],
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Day saved'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(find.text('Save meal'));
      await tester.pumpAndSettle();
      expect(find.text('Day saved'), findsNothing);
      expect(find.text('Meal saved'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.text('Meal saved'), findsNothing);
      expect(find.text('Save meal'), findsOneWidget);
    },
  );
}
