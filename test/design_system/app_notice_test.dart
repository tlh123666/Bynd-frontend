import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/components/app_notice.dart';

void main() {
  testWidgets('shared notice replaces previous message and can be dismissed', (tester) async {
    late BuildContext target;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      target = context;
      return const Scaffold(body: Text('Page'));
    })));
    AppNotice.success(target, 'Saved');
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    AppNotice.error(target, 'Failed');
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(find.text('Failed'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Failed'), findsNothing);
    await tester.pump(const Duration(seconds: 7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('notice auto closes and cleans up when app is disposed', (tester) async {
    late BuildContext target;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      target = context;
      return const Scaffold();
    })));
    AppNotice.success(target, 'Saved');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    AppNotice.error(target, 'Pending');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('notice is visible above a modal and survives its dismissal', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => showModalBottomSheet<void>(context: context,
        builder: (sheet) => TextButton(onPressed: () {
          AppNotice.success(sheet, 'Saved in sheet');
          Navigator.pop(sheet);
        }, child: const Text('Save'))), child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved in sheet'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
