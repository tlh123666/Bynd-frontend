import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/insights_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

/// A pushed route is not a descendant of the `AtlasScope` that lives inside
/// the authenticated home route. The Atlas tab now injects the repository
/// explicitly, so this page must render without any InheritedWidget above it.
ApiClient _api() => ApiClient(
  baseUrl: Uri.parse('https://example.org/api/v1'),
  tokenProvider: () async => 'test-token',
  client: MockClient(
    (request) async => http.Response(
      jsonEncode({
        'code': 200,
        'data': {'items': <dynamic>[]},
      }),
      200,
      headers: {'content-type': 'application/json'},
    ),
  ),
);

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: const <Locale>[Locale('pt', 'BR')],
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: home,
);

void main() {
  testWidgets('InsightsPage renders with an injected repository, no AtlasScope',
      (tester) async {
    final api = _api();
    addTearDown(api.close);

    await tester.pumpWidget(
      _app(InsightsPage(repository: AtlasRepository(api))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Insights'), findsOneWidget);
    // The empty-state copy comes from the backend response, not a fixture.
    expect(find.textContaining('Nenhum insight ainda'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('InsightsPage still works when reached through AtlasScope', (
    tester,
  ) async {
    final api = _api();
    addTearDown(api.close);

    await tester.pumpWidget(
      _app(
        AtlasScope(
          repository: AtlasRepository(api),
          child: const InsightsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Insights'), findsOneWidget);
    expect(find.textContaining('Nenhum insight ainda'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
