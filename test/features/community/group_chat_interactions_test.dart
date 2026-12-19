import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/data/group_audio_capture.dart';
import 'package:new_jcvital/features/community/presentation/group_chat_page.dart';
import 'package:new_jcvital/features/community/presentation/group_audio_message.dart';

const group = {
  'group': {
    'id': 'g1',
    'name': 'Família',
    'role': 'owner',
    'memberCount': 2,
    'messageMuted': false,
  },
  'members': [
    {'userId': 'me', 'displayName': 'Camila', 'role': 'owner', 'isMe': true},
    {
      'userId': 'bruno',
      'displayName': 'Bruno',
      'role': 'member',
      'isMe': false,
    },
  ],
};
Map<String, dynamic> message(String id, String content) => {
  'id': id,
  'groupId': 'g1',
  'authorUserId': 'bruno',
  'authorDisplayName': 'Bruno',
  'content': content,
  'createdAt': '2026-12-09T10:00:00Z',
  'isMine': false,
};

class ChatServer {
  String token = 'token';
  String role = 'owner', targetRole = 'member';
  final requests = <http.Request>[];
  bool standings = false, premium = true, history = false;
  Completer<void>? waitRanking, waitAtlas;
  bool failSend = false, liked = false, failAudio = false;
  late final api = ApiClient(
    baseUrl: Uri.parse('https://example.test/api/v1'),
    tokenProvider: () async => token,
    client: MockClient((r) async {
      requests.add(r);
      final path = r.url.path;
      Object data;
      if (path.endsWith('/atlas/reply')) {
        final body = jsonDecode(r.body) as Map;
        if (body['messageId'] != null) await waitAtlas?.future;
        data = {
          if (premium && body['messageId'] != null)
            'message': {
              ...message('answer', 'Placar ao vivo: Bruno 7h54'),
              'authorUserId': 'atlas',
              'authorDisplayName': 'Atlas',
              'createdAt': '2026-12-09T10:01:00Z',
            },
          'premium': premium,
          if (premium) 'answer': 'Placar ao vivo: Bruno 7h54',
        };
      } else if (path.endsWith('/like')) {
        liked = (jsonDecode(r.body) as Map)['liked'] == true;
        data = {
          'messageId': 'card',
          'likeCount': liked ? 2 : 1,
          'likedByMe': liked,
        };
      } else if (path.endsWith('/audio')) {
        if (failAudio) return http.Response('{}', 503);
        data = {
          ...message('audio', '[Áudio]'),
          'isMine': true,
          'audioUrl': 'https://audio.test/voice.m4a',
          'audioDurationMs': 2000,
        };
      } else if (path.endsWith('/messages') && r.method == 'POST') {
        if (failSend) return http.Response('{}', 503);
        final body = jsonDecode(r.body) as Map;
        data = {
          ...message('new', body['content'] as String),
          'isMine': true,
          if (body['replyToMessageId'] != null)
            'replyTo': {
              'id': body['replyToMessageId'],
              'content': 'Bom dia',
              'authorDisplayName': 'Bruno',
            },
        };
      } else if (path.endsWith('/messages')) {
        data = {
          'items': [
            message('text', 'Bom dia'),
            {
              ...message('card', '✓ Check-in de hoje\nTreino · 35 min'),
              'likeCount': liked ? 2 : 1,
              'likedByMe': liked,
            },
          ],
        };
      } else if (history && path.endsWith('/goals')) {
        data = {
          'items': [
            for (final id in ['tg', 'ces'])
              {
                'id': id,
                'title': id,
                'status': 'active',
                'metric': 'workout_count',
                'endsAt': id == 'tg'
                    ? '2026-10-13T19:15:33Z'
                    : '2026-10-15T15:14:04Z',
              },
          ],
        };
      } else if (standings && path.endsWith('/goals')) {
        data = {
          'items': [
            {
              'id': 'goal',
              'groupId': 'g1',
              'title': 'Sono',
              'category': 'sleep',
              'metric': 'sleep_minutes',
              'aggregation': 'average',
              'startsAt': DateTime.now()
                  .subtract(const Duration(days: 4))
                  .toIso8601String(),
              'endsAt': DateTime.now()
                  .add(const Duration(days: 3))
                  .toIso8601String(),
              'unit': 'min',
              'participatingCount': 5,
            },
          ],
        };
      } else if (path.endsWith('/ranking')) {
        await waitRanking?.future;
        data = {
          'items': [
            {
              'userId': 'bruno',
              'displayName': 'Bruno',
              'currentValue': 474,
              'rank': 1,
            },
            {
              'userId': 'me',
              'displayName': 'Camila',
              'isMe': true,
              'currentValue': 462,
              'rank': 2,
            },
            for (final (i, name) in ['Vó Lúcia', 'Carla', 'Roberto'].indexed)
              {
                'userId': 'member$i',
                'displayName': name,
                'currentValue': [451, 432, 408][i],
                'rank': i + 3,
              },
          ],
        };
      } else if (path.endsWith('/goals')) {
        data = {'items': []};
      } else if (path.endsWith('/messages/read')) {
        data = {};
      } else {
        data = {
          'group': {...(group['group'] as Map), 'role': role},
          'members': [
            {
              'userId': 'me',
              'displayName': 'Camila',
              'role': role,
              'isMe': true,
            },
            {
              'userId': 'bruno',
              'displayName': 'Bruno',
              'role': targetRole,
              'isMe': false,
            },
          ],
        };
      }
      return http.Response(
        jsonEncode({'code': 200, 'data': data}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
}

class FakeAudio implements GroupAudioCapture {
  int starts = 0, cancels = 0;
  bool disposed = false;
  @override
  Future<void> start() async {
    starts++;
  }

  @override
  Future<RecordedGroupAudio?> stop() async =>
      RecordedGroupAudio(Uint8List.fromList([1, 2, 3, 4]), 2000);
  @override
  Future<void> cancel() async {
    cancels++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

Future<void> mount(
  WidgetTester tester,
  ChatServer server, {
  GroupAudioCapture? audio,
}) async {
  tester.view.physicalSize = const Size(400, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(server.api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Urbanist'),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (_, child) =>
          RepaintBoundary(key: const Key('chat-capture'), child: child!),
      home: GroupChatPage(
        groupId: 'g1',
        groupName: 'Família',
        repository: RemoteCommunityRepository(server.api),
        audioCapture: audio,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!Directory('../_scratch').existsSync()) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('chat-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '../_scratch/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader(
      "Urbanist",
    )..addFont(rootBundle.load("assets/fonts/Urbanist.ttf"))).load();
  });
  for (final role in ['owner', 'admin', 'member']) {
    testWidgets('group details and removal rights for $role', (tester) async {
      final server = ChatServer()..role = role;
      await mount(tester, server);
      await tester.tap(find.byKey(const Key('group-chat-title')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('group-details')), findsOneWidget);
      expect(find.text('Alterar foto do grupo'), findsNothing);
      expect(find.text('Atividades do grupo'), findsOneWidget);
      if (role == 'owner') await capture(tester, 'group-owner-details');
      expect(
        find.text('Editar grupo'),
        role == 'owner' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Editar descrição'),
        role == 'admin' ? findsOneWidget : findsNothing,
      );
      final row = find.byKey(const ValueKey('group-member-bruno'));
      await tester.scrollUntilVisible(
        row,
        150,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('group-details')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.widget<ListTile>(row).onTap != null, role != 'member');
      if (role == 'member') return;
      await tester.tap(row);
      await tester.pumpAndSettle();
      if (role == 'owner') await capture(tester, 'group-member-actions');
      expect(
        find.text('Tornar admin'),
        role == 'owner' ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.text('Remover do grupo'));
      await tester.pumpAndSettle();
      if (role == 'owner') await capture(tester, 'group-member-confirm');
      expect(server.requests.where((r) => r.method == 'DELETE'), isEmpty);
      await tester.tap(find.byKey(const Key('confirm-group-action')));
      await tester.pumpAndSettle();
      expect(
        server.requests.singleWhere((r) => r.method == 'DELETE').url.path,
        endsWith('/groups/g1/members/bruno'),
      );
    });
  }

  for (final owner in [true, false]) {
    testWidgets('group editor respects name permission owner=$owner', (
      tester,
    ) async {
      final server = ChatServer()..role = owner ? 'owner' : 'admin';
      await mount(tester, server);
      await tester.tap(find.byKey(const Key('group-chat-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(owner ? 'Editar grupo' : 'Editar descrição'));
      await tester.pumpAndSettle();
      final name = find.byKey(const Key('edit-group-name'));
      expect(name, owner ? findsOneWidget : findsNothing);
      if (owner) await tester.enterText(name, 'Running');
      await tester.enterText(
        find.byKey(const Key('edit-group-description')),
        '5 km',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-group-info')));
      await tester.pumpAndSettle();
      final req = server.requests.singleWhere(
        (r) => r.method == 'PATCH' && r.url.path.endsWith('/groups/g1'),
      );
      expect(jsonDecode(req.body), {
        if (owner) 'name': 'Running',
        'description': '5 km',
      });
    });
  }

  testWidgets('admin cannot remove another admin', (tester) async {
    final server = ChatServer()
      ..role = 'admin'
      ..targetRole = 'admin';
    await mount(tester, server);
    await tester.tap(find.byKey(const Key('group-chat-menu')));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('group-member-bruno'));
    await tester.scrollUntilVisible(
      row,
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('group-details')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.widget<ListTile>(row).onTap, isNull);
  });

  testWidgets('group header keeps its ranking row without an activity', (
    tester,
  ) async {
    final server = ChatServer();
    await mount(tester, server);
    expect(
      tester.getTopLeft(find.byKey(const Key('group-chat-ranking'))).dy,
      greaterThan(
        tester.getBottomLeft(find.byKey(const Key('group-chat-title'))).dy - 1,
      ),
    );
    expect(find.text('Ranking do grupo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('group-chat-ranking')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-standings')), findsOneWidget);
    expect(find.text('Abrir conversa'), findsOneWidget);
  });

  testWidgets('trophy opens standings before the ranking API responds', (
    tester,
  ) async {
    final server = ChatServer()..standings = true;
    await mount(tester, server);
    server.waitRanking = Completer<void>();
    await tester.tap(find.byIcon(Icons.emoji_events_outlined).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-standings')), findsOneWidget);
    expect(find.text('7h54'), findsOneWidget);
    server.waitRanking!.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('community-standings-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-standings')), findsNothing);
  });

  testWidgets('ranking card opens standings independently of group settings', (
    tester,
  ) async {
    final server = ChatServer()..standings = true;
    await mount(tester, server);
    tester.view.physicalSize = const Size(375, 812);
    await tester.pumpAndSettle();
    await capture(tester, 'group-chat-heading');
    await tester.tap(find.byKey(const Key('group-chat-ranking')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-standings')), findsOneWidget);
    expect(find.text('7h54'), findsOneWidget);
    expect(find.text('7h42'), findsOneWidget);
    expect(find.text('Bruno está 12 min na sua frente'), findsOneWidget);
    expect(find.text('Abrir conversa'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('group-standings')),
        matching: find.text('de 5'),
      ),
      findsOneWidget,
    );
    expect(find.text('6h48'), findsOneWidget);
    expect(find.text('PLACAR DA SEMANA'), findsOneWidget);
    await capture(tester, 'group-standings');
    await tester.tap(find.text('Abrir conversa'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-standings')), findsNothing);
    expect(find.byKey(const Key('group-details')), findsNothing);
  });

  test(
    'short-lived chat snapshots are scoped and writes invalidate history',
    () async {
      final server = ChatServer()..standings = true;
      final repo = RemoteCommunityRepository(server.api);
      for (var i = 0; i < 2; i++) {
        await repo.listMessages('g1', reuse: true);
        await repo.groupGoals('g1', reuse: true);
        await repo.goalRanking('g1', 'goal', reuse: true);
        await repo.markMessagesRead('g1', lastMessageId: 'card');
      }
      expect(server.requests, hasLength(4));
      await repo.sendMessage('g1', 'Olá');
      await repo.listMessages('g1', reuse: true);
      expect(server.requests, hasLength(6));
      await repo.listMessages('g2', reuse: true);
      expect(server.requests, hasLength(7));
      server.token = 'other';
      await repo.listMessages('g1', reuse: true);
      expect(server.requests, hasLength(8));
      await repo.listMessages('g1');
      expect(server.requests, hasLength(9));
    },
  );

  testWidgets('quiet chats back off and still check messages', (tester) async {
    final server = ChatServer();
    await mount(tester, server);
    int reads() => server.requests
        .where((r) => r.method == 'GET' && r.url.path.endsWith('/messages'))
        .length;
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    expect(reads(), 7);
    await tester.pump(const Duration(seconds: 5));
    expect(reads(), 7);
    await tester.pump(const Duration(seconds: 5));
    expect(reads(), 8);
  });

  testWidgets('expired active goals keep final standings and allow switching', (
    tester,
  ) async {
    final server = ChatServer()..history = true;
    await mount(tester, server);
    await tester.tap(find.byKey(const Key('group-chat-ranking')));
    await tester.pumpAndSettle();
    expect(find.text('RESULTADO FINAL'), findsOneWidget);
    expect(find.text('Nenhuma disputa ativa'), findsNothing);
    expect(
      server.requests
          .lastWhere((r) => r.url.path.endsWith('/ranking'))
          .url
          .path,
      endsWith('/ces/ranking'),
    );
    await tester.tap(find.byKey(const Key('standings-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('tg ·').last);
    await tester.pumpAndSettle();
    expect(
      server.requests
          .lastWhere((r) => r.url.path.endsWith('/ranking'))
          .url
          .path,
      endsWith('/tg/ranking'),
    );
  });

  testWidgets('live standings show real scores and send Atlas feedback', (
    tester,
  ) async {
    final server = ChatServer()..standings = true;
    await mount(tester, server);
    expect(find.textContaining('7h54'), findsOneWidget);
    await tester.tap(find.byKey(const Key('group-chat-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atlas · Placar ao vivo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Placar ao vivo:'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.thumb_up_outlined));
    await tester.pumpAndSettle();
    expect(
      server.requests.any(
        (r) => r.url.path.endsWith('/ranking/feedback') && r.method == 'PUT',
      ),
      isTrue,
    );
  });
  testWidgets(
    'report and block require an explicit choice and target the pressed message',
    (tester) async {
      final server = ChatServer();
      await mount(tester, server);
      for (final action in ['Denunciar mensagem', 'Bloquear pessoa']) {
        if (action.startsWith('Denunciar')) {
          await tester.tap(find.text('Bom dia'));
        } else {
          await tester.longPress(find.text('Bom dia'));
        }
        await tester.pumpAndSettle();
        await capture(tester, 'chat-actions-preview');
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        final reporting = action.startsWith('Denunciar');
        final suffix = reporting
            ? '/messages/text/report'
            : '/messages/text/block';
        expect(
          server.requests.where((r) => r.url.path.endsWith(suffix)),
          isEmpty,
        );
        await tester.tap(find.text(reporting ? 'Spam ou golpe' : 'Bloquear'));
        await tester.pumpAndSettle();
        final request = server.requests.singleWhere(
          (r) => r.url.path.endsWith(suffix),
        );
        expect(request.method, reporting ? 'POST' : 'PUT');
        if (reporting) expect(jsonDecode(request.body), {'reason': 'spam'});
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('public mention is sent and cleared before Atlas replies', (
    tester,
  ) async {
    final server = ChatServer()..waitAtlas = Completer<void>();
    await mount(tester, server);
    final field = find.byKey(const Key('group-message-draft'));
    await tester.enterText(field, '@Atlas Como foi o treino?');
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('@Atlas Como foi o treino?'), findsOneWidget);
    expect(find.textContaining('Placar ao vivo:'), findsNothing);
    final posts = server.requests
        .where(
          (r) =>
              r.method == 'POST' &&
              (r.url.path.endsWith('/messages') ||
                  r.url.path.endsWith('/atlas/reply')),
        )
        .toList();
    expect(jsonDecode(posts[1].body)['content'], '@Atlas Como foi o treino?');
    expect(jsonDecode(posts[2].body)['messageId'], 'new');
    server.waitAtlas!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Placar ao vivo:'), findsOneWidget);
    expect(find.text('@Atlas Como foi o treino?'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('@Atlas Como foi o treino?')).dy,
      lessThan(tester.getTopLeft(find.textContaining('Placar ao vivo:')).dy),
    );
  });
  for (final paid in [true, false]) {
    testWidgets('Atlas mention checks access without a goal, premium=$paid', (
      tester,
    ) async {
      final server = ChatServer()..premium = paid;
      await mount(tester, server);
      await tester.tap(find.byKey(const Key('group-mention')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mention-atlas')));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('group-message-draft'));
      if (paid) {
        expect(tester.widget<TextField>(field).controller!.text, '@Atlas ');
      } else {
        expect(find.byKey(const Key('atlas-plans')), findsOneWidget);
        await capture(tester, 'chat-premium-preview');
        await tester.tap(find.text('Agora não'));
        await tester.pumpAndSettle();
      }
      await tester.enterText(field, '@Atlas Como foi o treino?');
      await tester.pump();
      await tester.tap(find.byTooltip('Enviar'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Placar ao vivo:'),
        paid ? findsOneWidget : findsNothing,
      );
      if (!paid) expect(find.byKey(const Key('atlas-plans')), findsOneWidget);
      expect(
        server.requests.any(
          (r) => r.method == 'POST' && r.url.path.endsWith('/messages'),
        ),
        paid,
      );
    });
  }
  testWidgets('typing @ opens Atlas and members', (tester) async {
    final server = ChatServer();
    await mount(tester, server);
    expect(find.byIcon(Icons.alternate_email_rounded), findsOneWidget);
    expect(find.byKey(const ValueKey('mention-bruno')), findsNothing);
    await tester.enterText(find.byKey(const Key('group-message-draft')), '@');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mention-atlas')), findsOneWidget);
    expect(find.byKey(const ValueKey('mention-bruno')), findsOneWidget);
    await capture(tester, 'chat-mention-preview');
    await tester.tap(find.byKey(const ValueKey('mention-bruno')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('group-message-draft')),
      '@Bruno Bom dia',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();
    final request = server.requests.lastWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/messages'),
    );
    expect((jsonDecode(request.body) as Map)['mentionedUserIds'], ['bruno']);
    expect(tester.takeException(), isNull);
  });
  test('audio upload does not cross account boundaries', () async {
    var calls = 0;
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.test'),
      tokenProvider: () async => 'new-account',
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 200);
      }),
    );
    addTearDown(api.close);
    final repo = RemoteCommunityRepository(
      api,
      expectedAccessToken: 'old-account',
    );
    await expectLater(
      repo.sendAudioMessage('group', [1, 2, 3], 2000),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'account_changed'),
      ),
    );
    expect(calls, 0);
  });
  testWidgets(
    'long press replies to a specific message and cancels its preview',
    (tester) async {
      final server = ChatServer();
      await mount(tester, server);
      await tester.longPress(find.text('Bom dia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Responder'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('group-reply-preview')), findsOneWidget);
      await capture(tester, 'chat-reply-preview');
      await tester.enterText(
        find.byKey(const Key('group-message-draft')),
        'Boa manhã',
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Enviar'));
      await tester.pumpAndSettle();
      final request = server.requests.lastWhere(
        (r) => r.method == 'POST' && r.url.path.endsWith('/messages'),
      );
      expect((jsonDecode(request.body) as Map)['replyToMessageId'], 'text');
      expect(find.byKey(const Key('group-reply-preview')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('swipe replies and failed sends retain text and quote', (
    tester,
  ) async {
    final server = ChatServer()..failSend = true;
    await mount(tester, server);
    await tester.drag(
      find.byKey(const ValueKey('reply-swipe-text')),
      const Offset(230, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-reply-preview')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('group-message-draft')),
      'resposta',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('group-message-draft')))
          .controller!
          .text,
      'resposta',
    );
    expect(find.byKey(const Key('group-reply-preview')), findsOneWidget);
    await tester.tap(find.byTooltip('Não responder'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-reply-preview')), findsNothing);
  });
  testWidgets('card likes persist through message refresh and can be removed', (
    tester,
  ) async {
    final server = ChatServer();
    await mount(tester, server);
    await tester.tap(find.byKey(const ValueKey('message-like-card')));
    await tester.pumpAndSettle();
    expect(server.liked, isTrue);
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('message-like-card')));
    await tester.pumpAndSettle();
    expect(server.liked, isFalse);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'records playable audio, retains failed upload for retry, and supports discard',
    (tester) async {
      final server = ChatServer()..failAudio = true;
      final audio = FakeAudio();
      await mount(tester, server, audio: audio);
      await tester.tap(find.byTooltip('Falar'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(audio.starts, 1);
      await capture(tester, 'chat-voice-preview');
      expect(find.text('Gravando'), findsOneWidget);
      await tester.tap(find.byTooltip('Enviar áudio'));
      await tester.pumpAndSettle();
      expect(find.text('Áudio pronto'), findsOneWidget);
      server.failAudio = false;
      await tester.tap(find.byTooltip('Enviar áudio'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupAudioMessage), findsOneWidget);
      expect(
        server.requests.where((r) => r.url.path.endsWith('/audio')).length,
        2,
      );
      final audioRequests = server.requests
          .where((r) => r.url.path.endsWith('/audio'))
          .toList();
      expect(
        audioRequests.first.url.queryParameters['clientRequestId'],
        isNotEmpty,
      );
      expect(
        audioRequests.last.url.queryParameters['clientRequestId'],
        audioRequests.first.url.queryParameters['clientRequestId'],
      );
      await tester.tap(find.byTooltip('Falar'));
      await tester.pump();
      await tester.tap(find.byTooltip('Descartar áudio'));
      await tester.pumpAndSettle();
      expect(audio.cancels, 1);
      expect(find.text('Gravando'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      expect(audio.disposed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
