import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_history_page.dart';

void main() {
  testWidgets('本地保存的会话可从历史列表重新打开', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await LocalActivitySessionStore(null).save({
      'activityName': 'Treino real',
      'durationMilliseconds': 120000,
      'effort': 7,
      'completedSets': 3,
      'endedAt': '2026-12-01T12:00:00Z',
    });
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ActivityHistoryPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Treino real'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Treino real'));
    await tester.pumpAndSettle();
    expect(find.text('Treino salvo neste dispositivo'), findsWidgets);
    expect(find.text('00:02:00'), findsOneWidget);
    expect(find.text('7 / 10'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar atividade'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Esta atividade será removida deste dispositivo. Isso não pode ser desfeito.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(find.text('Treino real'), findsNothing);
    expect(await LocalActivitySessionStore(null).load(), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
