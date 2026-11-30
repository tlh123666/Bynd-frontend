import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:new_jcvital/features/atlas/presentation/pages/mapa_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget wrap() => MaterialApp(
    locale: const Locale('pt', 'BR'),
    supportedLocales: const <Locale>[Locale('pt', 'BR'), Locale('en')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: const MapaPage(),
  );

  testWidgets('Mapa 页还原原型的全部区块与 Hero 数字', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('7'), findsOneWidget);
    expect(find.text('em 10'), findsOneWidget);
    expect(find.text('CONFIRMADO'), findsWidgets);
    expect(find.text('Hoje à noite'), findsOneWidget);
    expect(find.text('Marcar no Diário'), findsOneWidget);
    expect(find.text('Seus padrões'), findsOneWidget);
    expect(find.text('Em teste'), findsOneWidget);
    expect(find.text('O que vem aí'), findsOneWidget);
    expect(find.text('Só a pulseira vê'), findsOneWidget);
    expect(
      find.text('Deitando até 23h15, você acorda melhor.'),
      findsOneWidget,
    );
  });

  testWidgets('Ver todos 展开后显示第五条模式，Ver menos 可收起', (tester) async {
    // 整页内容较长，给足视口让折叠按钮落在可点击区域中部。
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Vinho no domingo'), findsOneWidget);
    expect(find.text('Na fase lútea, a recuperação cai'), findsNothing);

    await tester.tap(find.text('Ver todos (5)'));
    await tester.pumpAndSettle();
    expect(find.text('Na fase lútea, a recuperação cai'), findsOneWidget);
    expect(find.text('Ver menos'), findsWidgets);

    await tester.tap(find.text('Ver menos').first);
    await tester.pumpAndSettle();
    expect(find.text('Na fase lútea, a recuperação cai'), findsNothing);
  });

  testWidgets('提醒按钮在两种状态间切换并持久化', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Lembrar às 22h30'), findsOneWidget);
    await tester.tap(find.text('Lembrar às 22h30'));
    await tester.pumpAndSettle();
    expect(find.text('Lembrete às 22h30'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('mapa_reminder_2230'), isTrue);
  });

  testWidgets('Por que 23h15 打开 Atlas 解释对话', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Por que 23h15?'));
    await tester.pumpAndSettle();
    expect(find.text('Como desacelerar antes de deitar?'), findsOneWidget);
    expect(find.text('Perguntar ao Atlas'), findsOneWidget);
  });

  testWidgets('滚动时山图随内容上移，顶栏叠加渐变遮罩', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mapa-topbar-scrim')), findsNothing);
    final photoBefore = tester.getTopLeft(find.byKey(const Key('mapa-photo')));

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mapa-topbar-scrim')), findsOneWidget);
    final photoAfter = tester.getTopLeft(find.byKey(const Key('mapa-photo')));
    expect(photoAfter.dy, lessThan(photoBefore.dy - 150));
  });

  testWidgets('窄屏大字号下不出现渲染溢出', (tester) async {
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        child: MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const <Locale>[Locale('pt', 'BR'), Locale('en')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const MapaPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
