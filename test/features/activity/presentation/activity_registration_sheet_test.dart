import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/components/app_frosted_modal_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_registration_sheet.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_saved_session_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import '../activity_type_directory_test_support.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(removeActivityTypeDirectoryTestLoader);
  testWidgets('persists a manual activity and opens its saved detail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ActivityRegistrationSheet.show(context, initialDay: 1),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(AppFrostedModalSheet), findsOneWidget);
    expect(find.text('Registrar atividade'), findsOneWidget);
    expect(find.text('53'), findsOneWidget);
    expect(find.textContaining('carga estimada de exemplo'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('registration-effort')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    final scale = find.byKey(const Key('registration-effort'));
    await tester.tapAt(tester.getTopLeft(scale) + const Offset(10, 40));
    await tester.pumpAndSettle();
    expect(find.text('12'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ActivitySavedSessionSheet), findsOneWidget);
    expect(find.byType(AppFrostedModalSheet), findsOneWidget);
    expect(find.text('Funcional'), findsOneWidget);
    final record = (await LocalActivitySessionStore(null).load()).single;
    expect(record['activityId'], 'funcional');
    expect(record['source'], 'manual');
    expect(record['durationMilliseconds'], 45 * 60000);
    expect(record['effort'], 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
    expect(find.text('Registrar atividade'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('窄屏可选择运动并取消时间滚轮', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ActivityRegistrationSheet.show(context, initialDay: 1),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Funcional'));
    await tester.pumpAndSettle();
    expect(find.text('MODALIDADE'), findsWidgets);
    await tester.tap(find.text('Corrida').first);
    await tester.pumpAndSettle();
    expect(find.text('Corrida'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Começou às'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Começou às'));
    await tester.pumpAndSettle();
    expect(find.byType(AppFrostedModalSheet), findsNWidgets(2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('07:15'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Corrida'), findsOneWidget);
    expect(
      (await LocalActivitySessionStore(null).load()).single['activityId'],
      'corrida',
    );
    expect(
      (await LocalActivitySessionStore(null).load()).single['source'],
      'manual',
    );
    expect(find.byType(ActivitySavedSessionSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('点击登记面板外部关闭且不保存草稿', (tester) async {
    tester.view.physicalSize = const Size(400, 804);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActivityRegistrationSheet.show(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityRegistrationSheet), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityRegistrationSheet), findsNothing);
    expect(await LocalActivitySessionStore(null).load(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('嵌套导航下登记日期显示在面板上方并可返回', (tester) async {
    tester.view.physicalSize = const Size(424, 901);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final nestedNavigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          key: nestedNavigator,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => ActivityRegistrationSheet.show(context),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      ),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outro dia'));
    await tester.pumpAndSettle();
    final calendar = find.byKey(const ValueKey('day-calendar-background'));
    expect(calendar, findsOneWidget);
    expect(
      Navigator.of(tester.element(calendar)),
      nestedNavigator.currentState,
    );
    await tester.tap(find.byKey(const ValueKey('day-calendar-date-0')));
    await tester.pumpAndSettle();
    expect(calendar, findsNothing);
    expect(find.byType(ActivityRegistrationSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
