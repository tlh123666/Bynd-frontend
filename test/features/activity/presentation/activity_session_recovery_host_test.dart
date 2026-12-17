import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_session_recovery_host.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_session_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../activity_type_directory_test_support.dart';

void main() {
  final store = LocalActivitySessionStore(null);
  final start = DateTime(2026, 12, 17, 10, 30);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(removeActivityTypeDirectoryTestLoader);
  Future<void> open(WidgetTester tester, {bool small = false}) async {
    tester.view.physicalSize = small
        ? const Size(320, 480)
        : const Size(1200, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await store.saveActive({
      'sessionId': 'current',
      'activityName': 'Corrida',
      'activityId': 'corrida',
      'startedAt': start.toUtc().toIso8601String(),
      'elapsedMilliseconds': 65000,
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(small ? 1.5 : 1)),
          child: child!,
        ),
        home: const Scaffold(
          body: ActivitySessionRecoveryHost(child: SizedBox.expand()),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final button = find.widgetWithText(AppButton, label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('shows local start and elapsed, cancels and confirms discard', (
    tester,
  ) async {
    await open(tester);
    final sheet = find.byType(AppFrostedModalSheet);
    expect(tester.getSize(sheet).width, 520);
    expect(tester.getBottomLeft(sheet).dy, 850);
    expect(find.text('Corrida'), findsOneWidget);
    expect(find.text('01:05'), findsOneWidget);
    expect(find.textContaining('10:30'), findsOneWidget);
    await tap(tester, 'Descartar');
    expect(find.text('Descartar este treino?'), findsOneWidget);
    expect(await store.loadActive(), isNotNull);
    await tap(tester, 'Cancelar');
    expect(find.text('Retomar o treino?'), findsOneWidget);
    expect(await store.loadActive(), isNotNull);
    await tap(tester, 'Descartar');
    await tap(tester, 'Descartar');
    expect(await store.loadActive(), isNull);
    expect(sheet, findsNothing);
  });
  testWidgets(
    'small screen back cancels discard, resume opens paused from cold start',
    (tester) async {
      await open(tester, small: true);
      await tap(tester, 'Descartar');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await store.loadActive(), isNotNull);
      await tap(tester, 'Retomar');
      expect(ActivitySessionOverlay.isActive, isTrue);
      expect(find.text('Continuar'), findsOneWidget);
      ActivitySessionOverlay.dismiss();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
