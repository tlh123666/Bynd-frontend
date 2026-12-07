import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/profile/cycle_settings_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Urbanist',
    )..addFont(rootBundle.load('assets/fonts/Urbanist.ttf'))).load();
  });
  Future<void> open(
    WidgetTester tester,
    Future<Map<String, dynamic>> Function(Map<String, dynamic>) save,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: CycleSettingsPage(
          settings: const {
            'trackingEnabled': true,
            'reproductiveStage': 'menstruating',
            'typicalCycleDays': 28,
            'typicalPeriodDays': 5,
            'lastPeriodStartedOn': '2026-11-12',
          },
          onSave: save,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('viewing settings and returning makes no writes', (tester) async {
    var writes = 0;
    await open(tester, (data) async {
      writes++;
      return data;
    });
    await tester.tap(find.text('Seu momento'));
    await tester.pumpAndSettle();
    expect(find.text('Ciclo menstrual'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(writes, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('temperature summary can be explicitly enabled and saved', (
    tester,
  ) async {
    Map<String, dynamic>? saved;
    await open(tester, (value) async {
      saved = value;
      return value;
    });
    await tester.tap(find.text('Seu ciclo'));
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('cycle-temperature-tracking'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: toggle, matching: find.byType(GestureDetector)).first,
    );
    await tester.pumpAndSettle();
    expect(saved?['temperatureTracking'], isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('pregnancy is persisted and hides cycle and reminders', (
    tester,
  ) async {
    Map<String, dynamic>? saved;
    await open(tester, (data) async {
      saved = data;
      return data;
    });
    await tester.tap(find.text('Seu momento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Estou gr\u00e1vida'));
    await tester.pumpAndSettle();
    expect(saved!['reproductiveStage'], 'pregnant');
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Gr\u00e1vida'), findsOneWidget);
    expect(find.text('Seu ciclo'), findsNothing);
    expect(find.text('Avisos'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'method choices scroll and failed save keeps selection for retry',
    (tester) async {
      var fail = true;
      await open(tester, (data) async {
        if (fail) throw Exception('Falha ao salvar');
        return data;
      });
      await tester.tap(find.text('M\u00e9todo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DIU de cobre'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Falha ao salvar'), findsOneWidget);
      expect(find.text('Nenhum'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('DIU de cobre'));
      await tester.pumpAndSettle();
      expect(find.text('DIU de cobre'), findsOneWidget);
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(find.text('Seu momento'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('reminder switch persists and cancels wheel without saving', (
    tester,
  ) async {
    var writes = 0;
    Map<String, dynamic>? saved;
    await open(tester, (data) async {
      writes++;
      saved = data;
      return data;
    });
    await tester.tap(find.text('Avisos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avisar com'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(writes, 0);
    await tester.tap(find.byKey(const Key('cycle-period-reminder')));
    await tester.pumpAndSettle();
    expect(saved!['periodReminderEnabled'], false);
    expect(find.text('Avisar com'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('double close while wheel reverses only closes the wheel', (
    tester,
  ) async {
    await open(tester, (data) async => data);
    await tester.tap(find.text('Avisos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avisar com'));
    await tester.pumpAndSettle();
    final close = tester
        .widget<IconButton>(
          find.byWidgetPredicate(
            (w) => w is IconButton && w.tooltip == 'Fechar',
          ),
        )
        .onPressed!;
    close();
    close();
    await tester.pumpAndSettle();
    expect(find.text('Avisar com'), findsOneWidget);
    expect(find.text('Seu momento'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'pending settings save can finish after the entire page is removed',
    (tester) async {
      final saved = Completer<Map<String, dynamic>>();
      await open(tester, (_) => saved.future);
      await tester.tap(find.text('Seu momento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Estou gr\u00e1vida'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      saved.complete({'reproductiveStage': 'pregnant'});
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
