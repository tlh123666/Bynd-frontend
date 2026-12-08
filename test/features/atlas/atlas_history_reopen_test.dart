import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/application/atlas_session_store.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_chat_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

class _HistoryClient extends http.BaseClient {
  _HistoryClient({this.failMessages = false});
  final bool failMessages;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    Object data;
    if (path.contains('/greeting')) {
      // No greeting: a null/empty payload avoids the singleton typewriter
      // timer leaking across tests in this file.
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({'code': 200, 'data': {}}))),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (path.endsWith('/conversations') && request.method == 'GET') {
      data = {
        'items': [
          {
            'id': 'c1',
            'title': 'First conversation',
            'updatedAt': '2026-12-08T10:00:00Z',
          },
        ],
        'hasMore': false,
      };
    } else if (path.contains('/messages') && request.method == 'GET') {
      if (failMessages) {
        return http.StreamedResponse(
          Stream.value(utf8.encode('broken')),
          500,
          headers: {'content-type': 'application/json'},
        );
      }
      data = {'items': []};
    } else {
      data = {'items': []};
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode({'code': 200, 'data': data}))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

AtlasRepository _repo(http.Client client) => AtlasRepository(
  ApiClient(
    baseUrl: Uri.parse('https://atlas.test'),
    tokenProvider: () async => 'token',
    enableLogging: false,
    client: client,
  ),
);

Widget _app(AtlasRepository repo, AtlasSessionStore store) => AtlasScope(
  repository: repo,
  sessions: store,
  child: MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('pt'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const Scaffold(body: AtlasChatPage(key: ValueKey('home'), origin: 'home')),
  ),
);

Future<void> _openHistory(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Anexos e conversas'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Conversas anteriores'));
  await tester.pumpAndSettle();
}

/// The history layer is always mounted and slides off-screen; check its
/// transform offset rather than text presence.
Offset _historyOffset(WidgetTester tester) => tester
    .widget<AnimatedSlide>(find.byKey(const Key('atlas-conversations-slide')))
    .offset;

void main() {
  testWidgets('history sub-screen can be reopened after opening a conversation',
    (tester) async {
      final client = _HistoryClient();
      final repo = _repo(client);
      final store = AtlasSessionStore(repo);
      addTearDown(() {
        store.dispose();
        repo.dispose();
      });
      await tester.pumpWidget(_app(repo, store));
      await tester.pumpAndSettle();

      await _openHistory(tester);
      expect(find.text('Conversas'), findsOneWidget);
      expect(find.text('First conversation'), findsOneWidget);
      expect(_historyOffset(tester), Offset.zero);

      await tester.tap(find.text('First conversation'));
      await tester.pumpAndSettle();
      expect(
        _historyOffset(tester),
        const Offset(1, 0),
        reason: 'history sub-screen slides out after selecting a chat',
      );

      await _openHistory(tester);
      expect(
        _historyOffset(tester),
        Offset.zero,
        reason: 'history sub-screen should open again after selecting a chat',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('history sub-screen closes even when loading messages fails', (
    tester,
  ) async {
    final client = _HistoryClient(failMessages: true);
    final repo = _repo(client);
    final store = AtlasSessionStore(repo);
    addTearDown(() {
      store.dispose();
      repo.dispose();
    });
    await tester.pumpWidget(_app(repo, store));
    await tester.pumpAndSettle();

    await _openHistory(tester);
    expect(_historyOffset(tester), Offset.zero);
    await tester.tap(find.text('First conversation'));
    await tester.pumpAndSettle();

    expect(
      _historyOffset(tester),
      const Offset(1, 0),
      reason: 'failed message load must not leave the history layer covering',
    );
  });
}
