import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/checkin_card.dart';
import 'package:new_jcvital/features/community/data/checkin_metrics_source.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/presentation/group_chat_page.dart';

class FakeMetricsSource implements CheckinMetricsSource {
  @override
  Future<List<CheckinMetric>> load(String locale) async => const [
    CheckinMetric(key: CheckinMetricKey.sleep, value: '7h42'),
    CheckinMetric(key: CheckinMetricKey.recovery, value: '57'),
    CheckinMetric(key: CheckinMetricKey.steps, value: '6.240'),
    CheckinMetric(key: CheckinMetricKey.workout, value: '35 min'),
  ];
}

const _group = {
  'group': {
    'id': 'g1',
    'name': 'Família',
    'description': '',
    'visibility': 'private',
    'membershipState': 'joined',
    'role': 'owner',
    'memberCount': 2,
    'unreadCount': 0,
    'messageMuted': false,
  },
  'members': [
    {'userId': 'u-me', 'displayName': 'Camila', 'role': 'owner', 'isMe': true},
    {'userId': 'u-2', 'displayName': 'Bruno', 'role': 'member', 'isMe': false},
  ],
};

Map<String, dynamic> _message(String id, String content) => {
  'id': id,
  'groupId': 'g1',
  'authorUserId': 'u-me',
  'authorDisplayName': 'Camila',
  'content': content,
  'createdAt': '2026-12-01T10:00:00Z',
  'isMine': true,
  'isRecalled': false,
  'canRecall': true,
  'mentionsMe': false,
};

const _existingCard = '''✓ Check-in de hoje
Sono · 7h42
Recuperação · 57
✎ Bom dia!''';

({ApiClient api, List<http.Request> seen}) _mock() {
  final seen = <http.Request>[];
  final api = ApiClient(
    baseUrl: Uri.parse('https://example.org/api/v1'),
    tokenProvider: () async => 'test-token',
    client: MockClient((request) async {
      seen.add(request);
      final path = request.url.path;
      Object data;
      if (path.endsWith('/messages') && request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        data = _message('m-new', body['content'] as String? ?? '');
      } else if (path.endsWith('/messages')) {
        data = {
          'items': [_message('m1', _existingCard)],
        };
      } else if (path.endsWith('/goals')) {
        data = {'items': <dynamic>[]};
      } else if (path.endsWith('/messages/read')) {
        data = <String, dynamic>{};
      } else if (path.endsWith('/notification-settings') &&
          request.method == 'PATCH') {
        data = <String, dynamic>{};
      } else {
        data = _group;
      }
      return http.Response(
        jsonEncode({'code': 200, 'data': data}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  return (api: api, seen: seen);
}

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: child,
);

void main() {
  setUp(() {
    // 固定视口，让 ListView 与底部浮层的相对位置可验证。
  });

  testWidgets('chat shows group options and reserves space above composer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(471, 990);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final m = _mock();
    addTearDown(m.api.close);
    await tester.pumpWidget(
      _app(
        GroupChatPage(
          groupId: 'g1',
          groupName: 'Família',
          repository: RemoteCommunityRepository(m.api),
          metricsSource: FakeMetricsSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('group-chat-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('checkin-card-title')), findsOneWidget);
    expect(find.text('7h42'), findsOneWidget);

    final list = tester.widget<ListView>(find.byType(ListView).first);
    expect((list.padding! as EdgeInsets).bottom, greaterThanOrEqualTo(176));
    expect(
      m.seen.any(
        (r) =>
            r.url.path.endsWith('/messages/read') &&
            (jsonDecode(r.body) as Map)['lastMessageId'] == 'm1',
      ),
      isTrue,
      reason: 'read receipt must carry the last message id',
    );
  });

  testWidgets('mute button toggles message notifications via API', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(471, 990);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final m = _mock();
    addTearDown(m.api.close);
    await tester.pumpWidget(
      _app(
        GroupChatPage(
          groupId: 'g1',
          groupName: 'Família',
          repository: RemoteCommunityRepository(m.api),
          metricsSource: FakeMetricsSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 初始未静音：显示「静音」图标。
    await tester.tap(find.byKey(const Key('group-chat-menu')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    await tester.tap(find.byIcon(Icons.notifications_none));
    await tester.pumpAndSettle();

    // 切换后显示「已静音」图标，且向后端提交了 muted=true。
    await tester.tap(find.byKey(const Key('group-chat-menu')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.notifications_off_outlined), findsOneWidget);
    final patch = m.seen.firstWhere(
      (r) =>
          r.url.path.endsWith('/notification-settings') && r.method == 'PATCH',
    );
    expect((jsonDecode(patch.body) as Map)['muted'], isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('plus button sends a selected-metrics check-in card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(471, 990);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final m = _mock();
    addTearDown(m.api.close);
    await tester.pumpWidget(
      _app(
        GroupChatPage(
          groupId: 'g1',
          groupName: 'Família',
          repository: RemoteCommunityRepository(m.api),
          metricsSource: FakeMetricsSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('group-attachments')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('group-checkin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('checkin-section')), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Tudo bem!');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('checkin-send')));
    await tester.pumpAndSettle();

    final post = m.seen.firstWhere(
      (r) => r.url.path.endsWith('/messages') && r.method == 'POST',
    );
    final content = (jsonDecode(post.body) as Map)['content'] as String;
    final card = CommunityCheckinCard.tryParse(content);
    expect(card, isNotNull);
    expect(card!.note, 'Tudo bem!');
    expect(
      card.metrics.length,
      2,
      reason: 'default selection is the first two readings',
    );
    expect(find.byKey(const ValueKey('checkin-card-title')), findsNWidgets(2));
  });
  testWidgets('group card can send selected sleep and saved workout totals', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(471, 990);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final m = _mock();
    addTearDown(m.api.close);
    await tester.pumpWidget(
      _app(
        GroupChatPage(
          groupId: 'g1',
          groupName: 'Familia',
          repository: RemoteCommunityRepository(m.api),
          metricsSource: FakeMetricsSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('group-attachments')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('group-checkin')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Passos'));
    await tester.tap(find.text('Passos'));
    await tester.ensureVisible(find.text('Treino'));
    await tester.tap(find.text('Treino'));
    await tester.tap(find.byKey(const ValueKey('checkin-send')));
    await tester.pumpAndSettle();
    final post = m.seen.singleWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/messages'),
    );
    final card = CommunityCheckinCard.tryParse(
      (jsonDecode(post.body) as Map)['content'] as String,
    )!;
    expect(
      card.metrics.map((m) => m.key).toSet(),
      CheckinMetricKey.values.toSet(),
    );
    expect(
      card.metrics.singleWhere((m) => m.key == CheckinMetricKey.sleep).value,
      '7h42',
    );
    expect(
      card.metrics.singleWhere((m) => m.key == CheckinMetricKey.workout).value,
      '35 min',
    );
    expect(post.url.path, endsWith('/groups/g1/messages'));
    expect(tester.takeException(), isNull);
  });
}
