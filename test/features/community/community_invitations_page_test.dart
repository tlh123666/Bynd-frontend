import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/presentation/community_page.dart';
import 'package:new_jcvital/features/community/presentation/community_invitations_page.dart';
import 'package:new_jcvital/features/community/presentation/community_new_page.dart';
import 'package:new_jcvital/features/community/presentation/group_chat_page.dart';
import 'package:new_jcvital/features/community/presentation/group_invite_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

const _invite = {
  'id': 'i1',
  'groupId': 'g1',
  'groupName': 'Primos',
  'inviterName': 'Gabi',
  'memberCount': 4,
  'createdAt': '2026-12-07T00:00:00Z',
};
Widget _app(Widget page) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: page,
);
http.Response _ok(Object data) => http.Response(
  jsonEncode({'code': 200, 'data': data}),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets(
    'code entry previews a shared link and joins only on confirmation',
    (tester) async {
      const code = 'ABCDEFGHJK2M';
      var previews = 0, joins = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          switch (request.url.path.split('/').last) {
            case 'preview':
              previews++;
              expect(jsonDecode(request.body), {'code': code});
              return _ok({'name': 'Primos'});
            case 'join':
              joins++;
              expect(jsonDecode(request.body), {'code': code, 'consent': true});
              return _ok({
                'id': 'g1',
                'name': 'Primos',
                'membershipState': 'joined',
              });
            default:
              return _ok({'items': <Object>[]});
          }
        }),
      );
      addTearDown(api.close);
      final repo = RemoteCommunityRepository(api);
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () => CommunityNewPage.showEntry(
                    context,
                    repository: repo,
                    code: true,
                  ),
                  child: const Text('Open code'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open code'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        repo.groupInviteLink(code).toString(),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar no grupo'));
      await tester.pumpAndSettle();
      expect(previews, 1);
      expect(joins, 0);
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: dialog, matching: find.text('Primos')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Entrar no grupo')),
      );
      await tester.pumpAndSettle();
      expect(joins, 1);
      expect(find.byType(GroupChatPage), findsOneWidget);
    },
  );

  testWidgets(
    'contact picker fills the address and explicit send posts only that email',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const channel = MethodChannel('com.bynd/community_contacts');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'pickEmail');
        return 'person@example.org';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      var invitations = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          expect(
            request.url.path,
            '/api/v1/me/community/groups/g1/invitations',
          );
          expect(jsonDecode(request.body), {'email': 'person@example.org'});
          invitations++;
          return _ok({});
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: GroupInviteSheet(
              repository: RemoteCommunityRepository(api),
              groupId: 'g1',
              groupName: 'Primos',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Escolher um e-mail dos contatos'));
      await tester.pumpAndSettle();
      expect(find.text('person@example.org'), findsOneWidget);
      expect(invitations, 0);
      await tester.tap(find.text('Enviar'));
      await tester.pumpAndSettle();
      expect(invitations, 1);
      expect(find.text('Convite enviado.'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'bell opens a full page and closing untouched does not reload home',
    (tester) async {
      var groupReads = 0, writes = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          if (request.method == 'POST') writes++;
          if (request.url.path.endsWith('/community/groups')) groupReads++;
          return _ok({
            'items': request.url.path.endsWith('/group-invitations')
                ? [_invite]
                : [],
          });
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        _app(CommunityPage(repository: RemoteCommunityRepository(api))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('community-notifications')));
      await tester.pumpAndSettle();
      expect(find.byType(CommunityInvitationsPage), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Grupo · Primos'), findsOneWidget);
      expect(find.text('Gabi convidou você · 4 pessoas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('community-invitations-back')));
      await tester.pumpAndSettle();
      expect(groupReads, 1);
      expect(writes, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed response keeps the invite and retry removes only after success',
    (tester) async {
      var attempts = 0, changed = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          if (request.method == 'POST') {
            attempts++;
            expect(jsonDecode(request.body)['accept'], isFalse);
            if (attempts == 1) {
              return http.Response(
                jsonEncode({'message': 'unavailable'}),
                503,
                headers: {'content-type': 'application/json'},
              );
            }
            return _ok({});
          }
          return _ok({
            'items': [_invite],
          });
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        _app(
          CommunityInvitationsPage(
            repository: RemoteCommunityRepository(api),
            onChanged: () => changed++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final baseline = changed;
      await tester.tap(find.byKey(const ValueKey('invitation-decline-i1')));
      await tester.pumpAndSettle();
      expect(find.text('Grupo · Primos'), findsOneWidget);
      expect(changed, baseline);
      await tester.tap(find.byKey(const ValueKey('invitation-decline-i1')));
      await tester.pumpAndSettle();
      expect(find.text('Grupo · Primos'), findsNothing);
      expect(changed, baseline + 1);
      expect(attempts, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'accept blocks duplicate submissions and opens the joined conversation',
    (tester) async {
      var writes = 0;
      final response = Completer<http.Response>();
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/respond')) {
            writes++;
            expect(jsonDecode(request.body)['accept'], isTrue);
            return response.future;
          }
          if (request.url.path.endsWith('/group-invitations')) {
            return _ok({
              'items': [_invite],
            });
          }
          if (request.url.path.endsWith('/groups/g1')) {
            return _ok({
              'group': {
                'id': 'g1',
                'name': 'Primos',
                'membershipState': 'joined',
              },
              'members': [],
            });
          }
          return _ok({'items': []});
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        _app(
          CommunityInvitationsPage(repository: RemoteCommunityRepository(api)),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byKey(const ValueKey('invitation-accept-i1'));
      await tester.tap(button);
      await tester.pump();
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('invitation-decline-i1')),
            )
            .onPressed,
        isNull,
      );
      response.complete(_ok({}));
      await tester.pumpAndSettle();
      expect(writes, 1);
      expect(find.byType(GroupChatPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
