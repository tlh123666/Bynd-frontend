import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_chat_page.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_memory_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('reference notebook icon opens the connected memory layer', (
    tester,
  ) async {
    final seen = <String>[];
    final repo = AtlasRepository(
      ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          seen.add(request.url.path);
          return http.Response(
            jsonEncode({
              'code': 200,
              'data': {'items': [], 'categories': []},
            }),
            200,
          );
        }),
      ),
    );
    addTearDown(repo.dispose);
    await tester.pumpWidget(
      AtlasScope(
        repository: repo,
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AtlasChatPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('atlas-insights-button')), findsNothing);
    final button = find.byKey(const ValueKey('atlas-memory-button'));
    final icon = tester.widget<AppSvgIcon>(
      find.descendant(of: button, matching: find.byType(AppSvgIcon)),
    );
    expect(icon.asset, 'assets/icons/site/atlas-memory.svg');
    expect(icon.size, 20);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(AtlasMemoryLayer), findsOneWidget);
    expect(seen, contains('/api/v1/me/ai/memories'));
    expect(tester.takeException(), isNull);
  });
}
