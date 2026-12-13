import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/domain/community_models.dart';
import 'package:new_jcvital/features/community/domain/community_story.dart';
import 'package:new_jcvital/features/community/presentation/community_story_rail.dart';
import 'package:new_jcvital/features/community/presentation/community_story_viewer.dart';
import 'package:new_jcvital/features/community/presentation/community_story_capture.dart';
import 'package:new_jcvital/features/community/presentation/story_visual.dart';

CommunityStory story(
  String id,
  String author, {
  bool group = false,
  bool expired = false,
  String kind = 'sleep',
  Map<String, dynamic>? payload,
}) => CommunityStory(
  id: id,
  authorUserId: author,
  authorName: author,
  groupId: 'family',
  groupName: 'Família',
  kind: kind,
  template: kind,
  payload: payload ?? {'sleepMinutes': 474, 'stages': <dynamic>[]},
  createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
  expiresAt: DateTime.now().add(Duration(hours: expired ? -1 : 23)),
  isGroup: group,
);
CommunityGroup group(String id) => CommunityGroup.fromJson({
  'id': id,
  'name': id,
  'membershipState': 'joined',
});
void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

RemoteCommunityRepository repository(
  List<http.Request> requests, {
  bool failFirst = false,
}) {
  int posts = 0;
  final api = ApiClient(
    baseUrl: Uri.parse('https://example.org/api/v1'),
    tokenProvider: () async => 'token',
    client: MockClient((r) async {
      requests.add(r);
      if (failFirst &&
          r.method == 'POST' &&
          r.url.path.endsWith('/stories') &&
          posts++ == 0) {
        return http.Response(
          jsonEncode({'code': 500, 'message': 'retry'}),
          500,
        );
      }
      return http.Response(
        jsonEncode({
          'code': 200,
          'data': r.url.path.endsWith('/like')
              ? {'likedByMe': true}
              : r.url.path.endsWith('/stories')
              ? story('published', 'me').toJson()
              : <String, dynamic>{},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  addTearDown(api.close);
  return RemoteCommunityRepository(api);
}

void main() {
  testWidgets(
    'rail groups posts by person and labels only real group summaries',
    (tester) async {
      phone(tester);
      final picked = <String>[];
      int created = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommunityStoryRail(
              stories: [
                story('a', 'Júlia'),
                story('b', 'Júlia'),
                story('c', 'Família', group: true),
                story('old', 'expired', expired: true),
              ],
              onCreate: () => created++,
              onStory: (s) => picked.add(s.id),
            ),
          ),
        ),
      );
      expect(find.text('Júlia'), findsOneWidget);
      expect(find.text('expired'), findsNothing);
      expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
      await tester.tap(find.byKey(const Key('story-author-person:Júlia')));
      expect(picked, ['a']);
      await tester.tap(find.byKey(const Key('create-story')));
      expect(created, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'viewer animates, persists seen and likes, pauses on hold, and closes safely',
    (tester) async {
      phone(tester);
      final requests = <http.Request>[];
      final repo = repository(requests);
      final post = story('s1', 'Júlia');
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CommunityStoryViewer(
                      stories: [post],
                      initialStory: post,
                      repository: repo,
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(requests.any((r) => r.url.path.endsWith('/s1/view')), isTrue);
      final before = tester
          .widget<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator).first,
          )
          .value!;
      final gesture = await tester.startGesture(const Offset(170, 350));
      await tester.pump(const Duration(seconds: 2));
      final paused = tester
          .widget<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator).first,
          )
          .value!;
      expect(paused, closeTo(before, .01));
      await gesture.moveBy(const Offset(0, 20));
      await gesture.up();
      await tester.pump();
      await tester.tap(find.byKey(const Key('story-like')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        requests.any(
          (r) =>
              r.method == 'PUT' &&
              r.url.path.endsWith('/s1/like') &&
              jsonDecode(r.body)['liked'] == true,
        ),
        isTrue,
      );
      await tester.tap(find.byKey(const Key('story-close')));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('ranking uses shared entries and fits a small phone', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoryVisual(
            story: story(
              'r',
              'Família',
              group: true,
              kind: 'ranking',
              payload: {
                'title': 'Sono',
                'metric': 'sleep_minutes',
                'unit': 'min',
                'rows': List.generate(
                  10,
                  (i) => {
                    'rank': i + 1,
                    'displayName': 'Pessoa $i',
                    'currentValue': 474 - i * 12,
                  },
                ),
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('Pessoa 0'), findsOneWidget);
    expect(find.text('Pessoa 5'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'composer publishes only selected groups and reuses ID after retry',
    (tester) async {
      phone(tester);
      final requests = <http.Request>[];
      final repo = repository(requests, failFirst: true);
      await tester.pumpWidget(
        MaterialApp(
          home: CommunityStoryComposer(
            repository: repo,
            groups: [group('family'), group('friends'), group('work')],
            snapshot: {'steps': 6240, 'stepGoal': 8000, 'week': <dynamic>[]},
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('story-edit-caption')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(
        find.byKey(const Key('story-caption')),
        'Corrida leve antes do trabalho',
      );
      await tester.tap(find.text('Concluir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.ensureVisible(
        find.byKey(const Key('story-audience-friends')),
      );
      await tester.tap(find.byKey(const Key('story-audience-friends')));
      await tester.ensureVisible(find.byKey(const Key('story-publish')));
      await tester.tap(find.byKey(const Key('story-publish')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.byKey(const Key('story-publish')));
      await tester.tap(find.byKey(const Key('story-publish')));
      await tester.pump(const Duration(milliseconds: 400));
      final sent = requests
          .where((r) => r.method == 'POST' && r.url.path.endsWith('/stories'))
          .map((r) => jsonDecode(r.body) as Map)
          .toList();
      expect(sent, hasLength(2));
      expect(sent.first['groupIds'], ['family']);
      expect(sent.first['caption'], 'Corrida leve antes do trabalho');
      expect(sent.first['clientRequestId'], sent.last['clientRequestId']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
  testWidgets('photo-only template cannot discard its required background', (
    tester,
  ) async {
    phone(tester);
    final repo = repository([]);
    await tester.pumpWidget(
      MaterialApp(
        home: CommunityStoryComposer(
          repository: repo,
          groups: [group('family')],
          snapshot: const {},
          photoOnly: true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester
          .widget<Switch>(find.byKey(const Key('story-remove-background')))
          .onChanged,
      isNull,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'reply sheet returns to the same story without lifecycle errors',
    (tester) async {
      phone(tester);
      final requests = <http.Request>[];
      final repo = repository(requests);
      final post = story('reply-story', 'Júlia');
      await tester.pumpWidget(
        MaterialApp(
          home: CommunityStoryViewer(
            stories: [post],
            initialStory: post,
            repository: repo,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tap(find.byKey(const Key('story-reply')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Será enviado no grupo Família.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('story-reply-input')),
        'Boa noite!',
      );
      await tester.tap(find.text('Enviar no grupo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        requests.any(
          (r) =>
              r.url.path.endsWith('/reply-story/reply') &&
              jsonDecode(r.body)['content'] == 'Boa noite!',
        ),
        isTrue,
      );
      expect(find.byKey(const Key('story-reply-input')), findsNothing);
      expect(find.byKey(const Key('story-close')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'chat check-in exports a PNG and sends only to the current group',
    (tester) async {
      phone(tester);
      final requests = <http.Request>[];
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((r) async {
          requests.add(r);
          return http.Response(
            jsonEncode({
              'code': 200,
              'data': {
                'id': 'photo-message',
                'content': '[Foto]',
                'isMine': true,
                'createdAt': DateTime.now().toIso8601String(),
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          home: CommunityStoryComposer(
            repository: RemoteCommunityRepository(api),
            groups: [group('family')],
            messageGroupId: 'family',
            snapshot: {'steps': 6240, 'stepGoal': 8000, 'week': <dynamic>[]},
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.ensureVisible(find.byKey(const Key('story-publish')));
      await tester.tap(find.byKey(const Key('story-publish')));
      for (var i = 0; i < 15 && requests.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
      }
      expect(requests, hasLength(1));
      expect(
        requests.single.url.path,
        endsWith('/groups/family/messages/photo'),
      );
      expect(
        requests.single.headers['content-type'],
        contains('multipart/form-data'),
      );
      expect(requests.single.bodyBytes.length, greaterThan(1000));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  const previewDir = String.fromEnvironment('BYND_PREVIEW_DIR');
  if (previewDir.isNotEmpty) {
    testWidgets('render source-aligned story previews', (tester) async {
      phone(tester);
      await tester.runAsync(() async {
        await (FontLoader(
          'Urbanist',
        )..addFont(rootBundle.load('assets/fonts/Urbanist.ttf'))).load();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      final post = story(
        'preview',
        'Júlia',
        payload: {
          'date': '2026-12-09',
          'sleepMinutes': 474,
          'sleepScore': 88,
          'wakeCount': 0,
          'bedtime': '23h05',
          'stages': List.generate(
            30,
            (i) => {
              'stage': ['light', 'deep', 'rem', 'light'][i % 4],
              'offset': i * 16,
              'minutes': 16,
            },
          ),
        },
      );
      final repo = repository([]);
      for (final kind in ['sleep', 'ranking', 'comparison', 'composer']) {
        final entry = kind == 'ranking'
            ? story(
                'rank',
                'Família',
                group: true,
                kind: 'ranking',
                payload: {
                  'title': 'Disputa de sono · faltam 3 dias',
                  'metric': 'sleep_minutes',
                  'unit': 'min',
                  'rows': List.generate(
                    5,
                    (i) => {
                      'rank': i + 1,
                      'displayName': [
                        'Você',
                        'Júlia',
                        'Vó Lúcia',
                        'Carla',
                        'Roberto',
                      ][i],
                      'currentValue': 462 - i * 12,
                      'isMe': i == 0,
                    },
                  ),
                },
              )
            : kind == 'comparison'
            ? story(
                'duel',
                'Júlia',
                kind: 'comparison',
                payload: {
                  'authorSeries': [435, 444, 450, 459, 464, 475, 485],
                  'viewerSeries': [462, 458, 463, 459, 462, 462, 462],
                  'delta': 12,
                  'metric': 'sleep',
                  'dates': List.generate(7, (i) => '2026-12-${i + 1}'),
                },
              )
            : post;
        await tester.pumpWidget(
          MaterialApp(
            home: RepaintBoundary(
              key: ValueKey('preview-$kind'),
              child: kind == 'composer'
                  ? CommunityStoryComposer(
                      repository: repo,
                      groups: [
                        group('Família'),
                        group('Faculdade'),
                        group('Trabalho'),
                        group('Primos'),
                      ],
                      snapshot: {
                        'steps': 6240,
                        'stepGoal': 8000,
                        'week': <dynamic>[],
                      },
                    )
                  : CommunityStoryViewer(
                      stories: [entry],
                      initialStory: entry,
                      repository: repo,
                    ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(ValueKey('preview-$kind')),
        );
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 1);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$previewDir/story-$kind.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          img.dispose();
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }
    });
  }
}
