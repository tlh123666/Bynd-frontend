import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_memory_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

AtlasRepository _repository(List<http.Request> seen) {
  final api = ApiClient(
    baseUrl: Uri.parse('https://example.org/api/v1'),
    tokenProvider: () async => 'test-token',
    client: MockClient((request) async {
      seen.add(request);
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': {
              'items': [
                {
                  'id': 'm1',
                  'category': 'routine',
                  'title': 'Trabalha das 9h às 19h',
                  'detail': 'Quase sempre sentada.',
                  'displayState': 'current',
                  'since': '2026-09-15T12:00:00Z',
                  'requiresConfirmation': false,
                  'source': 'user_stated',
                  'version': 1,
                },
                {
                  'id': 'm2',
                  'category': 'routine',
                  'title': 'Dorme tarde',
                  'detail': 'O Atlas percebeu nos últimos dias.',
                  'displayState': 'candidate',
                  'since': '2026-09-20T12:00:00Z',
                  'requiresConfirmation': true,
                  'source': 'model_inferred',
                  'version': 2,
                },
              ],
              'categories': [
                {'key': 'routine', 'count': 2},
                {'key': 'training', 'count': 0},
                {'key': 'goals', 'count': 0},
                {'key': 'health', 'count': 0},
                {'key': 'mood', 'count': 0},
                {'key': 'personal', 'count': 0},
              ],
              'memoryEnabled': true,
              'settingsVersion': 1,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({'code': 200, 'data': {}}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  return AtlasRepository(api);
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: const <Locale>[Locale('pt', 'BR')],
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: home,
);

void main() {
  testWidgets('loads subsequent memory pages and labels scheduled entries', (
    tester,
  ) async {
    final seen = <http.Request>[];
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((request) async {
        seen.add(request);
        final second = request.url.queryParameters['cursor'] == 'page-2';
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': {
              'items': [
                {
                  'id': second ? 'second' : 'first',
                  'category': 'routine',
                  'title': second ? 'Second page' : 'Scheduled memory',
                  'detail': 'Stored text',
                  'displayState': second ? 'current' : 'scheduled',
                  'since': '2027-01-01T00:00:00Z',
                  'requiresConfirmation': false,
                  'source': 'user_stated',
                },
              ],
              'categories': [
                {'key': 'routine', 'count': 2},
              ],
              'hasMore': !second,
              'nextCursor': second ? null : 'page-2',
              'memoryEnabled': true,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    final repo = AtlasRepository(api);
    addTearDown(repo.dispose);
    await tester.pumpWidget(
      _app(AtlasMemoryLayer(onClose: () {}, repository: repo)),
    );
    await tester.pumpAndSettle();
    expect(seen.length, 2);
    expect(seen.last.url.queryParameters['cursor'], 'page-2');
    expect(find.text('Second page'), findsOneWidget);
    expect(find.textContaining('Agendada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('记忆页显示后端真实数据与候选确认按钮，而不是演示夹具', (tester) async {
    final seen = <http.Request>[];
    final repo = _repository(seen);

    await tester.pumpWidget(
      _app(AtlasMemoryLayer(onClose: () {}, repository: repo)),
    );
    await tester.pumpAndSettle();

    expect(seen, isNotEmpty);
    expect(seen.first.url.path, '/api/v1/me/ai/memories');
    expect(find.text('Trabalha das 9h às 19h'), findsOneWidget);
    expect(find.text('Quase sempre sentada.'), findsOneWidget);
    // 夹具里的条目不能被看到。
    expect(find.text('Vinho só no fim de semana'), findsNothing);
    // 候选记忆带确认入口，且显示「O Atlas percebeu」而不是「Você contou」。
    expect(find.text('Confirmar'), findsOneWidget);
    expect(find.textContaining('O Atlas percebeu'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('确认候选会调用 confirm 接口并刷新列表', (tester) async {
    final seen = <http.Request>[];
    final repo = _repository(seen);

    await tester.pumpWidget(
      _app(AtlasMemoryLayer(onClose: () {}, repository: repo)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(
      seen.any((r) => r.method == 'POST' && r.url.path.endsWith('/confirm')),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('删除记忆调用 DELETE 接口', (tester) async {
    final seen = <http.Request>[];
    final repo = _repository(seen);

    await tester.pumpWidget(
      _app(AtlasMemoryLayer(onClose: () {}, repository: repo)),
    );
    await tester.pumpAndSettle();

    final closeButtons = find.byIcon(Icons.close);
    expect(closeButtons, findsNWidgets(2));
    await tester.tap(closeButtons.first);
    await tester.pumpAndSettle();

    expect(seen.any((r) => r.method == 'DELETE'), isFalse);
    await tester.tap(find.text('Excluir').last);
    await tester.pumpAndSettle();
    expect(seen.any((r) => r.method == 'DELETE'), isTrue);
    expect(tester.takeException(), isNull);
  });
}
