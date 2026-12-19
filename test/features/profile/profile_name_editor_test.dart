import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/profile/profile_edit_widgets.dart';

Future<void> openEditor(
  WidgetTester tester,
  Future<void> Function(String) save,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ProfileNameEditor(
                  title: 'Nome',
                  initial: 'Clara',
                  onSave: save,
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
}

void main() {
  testWidgets('unchanged name returns without write or keyboard', (
    tester,
  ) async {
    var calls = 0;
    await openEditor(tester, (_) async {
      calls++;
    });
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byType(FilledButton), findsNothing);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byType(ProfileNameEditor), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('typing coalesces saves and stays on reference input page', (
    tester,
  ) async {
    final values = <String>[];
    await openEditor(tester, (v) async {
      values.add(v);
    });
    await tester.enterText(find.byType(TextField), 'N');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), ' New Name ');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(values, ['New Name']);
    expect(find.byType(ProfileNameEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(values.length, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'failed autosave preserves input and back retries before leaving',
    (tester) async {
      var calls = 0;
      await openEditor(tester, (v) async {
        calls++;
        if (calls == 1) throw Exception('Save failed');
      });
      await tester.enterText(find.byType(TextField), 'New Name');
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(find.textContaining('Save failed'), findsOneWidget);
      expect(find.byType(ProfileNameEditor), findsOneWidget);
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.byType(ProfileNameEditor), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('pending save serializes latest value before back completes', (
    tester,
  ) async {
    final pending = Completer<void>();
    final values = <String>[];
    await openEditor(tester, (v) {
      values.add(v);
      return values.length == 1 ? pending.future : Future.value();
    });
    await tester.enterText(find.byType(TextField), 'First');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.enterText(find.byType(TextField), 'Final');
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pump();
    expect(values, ['First']);
    expect(find.byType(ProfileNameEditor), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(values, ['First', 'Final']);
    expect(find.byType(ProfileNameEditor), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a dialog covering a pending back never authorizes later unsaved edits',
    (tester) async {
      final pending = Completer<void>();
      await openEditor(tester, (_) => pending.future);
      final editor = find.byType(ProfileNameEditor);
      final context = tester.element(editor);
      final route = ModalRoute.of(context)!;
      await tester.enterText(find.byType(TextField), 'First');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(title: Text('dialog')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('dialog'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(editor, findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Second');
      await tester.pump();
      expect(route.popDisposition, RoutePopDisposition.doNotPop);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(route.popDisposition, RoutePopDisposition.pop);
    },
  );
}
