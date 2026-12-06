import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/reading/data/reading_library.dart';
import 'package:new_jcvital/features/reading/data/remote_reading_library.dart';
import 'package:new_jcvital/features/reading/domain/reading_article.dart';
import 'package:new_jcvital/features/reading/domain/reading_trend.dart';
import 'package:new_jcvital/features/reading/presentation/reading_home_section.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<ReadingArticle> catalog;

  setUpAll(() async {
    catalog = await ReadingLibrary.load();
  });

  test(
    'the ten reference articles have bundled covers and translated blocks',
    () async {
      expect(catalog.map((article) => article.id).toSet(), hasLength(10));
      expect(catalog.map((article) => article.topic).toSet(), hasLength(10));
      expect(catalog.take(2).map((article) => article.id), [
        'zona2',
        'descanso',
      ]);
      for (final article in catalog) {
        final image = await rootBundle.load(article.cover);
        expect(image.lengthInBytes, greaterThan(1000));
        expect(article.portuguese.blocks, isNotEmpty);
        expect(
          article.english.blocks.map((b) => b.kind),
          article.portuguese.blocks.map((b) => b.kind),
        );
      }
      expect(
        catalog
            .firstWhere((article) => article.id == 'sono')
            .matches('Cafe', 'pt_BR'),
        isTrue,
      );
    },
  );

  test('weekly aggregates preserve measured zero and ignore absent days', () {
    const trend = ReadingTrend([25, null, 50, null, 0, null, 25, 0]);
    expect(trend.week, 18.75);
    expect(trend.measuredDays, 4);
    expect(trend.month, isNull);
    expect(const ReadingTrend([null, null]).week, isNull);
  });

  test('published article markup becomes safe, structured reading blocks', () {
    final markdown = readingContentBlocks(
      '## Section\n\nA **short** paragraph.\n\n> Quote\n\n- First',
      'markdown',
    );
    expect(markdown.map((block) => block.kind), [
      ReadingBlockKind.heading,
      ReadingBlockKind.paragraph,
      ReadingBlockKind.quote,
      ReadingBlockKind.paragraph,
    ]);
    expect(markdown[1].text, 'A short paragraph.');
    expect(markdown.last.text, '• First');
    final html = readingContentBlocks(
      '<article><h2>A &amp; B</h2><script>private()</script><p>Content</p></article>',
      'html',
    );
    expect(html.map((block) => block.text), ['A & B', 'Content']);
  });

  testWidgets(
    'home opens listings, combines search and topic, and restores the list',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      ReadingDestination? target;
      await tester.runAsync(() async {
        await tester.pumpWidget(
          _app(
            const Locale('pt', 'BR'),
            ReadingHomeSection(
              onDestination: (_, destination) => target = destination,
              loadMetric: (_) async => const ReadingTrend([null, 40, 60]),
            ),
          ),
        );
        await ReadingLibrary.load();
      });
      await tester.pumpAndSettle();
      expect(find.text('Leituras'), findsOneWidget);
      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('Buscar entre 10 leituras'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Sono'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pumpAndSettle();
      const title = 'Café depois das 15h e o seu sono profundo';
      expect(find.text(title), findsOneWidget);
      expect(find.text('Descanso também é treino'), findsNothing);
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text('SEU SONO PROFUNDO · ÚLTIMOS 7 DIAS'), findsOneWidget);
      final action = find.text('Ver meu sono profundo');
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await tester.tap(action);
      expect(target, ReadingDestination.sleep);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('cafe'), findsOneWidget);
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'English opens a featured article directly and shows missing data',
    (tester) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          _app(
            const Locale('en'),
            ReadingHomeSection(
              onDestination: (_, _) {},
              loadMetric: (_) async => null,
            ),
          ),
        );
        await ReadingLibrary.load();
      });
      await tester.pumpAndSettle();
      await tester.tap(find.text('Build your base with zone 2'));
      await tester.pumpAndSettle();
      expect(find.text('Build your base with zone 2'), findsOneWidget);
      expect(find.text('No data available for this period.'), findsOneWidget);
      expect(find.text('Buscar entre 10 leituras'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _app(Locale locale, Widget home) => MaterialApp(
  locale: locale,
  theme: AppTheme.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: home)),
);
