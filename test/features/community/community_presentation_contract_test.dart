import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/domain/community_models.dart';
import 'package:new_jcvital/features/community/presentation/community_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  test('server today summary wins over the first missed day', () {
    final c = CuratedChallenge.fromJson({
      'id': 'sleep',
      'domain': 'sleep_recovery',
      'durationDays': 21,
      'enrollmentStatus': 'participating',
      'progressSummaryAvailable': true,
      'currentDayNumber': 9,
      'completedDayCount': 7,
      'participantCount': 50,
      'today': {'dayNumber': 9, 'completed': true, 'checkedIn': true},
      'days': [
        {'dayNumber': 1, 'completed': false},
      ],
    });
    expect(c.isSleep, isTrue);
    expect(c.today!.dayNumber, 9);
    expect(c.today!.completed, isTrue);
    expect(c.currentDayNumber, 9);
    expect(c.completedDayCount, 7);
    expect(c.participantCount, 50);
    final future = CuratedChallenge.fromJson({
      'id': 'future',
      'durationDays': 21,
      'progressSummaryAvailable': true,
      'currentDayNumber': 0,
      'days': [
        {'dayNumber': 1, 'completed': false},
      ],
    });
    expect(future.today, isNull);
    expect(future.currentDayNumber, 0);
  });

  testWidgets(
    'hub uses compact summaries without loading all messages and challenge days',
    (tester) async {
      final seen = <String>[];
      var offline = false;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          if (offline) {
            return http.Response(
              jsonEncode({'code': 400, 'message': 'Unavailable'}),
              400,
            );
          }
          final path = request.url.path;
          seen.add(path);
          Object data = {'items': <Object>[]};
          if (path.endsWith('/community/groups')) {
            data = {
              'items': [
                {
                  'id': 'group',
                  'name': 'Familia',
                  'membershipState': 'joined',
                  'memberCount': 2,
                  'unreadCount': 2,
                  'messagePreviewAvailable': true,
                  'lastMessage': {
                    'id': 'last',
                    'authorDisplayName': 'Julia',
                    'content': 'Bom dia',
                    'createdAt': '2026-12-07T08:00:00Z',
                  },
                },
              ],
            };
          }
          if (path.endsWith('/community/challenges')) {
            data = {
              'items': [
                {
                  'id': 'challenge',
                  'title': 'Sono',
                  'domain': 'sleep_recovery',
                  'durationDays': 21,
                  'enrollmentStatus': 'participating',
                  'progressSummaryAvailable': true,
                  'currentDayNumber': 9,
                  'completedDayCount': 7,
                  'today': {
                    'dayNumber': 9,
                    'completed': true,
                    'checkedIn': true,
                  },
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
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CommunityPage(repository: RemoteCommunityRepository(api)),
        ),
      );
      await tester.pumpAndSettle();
      expect(seen.any((p) => p.endsWith('/messages')), isFalse);
      expect(seen.any((p) => p.endsWith('/challenges/challenge')), isFalse);
      expect(find.text('Noite 9'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('community-tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Julia: Bom dia'), findsOneWidget);
      offline = true;
      await tester
          .widget<AppPullToRefresh>(find.byType(AppPullToRefresh))
          .onRefresh();
      await tester.pumpAndSettle();
      expect(
        find.text('Julia: Bom dia'),
        findsOneWidget,
        reason: 'Failed refresh must preserve existing conversations',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
