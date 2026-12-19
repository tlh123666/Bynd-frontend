import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/presentation/community_page.dart';
import 'package:new_jcvital/features/community/domain/community_models.dart';

/// 复现真机社区页黑屏：用与后端一致形状的响应 pump 真实 CommunityPage。
void main() {
  test('personal challenge reads verified progress without group rankings', () {
    final c = CuratedChallenge.fromJson({
      'id': 'hrv',
      'durationDays': 7,
      'enrollmentStatus': 'participating',
      'progressSummaryAvailable': true,
      'today': {
        'dayNumber': 1,
        'trackingMode': 'health',
        'workoutMetric': 'hrv_ms',
        'verifiedValue': 46,
        'targetValue': 50,
      },
    });
    expect(c.today?.automatic, isTrue);
    expect(c.today?.value, 46);
    expect(c.today?.target, 50);
    expect(c.today?.completed, isFalse);
  });
  test('last pending day stays active and leaving is not an enrollment', () {
    final pending = CuratedChallenge.fromJson({
      'id': 'pending',
      'durationDays': 2,
      'enrollmentStatus': 'active',
      'days': [
        {'dayNumber': 1, 'completed': true},
        {'dayNumber': 2, 'completed': false},
      ],
    });
    expect(pending.isCompleted, isFalse);
    final left = CuratedChallenge.fromJson({
      'id': 'left',
      'enrollmentStatus': 'left',
    });
    expect(left.enrolled, isFalse);
  });
  test('completed challenge retains server cover and expert metadata', () {
    final result = CuratedChallenge.fromJson({
      'id': 'done',
      'durationDays': 2,
      'enrollmentStatus': 'completed',
      'coverUrl': 'https://example.org/cover.webp',
      'expert': {'name': 'Helena'},
      'availableUntil': '2026-12-07T00:00:00Z',
    });
    expect(result.isCompleted, isTrue);
    expect(result.coverUrl, 'https://example.org/cover.webp');
    expect(result.expertName, 'Helena');
    expect(result.availableUntil, isNotNull);
  });

  testWidgets('CommunityPage builds without exceptions on fixture data', (
    tester,
  ) async {
    final seen = <String>[];
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'test-token',
      client: MockClient((request) async {
        seen.add('${request.method} ${request.url.path}');
        return http.Response(
          jsonEncode({'code': 200, 'data': _responses(request)}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: CommunityPage(repository: RemoteCommunityRepository(api)),
      ),
    );
    // 不用 pumpAndSettle：若存在每帧循环（比如异常反复抛出）它会永不停止；
    // 每泵一帧取一次异常，全部打印。
    final caught = <Object?>[];
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final one = tester.takeException();
      if (one != null) caught.add(one);
    }
    // ignore: avoid_print
    print('CAUGHT ${caught.length} exceptions');
    for (final e in caught.toSet()) {
      // ignore: avoid_print
      print('EXCEPTION: $e');
    }
    expect(caught, isEmpty, reason: 'CommunityPage 每帧抛异常（真机上表现为整页黑屏）');
    // The two home actions must open their own sheet, not the old catalog tab.
    await tester.tap(find.byKey(const ValueKey('community-tab-1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Entrar com código'));
    await tester.tap(find.text('Entrar com código'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).maxLength,
      greaterThan(12),
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('community-create-group')));
    await tester.tap(find.byKey(const Key('community-create-group')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('tabs retract on scroll and team cards snap', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const previewDir = String.fromEnvironment('BYND_PREVIEW_DIR');
    if (previewDir.isNotEmpty) {
      await tester.runAsync(() async {
        for (final family in ['Urbanist', 'Geist']) {
          await (FontLoader(
            family,
          )..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
        }
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
    }
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((request) async {
        final path = request.url.path;
        Object data = _responses(request);
        if (path.endsWith('/community/groups')) {
          data = {
            'items': List.generate(
              4,
              (i) => {
                ...(_groups['items'] as List).first,
                'id': 'g${i + 1}',
                'name': 'Time ${i + 1}',
              },
            ),
          };
        } else if (path.endsWith('/messages')) {
          data = {
            'items': [
              {
                'id': 'preview',
                'authorDisplayName': 'Bruno',
                'content': 'Vamos caminhar hoje',
                'createdAt': '2026-12-07T07:45:00Z',
              },
            ],
          };
        } else if (path.endsWith('/goals')) {
          data = {
            'items': [
              {
                'id': 'goal',
                'status': 'active',
                'title': 'Sono do time',
                'category': 'sleep',
                'metric': 'sleep_minutes',
                'unit': 'min',
                'targetValue': 480,
                'teamProgressPercent': 80,
                'participatingCount': 4,
              },
            ],
          };
        } else if (path.endsWith('/ranking')) {
          data = {
            'items': List.generate(
              4,
              (i) => {
                'rank': i + 1,
                'userId': 'u$i',
                'displayName': 'Pessoa ${i + 1}',
                'currentValue': 474 - i * 12,
                'progressPercent': 98 - i * 4,
                'isMe': i == 1,
              },
            ),
          };
        } else if (path.endsWith('/community/challenges')) {
          data = {
            'items': [
              ...(_challenges['items'] as List),
              {
                ...(_challenges['items'] as List).first,
                'id': 'completed',
                'title': 'Desafio terminado',
                'enrollmentStatus': 'completed',
                'durationDays': 7,
                'completedDayCount': 7,
              },
              {
                ...(_challenges['items'] as List).first,
                'id': 'recommended',
                'title': 'Caminhar todos os dias',
                'domain': 'activity',
                'enrollmentStatus': '',
                'summary': 'Um passo de cada vez.',
              },
            ],
          };
        }
        return http.Response(
          jsonEncode({'code': 200, 'data': data}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: RepaintBoundary(
          key: boundaryKey,
          child: CommunityPage(repository: RemoteCommunityRepository(api)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    if (previewDir.isNotEmpty) {
      await tester.runAsync(() async {
        for (final path in [
          'assets/images/community/sleep.webp',
          'assets/images/community/water.webp',
          'assets/images/community/road.webp',
        ]) {
          await precacheImage(
            AssetImage(path),
            tester.element(find.byType(CommunityPage)),
          );
        }
      });
      await tester.pumpAndSettle();
    }
    final title = find.text('Comunidade');
    final titleY = tester.getTopLeft(title).dy;
    expect(
      tester.getTopLeft(find.byKey(const Key('community-notifications'))).dx,
      greaterThan(300),
    );
    final tabsY = tester
        .getTopLeft(find.byKey(const Key('community-home-tabs')))
        .dy;
    final carousel = find.byKey(const Key('community-group-carousel'));
    Future<void> capture(String name) async {
      if (previewDir.isEmpty) return;
      await tester.runAsync(() async {
        final image =
            await (boundaryKey.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$previewDir/$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('community-home-initial');
    await tester.drag(
      find.byKey(const Key('community-home-scroll')),
      const Offset(0, -290),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, titleY);
    final backdrop = find.byKey(const Key('community-header-backdrop'));
    expect(backdrop, findsOneWidget);
    expect(
      find.ancestor(of: backdrop, matching: find.byType(ShaderMask)),
      findsNothing,
    );
    expect(
      find.ancestor(of: backdrop, matching: find.byType(Opacity)),
      findsNothing,
    );
    final tabs = find.byKey(const Key('community-home-tabs'));
    expect(tester.getTopLeft(tabs).dy, lessThan(tabsY));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find
                .ancestor(of: tabs, matching: find.byType(AnimatedOpacity))
                .first,
          )
          .opacity,
      0,
    );
    await capture('community-home-scrolled');
    final second = find.byKey(const ValueKey('community-card-g2'));
    final secondX = tester.getTopLeft(second).dx;
    await tester.drag(carousel, const Offset(-280, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(second).dx, lessThan(secondX));
    expect(tester.takeException(), isNull);
    final standings = find.byKey(const ValueKey('community-standings-g2'));
    await tester.ensureVisible(standings);
    await tester.tap(standings);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('community-standings-list')), findsOneWidget);
    expect(find.text('Placar do grupo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('community-standings-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('community-standings-list')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Caminhar todos os dias'));
    await tester.pumpAndSettle();
    expect(find.text('Participar'), findsOneWidget);
    tester
        .widget<ListView>(find.byKey(const Key('community-home-scroll')))
        .controller!
        .jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('community-tab-1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('community-conversation-g1')),
      findsOneWidget,
    );
    expect(find.textContaining('Bruno: Vamos caminhar hoje'), findsWidgets);
    await capture('community-groups');
    await tester.tap(find.byKey(const ValueKey('community-tab-2')));
    await tester.pumpAndSettle();
    expect(find.text('Participando'), findsOneWidget);
    final pinnedTabsY = tester
        .getTopLeft(find.byKey(const Key('community-home-tabs')))
        .dy;
    await capture('community-challenges');
    await tester.scrollUntilVisible(
      find.text('Desafio terminado'),
      180,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('community-home-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Resultado'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('community-home-tabs'))).dy,
      lessThan(pinnedTabsY),
    );
    await tester.drag(
      find.byKey(const Key('community-home-scroll')),
      const Offset(0, 90),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('community-home-tabs'))).dy,
      pinnedTabsY,
    );
    await capture('community-challenges-completed');
    tester.view.physicalSize = const Size(320, 700);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

Map<String, dynamic> _responses(http.Request request) {
  final path = request.url.path;
  if (path.endsWith('/community/groups')) return _groups;
  if (path.endsWith('/community/invitations')) return _invitations;
  if (path.endsWith('/community/challenges/g1-sono')) {
    return _challengeDetail;
  }
  if (path.endsWith('/community/challenges')) return _challenges;
  if (path.contains('/community/groups/g1/goals')) return _goals;
  if (path.contains('/community/groups/g1/atlas')) return _atlas;
  if (path.contains('/community/groups/g1/ranking') ||
      path.contains('ranking')) {
    return _ranking;
  }
  if (path.contains('/community/groups/g1/messages')) return _messages;
  return const {};
}

const _groups = {
  'items': [
    {
      'id': 'g1',
      'name': 'Corrida de sábado',
      'description': '',
      'visibility': 'private',
      'membershipState': 'joined',
      'role': 'member',
      'memberCount': 5,
      'unreadCount': 0,
      'messageMuted': false,
      'members': [
        {
          'userId': 'u-me',
          'displayName': 'Camila',
          'role': 'owner',
          'isMe': true,
        },
        {
          'userId': 'u-2',
          'displayName': 'Bruno',
          'role': 'member',
          'isMe': false,
        },
      ],
    },
  ],
};

const _invitations = {'items': []};

const _challenges = {
  'items': [
    {
      'id': 'g1-sono',
      'title': 'Dormir antes das 23h',
      'summary': '',
      'description': '',
      'domain': 'sleep',
      'durationDays': 21,
      'status': 'active',
      'enrollmentStatus': 'enrolled',
      'premiumRequired': false,
      'days': [],
    },
  ],
};

final _challengeDetail = {
  'id': 'g1-sono',
  'title': 'Dormir antes das 23h',
  'summary': '',
  'description': '',
  'domain': 'sleep',
  'durationDays': 21,
  'status': 'active',
  'enrollmentStatus': 'enrolled',
  'premiumRequired': false,
  'days': [
    {
      'dayNumber': 3,
      'title': 'Noite 3',
      'action': 'Deitar até 23h15',
      'completed': false,
      'date': '2026-11-17',
    },
  ],
};

const _goals = {'items': []};

const _atlas = {'items': []};

const _ranking = {'items': []};

const _messages = {
  'items': [
    {
      'id': 'm1',
      'groupId': 'g1',
      'authorUserId': 'u-2',
      'authorDisplayName': 'Bruno',
      'content': 'Check-in de hoje',
      'createdAt': '2026-11-17T10:40:00Z',
      'isMine': false,
      'isRecalled': false,
      'canRecall': false,
      'mentionsMe': false,
    },
  ],
};
