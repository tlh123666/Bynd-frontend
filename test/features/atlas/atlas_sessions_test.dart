import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/atlas/application/atlas_scope.dart';
import 'package:new_jcvital/features/atlas/application/atlas_session_store.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/data/models/attachment.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_chat_page.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_conversations_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

class LiveAtlasClient extends http.BaseClient {
  final streams = <StreamController<List<int>>>[];
  final requests = <Map<String, dynamic>>[];
  final conversations = <String>[];
  final aborts = <Future<void>?>[];
  int created = 0;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method == 'POST' && request.url.path.endsWith('/messages')) {
      requests.add(
        jsonDecode((request as http.Request).body) as Map<String, dynamic>,
      );
      conversations.add(request.url.path.split('/').reversed.skip(1).first);
      aborts.add(
        request is http.AbortableRequest ? request.abortTrigger : null,
      );
      final stream = StreamController<List<int>>();
      streams.add(stream);
      if (request is http.AbortableRequest) {
        request.abortTrigger?.then((_) {
          if (!stream.isClosed) unawaited(stream.close());
        });
      }
      return http.StreamedResponse(
        stream.stream,
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    }
    final Object data =
        request.method == 'POST' && request.url.path.endsWith('/conversations')
        ? {'id': 'conversation-${++created}'}
        : {'items': []};
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode({'code': 200, 'data': data}))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }

  void emit(int index, String event, Map<String, dynamic> data) =>
      streams[index].add(
        utf8.encode('event: $event\ndata: ${jsonEncode(data)}\n\n'),
      );
  void done(int index, String text) => emit(index, 'done', {
    'message': {
      'id': 'reply-$index',
      'role': 'assistant',
      'content': text,
      'status': 'completed',
    },
  });
  @override
  void close() {
    for (final stream in streams) {
      unawaited(stream.close());
    }
  }
}

AtlasRepository repository(http.Client client) => AtlasRepository(
  ApiClient(
    baseUrl: Uri.parse('https://atlas.test'),
    tokenProvider: () async => 'token',
    enableLogging: false,
    client: client,
  ),
);
Widget app(AtlasRepository repo, AtlasSessionStore store, String? page) =>
    AtlasScope(
      repository: repo,
      sessions: store,
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: page == null
              ? const SizedBox.shrink()
              : AtlasChatPage(key: ValueKey(page), origin: page),
        ),
      ),
    );

Future<void> drain(WidgetTester tester) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final media in ['image/jpeg', 'application/pdf']) {
    testWidgets(
      '$media conversation survives closing while generating and page changes',
      (tester) async {
        final client = LiveAtlasClient();
        final repo = repository(client);
        final store = AtlasSessionStore(repo);
        addTearDown(() {
          store.dispose();
          repo.dispose();
        });
        await tester.pumpWidget(app(repo, store, 'home'));
        await tester.pumpAndSettle();
        final home = store.forPage('home');
        final file = AtlasDraftAttachment(
          AtlasAttachment(
            name: media == 'application/pdf' ? 'report.pdf' : 'photo.jpg',
            mediaType: media,
            sizeBytes: 3,
          ),
          Uint8List.fromList([1, 2, 3]),
        );
        final pending = home.send(
          'Explain this file',
          attachment: file,
          locale: 'en',
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(client.requests.single['attachment'], isNotNull);
        var aborted = false;
        client.aborts.single?.then((_) {
          aborted = true;
        });
        client.emit(0, 'delta', {
          'content': 'This is the first validated sentence. ',
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 48));
        expect(home.streamingText, isNotEmpty);
        expect(
          home.streamingText.length,
          lessThan('This is the first validated sentence. '.length),
        );
        await tester.pumpWidget(app(repo, store, null));
        await tester.pump();
        expect(aborted, isFalse);
        client.emit(0, 'delta', {
          'content': 'Here is the rest of the explanation.',
        });
        client.done(
          0,
          'This is the first validated sentence. Here is the rest of the explanation.',
        );
        await drain(tester);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(
          home.isStreaming,
          isFalse,
          reason:
              'after close: phase=${home.phase}, text=${home.streamingText}, error=${home.error}, messages=${home.messages.map((m) => m.content).toList()}, abort=$aborted',
        );
        expect(await pending, isTrue);
        await tester.pumpWidget(app(repo, store, 'home'));
        await tester.pumpAndSettle();
        expect(find.text('Explain this file'), findsOneWidget);
        expect(find.text(file.info.name), findsOneWidget);
        expect(
          find.text(
            'This is the first validated sentence. Here is the rest of the explanation.',
          ),
          findsOneWidget,
        );
        await tester.pumpWidget(app(repo, store, 'sleep'));
        await tester.pumpAndSettle();
        expect(find.text('Explain this file'), findsNothing);
        final sleep = store.forPage('sleep');
        final sleepPending = sleep.send('Explain sleep');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        client.done(1, 'Your sleep conversation.');
        await drain(tester);
        await tester.pumpAndSettle();
        expect(await sleepPending, isTrue);
        await tester.pumpWidget(app(repo, store, 'home'));
        await tester.pumpAndSettle();
        expect(find.text('Explain this file'), findsOneWidget);
        home.startNewConversation();
        await tester.pumpAndSettle();
        expect(find.text('Explain this file'), findsNothing);
        expect(sleep.messages.last.content, 'Your sleep conversation.');
        final next = home.send('New question');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        client.done(2, 'New answer.');
        await drain(tester);
        await tester.pumpAndSettle();
        expect(await next, isTrue);
        expect(client.conversations[0], isNot(client.conversations[2]));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'done in the same network burst waits until streamed text is displayed',
    (tester) async {
      final client = LiveAtlasClient();
      final repo = repository(client);
      final store = AtlasSessionStore(repo);
      addTearDown(() {
        store.dispose();
        repo.dispose();
      });
      await tester.pumpWidget(app(repo, store, 'home'));
      await tester.pumpAndSettle();
      final session = store.forPage('home');
      final pending = session.send('Question');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      const answer =
          'A confirmed explanation that arrives as one network burst and should still appear progressively.';
      client.emit(0, 'delta', {'content': answer});
      client.done(0, answer);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 24));
      expect(session.isStreaming, isTrue);
      expect(session.streamingText, isNotEmpty);
      expect(session.streamingText, isNot(answer));
      await drain(tester);
      await tester.pumpAndSettle();
      expect(await pending, isTrue);
      expect(session.messages.last.content, answer);
    },
  );
  testWidgets('stop keeps the visible prefix and ignores late deltas', (
    tester,
  ) async {
    final client = LiveAtlasClient();
    final repo = repository(client);
    final store = AtlasSessionStore(repo);
    addTearDown(() {
      store.dispose();
      repo.dispose();
    });
    final session = store.forPage('home');
    final pending = session.send('Question');
    await tester.pump();
    client.emit(0, 'delta', {
      'content': 'A partially displayed answer that is still generating.',
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    final displayed = session.streamingText;
    expect(displayed, isNotEmpty);
    final stopping = session.stop();
    await tester.pump();
    await stopping;
    expect(await pending, isFalse);
    expect(session.messages.last.content, displayed);
    expect(session.messages.last.status, 'stopped');
    expect(session.isStreaming, isFalse);
    if (!client.streams[0].isClosed) {
      client.emit(0, 'delta', {'content': 'late'});
    }
    await tester.pump(const Duration(seconds: 1));
    expect(session.messages.last.content, displayed);
  });
  testWidgets('history load errors are retryable instead of appearing empty', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AtlasConversationsLayer(
            loader: () async {
              calls++;
              if (calls == 1) throw Exception('offline');
              return [];
            },
            onClose: () {},
            onSelected: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar o histórico.'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Não foi possível carregar o histórico.'), findsNothing);
  });
  test('history includes every language and follows cursors', () async {
    final seen = <Uri>[];
    final repo = repository(
      MockClient((request) async {
        seen.add(request.url);
        final second = request.url.queryParameters['cursor'] == 'next';
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': {
              'items': [
                {
                  'id': second
                      ? 'english-conversation'
                      : 'portuguese-conversation',
                  'title': 'Report',
                  'updatedAt': '2026-12-08T00:00:00Z',
                },
              ],
              'hasMore': !second,
              'nextCursor': second ? null : 'next',
            },
          }),
          200,
        );
      }),
    );
    final store = AtlasSessionStore(repo);
    final list = await store.forPage('home').loadHistory();
    expect(list.map((e) => e.id), [
      'portuguese-conversation',
      'english-conversation',
    ]);
    expect(seen.length, 2);
    expect(
      seen.every((uri) => !uri.queryParameters.containsKey('locale')),
      isTrue,
    );
    store.dispose();
    repo.dispose();
  });
  testWidgets(
    'disposing an account cancels its requests and does not share page state',
    (tester) async {
      final client = LiveAtlasClient();
      final repo = repository(client);
      final store = AtlasSessionStore(repo);
      final pending = store.forPage('home').send('private file');
      await tester.pumpAndSettle();
      store.dispose();
      expect(await pending, isFalse);
      var aborted = false;
      client.aborts.single?.then((_) {
        aborted = true;
      });
      await tester.pump();
      expect(aborted, isTrue);
      final other = AtlasSessionStore(repo);
      expect(other.forPage('home').messages, isEmpty);
      other.dispose();
      repo.dispose();
    },
  );
}
