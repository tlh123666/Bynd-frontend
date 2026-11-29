import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_live_session_page.dart';

void main() {
  testWidgets('倒计时结束后进入本地会话，结束前需要确认', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Corrida',
        ),
      ),
    );
    expect(find.text('3'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Sessão local · não salva'), findsOneWidget);
    await tester.tap(find.text('Pausar'));
    await tester.pump();
    expect(find.text('Continuar'), findsOneWidget);
    await tester.tap(find.text('Finalizar'));
    await tester.pumpAndSettle();
    expect(
      find.text('A sessão e o percurso serão descartados.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Sessão local · não salva'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('后台暂停后回到前台提示并允许手动恢复', (tester) async {
    final location = ActivityLocationController();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityLiveSessionPage(
          location: location,
          recordRoute: false,
          activityName: 'Corrida',
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(
      find.text('Pausado em segundo plano · toque em Continuar'),
      findsOneWidget,
    );
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(
      find.text('Pausado em segundo plano · toque em Continuar'),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
