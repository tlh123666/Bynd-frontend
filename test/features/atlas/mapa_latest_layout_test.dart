import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/mapa_page.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/mapa_content.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'new mapa shows confirmed count, graph and discovery lists without overflow',
    (t) async {
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: MapaPage(content: MapaDemoContent.instance),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('PADRÕES CONFIRMADOS'), findsOneWidget);
      expect(find.byKey(const Key('mapa-body-mind-chart')), findsOneWidget);
      expect(find.byKey(const Key('mapa-back')), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Suas descobertas'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(find.text('Ver todas'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('chart scrubs days and opens a selected discovery directly', (
    t,
  ) async {
    t.view.physicalSize = const Size(375, 812);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: MapaPage(content: MapaDemoContent.instance),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const Key('mapa-body-mind-chart')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    final before = t
        .widget<Text>(find.byKey(const Key('mapa-chart-date')))
        .data;
    await Scrollable.ensureVisible(
      t.element(find.byKey(const Key('mapa-body-mind-chart'))),
      alignment: .3,
    );
    await t.pumpAndSettle();
    final rect = t.getRect(find.byKey(const Key('mapa-body-mind-chart')));
    await t.tapAt(Offset(rect.left + 5, rect.center.dy));
    await t.pump();
    expect(
      t.widget<Text>(find.byKey(const Key('mapa-chart-date'))).data,
      isNot(before),
    );
    await t.scrollUntilVisible(
      find.byKey(const Key('mapa-discovery-demo_cafe')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.byKey(const Key('mapa-discovery-demo_cafe')));
    await t.pumpAndSettle();
    expect(find.text('Café depois das 15h'), findsWidgets);
    expect(find.text('no sono profundo'), findsWidgets);
    expect(t.takeException(), isNull);
  });
  const previewDir = String.fromEnvironment('BYND_PREVIEW_DIR');
  if (previewDir.isNotEmpty) {
    testWidgets('render mapa for visual comparison', (t) async {
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await (FontLoader(
        'Urbanist',
      )..addFont(rootBundle.load('assets/fonts/Urbanist.ttf'))).load();
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              fontFamily: 'Urbanist',
            ),
            locale: const Locale('pt', 'BR'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c).copyWith(
                disableAnimations: true,
                padding: const EdgeInsets.only(top: 32),
              ),
              child: child!,
            ),
            home: MapaPage(content: MapaDemoContent.instance),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(
        () => precacheImage(
          const AssetImage('assets/images/reading/mapa-arco-luz.jpg'),
          key.currentContext!,
        ),
      );
      await t.pumpAndSettle();
      Future<void> save(String name) async {
        await t.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final img = await boundary.toImage(pixelRatio: 2);
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$previewDir/$name.png',
          ).writeAsBytes(data!.buffer.asUint8List());
          img.dispose();
        });
      }

      await save('mapa-graph-top');
      await t.drag(find.byKey(const Key('mapa-scroll')), const Offset(0, -300));
      await t.pumpAndSettle();
      await save('mapa-graph-scroll');
      expect(t.takeException(), isNull);
    });
  }
}
