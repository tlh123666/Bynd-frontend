import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/presentation/group_activities_page.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';

void main() {
  setUp(
    () => ActivityTypeDirectoryService.testLoader = ({required locale}) async =>
        ActivityTypeDirectoryData(locale: locale, version: 1, categories: []),
  );
  tearDown(() => ActivityTypeDirectoryService.testLoader = null);
  Map<String, dynamic> goal() => {
    'id': 'a1',
    'groupId': 'g1',
    'title': 'Daily sleep',
    'category': 'health',
    'metric': 'sleep_minutes',
    'unit': 'min',
    'targetValue': 480,
    'aggregation': 'average',
    'allowManual': true,
    'trackingMode': 'health',
    'myParticipationState': 'participating',
    'status': 'active',
    'canManage': true,
    'startsAt': DateTime.now()
        .toUtc()
        .subtract(const Duration(days: 2))
        .toIso8601String(),
    'endsAt': DateTime.now()
        .toUtc()
        .add(const Duration(days: 20))
        .toIso8601String(),
  };
  Future<void> mount(
    WidgetTester t,
    List<http.Request> requests, {
    String role = 'owner',
    bool fail = false,
  }) async {
    final api = ApiClient(
      baseUrl: Uri.parse('https://test.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((r) async {
        requests.add(r);
        Object data;
        if (r.method == 'PUT' && r.url.path.endsWith('/days')) {
          if (fail) return http.Response('{}', 503);
          data = {};
        } else if (r.method == 'POST') {
          data = goal();
        } else if (r.url.path.contains('/activity')) {
          data = {
            'goal': goal(),
            'days': [],
            'ranking': {
              'items': [
                {
                  'rank': 1,
                  'displayName': 'You',
                  'currentValue': 480,
                  'recordedDays': 2,
                  'manualDays': 1,
                },
              ],
              'unit': 'min',
            },
          };
        } else if (r.url.path.endsWith('/goals')) {
          data = {
            'items': [goal()],
          };
        } else {
          data = {
            'group': {'id': 'g1', 'name': 'Family', 'role': role},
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
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en'),
        home: GroupActivitiesPage(
          repository: RemoteCommunityRepository(api),
          groupId: 'g1',
          groupName: 'Family',
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  for (final entry in [
    ('Early bedtime', 'bedtime', 'days', 1380),
    ('Regular wake time', 'wake_time', 'days', 420),
    ('Workout streak', 'workout_count', 'streak', null),
    ('Active calories', 'active_calories', 'sum', null),
    ('Zone 2 training', 'zone2_minutes', 'sum', null),
    ('After-meal walk', 'meal_steps', 'sum', 720),
    ('Active hours', 'active_hours', 'sum', null),
    ('Sleep consistency', 'sleep_regular', 'days', null),
    ('Recovery target', 'recovery_score', 'days', null),
    ('Personal improvement', 'steps', 'improvement', null),
  ]) {
    testWidgets('publish template ${entry.$1}', (t) async {
      final requests = <http.Request>[];
      await mount(t, requests);
      await t.tap(find.byKey(const Key('create-group-activity')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('activity-templates')));
      await t.pumpAndSettle();
      final item = find.text(entry.$1).last;
      await t.ensureVisible(item);
      await t.pumpAndSettle();
      await t.tap(item);
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('activity-title')), entry.$1);
      await t.scrollUntilVisible(
        find.text('Publish'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Publish'));
      await t.pumpAndSettle();
      final body =
          jsonDecode(requests.firstWhere((r) => r.method == 'POST').body)
              as Map;
      expect(body['metric'], entry.$2);
      expect(body['aggregation'], entry.$3);
      expect(body['windowMinute'], entry.$4);
      expect(body['allowManual'], entry.$3 != 'improvement');
      expect(
        body['trackingMode'],
        {'zone2_minutes', 'workout_count'}.contains(entry.$2)
            ? 'workout'
            : 'health',
      );
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('only group managers see publication and rules reach backend', (
    t,
  ) async {
    final requests = <http.Request>[];
    await mount(t, requests);
    await t.tap(find.byKey(const Key('create-group-activity')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('activity-title')), 'Walking daily');
    await t.enterText(
      find.byKey(const Key('activity-description')),
      'Walk every day',
    );
    await t.scrollUntilVisible(
      find.text('Publish'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Publish'));
    await t.pumpAndSettle();
    final create = requests.firstWhere((r) => r.method == 'POST');
    final body = jsonDecode(create.body) as Map;
    expect(body['description'], 'Walk every day');
    expect(body['aggregation'], 'sum');
    expect(body['trackingMode'], 'health');
    expect(body['allowManual'], true);
    expect(body['endsAt'], isNotNull);
    expect(t.takeException(), isNull);
  });
  testWidgets('admin edits only published activity title and description', (
    t,
  ) async {
    final requests = <http.Request>[];
    await mount(t, requests, role: 'admin');
    await t.tap(find.byKey(const ValueKey('manage-activity-a1')));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit activity'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('edit-group-name')),
      'New sleep goal',
    );
    await t.enterText(
      find.byKey(const Key('edit-group-description')),
      'Sleep daily',
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('save-group-info')));
    await t.tap(find.byKey(const Key('save-group-info')));
    await t.pumpAndSettle();
    final patch = requests.singleWhere((r) => r.method == 'PATCH');
    expect(patch.url.path, endsWith('/goals/a1/details'));
    expect(jsonDecode(patch.body), {
      'title': 'New sleep goal',
      'description': 'Sleep daily',
    });
  });
  testWidgets('admin deletion requires explicit confirmation', (t) async {
    final requests = <http.Request>[];
    await mount(t, requests, role: 'admin');
    await t.tap(find.byKey(const ValueKey('manage-activity-a1')));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete activity'));
    await t.pumpAndSettle();
    expect(requests.where((r) => r.method == 'DELETE'), isEmpty);
    await t.tap(find.byKey(const Key('confirm-group-action')));
    await t.pumpAndSettle();
    expect(
      requests.singleWhere((r) => r.method == 'DELETE').url.path,
      endsWith('/goals/a1'),
    );
  });
  testWidgets('member cannot access activity publication UI', (t) async {
    await mount(t, [], role: 'member');
    expect(find.byKey(const Key('create-group-activity')), findsNothing);
  });
  testWidgets('daily entry shows source counts and retains failed edits', (
    t,
  ) async {
    final requests = <http.Request>[];
    await mount(t, requests, fail: true);
    await t.tap(find.text('Daily sleep'));
    await t.pumpAndSettle();
    expect(find.text('2 days · 1 manual'), findsOneWidget);
    await t.tap(find.byKey(const Key('activity-checkin')));
    await t.pumpAndSettle();
    expect(find.text('Manual entry'), findsOneWidget);
    await t.enterText(find.byKey(const Key('activity-daily-value')), '482');
    await t.ensureVisible(find.text('Save check-in'));
    await t.tap(find.text('Save check-in'));
    await t.pumpAndSettle();
    expect(find.text('482'), findsOneWidget);
    expect(find.byType(AppNotice), findsOneWidget);
    final sent =
        jsonDecode(
              requests
                  .firstWhere(
                    (r) => r.method == 'PUT' && r.url.path.endsWith('/days'),
                  )
                  .body,
            )
            as Map;
    expect(sent['value'], 482);
    expect(sent['source'], 'manual');
    expect(sent['date'], isNotNull);
    expect(t.takeException(), isNull);
  });
}
