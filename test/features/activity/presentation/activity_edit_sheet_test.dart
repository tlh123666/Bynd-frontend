import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_edit_effort_selector.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_edit_sheet.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_effort_scale.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_selection_sheet.dart';
import '../activity_type_directory_test_support.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(removeActivityTypeDirectoryTestLoader);

  testWidgets('类型、距离和强度在本地草稿中编辑，失败保留内容后可重试', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final start = DateTime.now().subtract(const Duration(days: 2));
    final session = <String, dynamic>{
      'activityId': 'corrida',
      'activityName': 'Corrida',
      'startedAt': DateTime(
        start.year,
        start.month,
        start.day,
        8,
      ).toUtc().toIso8601String(),
      'durationMilliseconds': 300000,
      'distanceMeters': 5000.0,
    };
    Map<String, Object?>? result;
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await ActivityEditSheet.show(
                  context,
                  session: session,
                  onSave: (next) async {
                    attempts++;
                    if (attempts == 1) throw StateError('disk full');
                  },
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Editar atividade'), findsOneWidget);
    expect(
      tester
          .widget<ActivityEditEffortSelector>(
            find.byType(ActivityEditEffortSelector),
          )
          .value,
      isNull,
    );
    await tester.tap(find.text('Corrida'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ActivitySelectionSheet), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Caminhada');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Caminhada').last);
    await tester.pumpAndSettle();
    expect(find.text('Caminhada'), findsOneWidget);
    final distance = find.text('Distância');
    await tester.ensureVisible(distance);
    await tester.tap(distance);
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoPicker>(find.byType(CupertinoPicker))
        .scrollController!
        .jumpToItem(55);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(find.text('5.5 km'), findsOneWidget);
    final scale = find.byType(ActivityEffortScale);
    await tester.ensureVisible(scale);
    final rect = tester.getRect(scale);
    await tester.tapAt(Offset(rect.left + rect.width * .55, rect.center.dy));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ActivityEditEffortSelector>(
            find.byType(ActivityEditEffortSelector),
          )
          .value,
      6,
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Editar atividade'), findsOneWidget);
    expect(
      find.text('Não foi possível salvar. Tente novamente.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(result?['activityId'], 'caminhada');
    expect(result?['distanceMeters'], 5500);
    expect(result?['effort'], 6);
    expect(result?['durationMilliseconds'], 300000);
    expect(tester.takeException(), isNull);
  });

  testWidgets('关闭或取消滚轮不会保存编辑；小屏幕可滚动且无溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 590);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActivityEditSheet.show(
                context,
                session: {
                  'activityId': 'corrida',
                  'activityName': 'Corrida',
                  'startedAt': '2026-01-01T10:00:00Z',
                  'durationMilliseconds': 0,
                },
                onSave: (_) async => saves++,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Começou às'));
    await tester.tap(find.text('Começou às'));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoPicker>(find.byType(CupertinoPicker).first)
        .scrollController!
        .jumpToItem(9);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(find.text('Editar atividade'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('时长滚轮确认原刻度保留秒级精度', (tester) async {
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ActivityEditSheet.show(
                context,
                session: {
                  'activityId': 'corrida',
                  'startedAt': '2026-01-01T10:00:00Z',
                  'durationMilliseconds': 330123,
                },
                onSave: (_) async => saves++,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Duração'));
    await tester.tap(find.text('Duração'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(find.text('Editar atividade'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('嵌套导航中其他日期显示在编辑面板上方，选择后返回编辑', (tester) async {
    tester.view.physicalSize = const Size(418, 901);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final nestedNavigator = GlobalKey<NavigatorState>();
    final today = DateTime.now();
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          key: nestedNavigator,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => ActivityEditSheet.show(
                    context,
                    session: {
                      'activityId': 'corrida',
                      'startedAt': DateTime(
                        today.year,
                        today.month,
                        today.day,
                        8,
                      ).toUtc().toIso8601String(),
                      'durationMilliseconds': 60000,
                    },
                    onSave: (_) async {},
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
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
    expect(find.text('Editar atividade'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
