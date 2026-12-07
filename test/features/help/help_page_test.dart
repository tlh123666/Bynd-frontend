import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/help/data/help_library.dart';
import 'package:new_jcvital/features/help/presentation/help_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(HelpLibrary.load);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'reference topics and articles are searchable in both languages',
    () async {
      final library = await HelpLibrary.load();
      expect(library.articles, hasLength(59));
      expect(
        library.articles.firstWhere((article) => article.id == 'senha').actions,
        contains('account-email'),
      );
      expect(
        library.articles
            .firstWhere((article) => article.id == 'exame')
            .featureUnavailable,
        isTrue,
      );
      expect(
        library.articles
            .where((article) => article.matches('pulseira nao conecta', false))
            .map((article) => article.id),
        contains('conecta'),
      );
      expect(
        library.articles
            .where((article) => article.matches('plans and targets', true))
            .map((article) => article.id),
        contains('objetivos'),
      );
    },
  );

  testWidgets('opens search results and offers support after a negative vote', (
    tester,
  ) async {
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HelpPage(
          userId: 'reader',
          openFeature: (_, key) async => opened.add(key),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mais buscadas'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'pulseira nao conecta');
    await tester.pumpAndSettle();
    await tester.tap(find.text('A pulseira não conecta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Não'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Falar com o suporte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perguntar ao Atlas'));
    expect(opened, ['support']);
    expect(tester.takeException(), isNull);
  });
}
