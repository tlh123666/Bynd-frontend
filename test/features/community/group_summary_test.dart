import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/group_metric_consent.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/presentation/community_page.dart';
import 'package:new_jcvital/features/community/presentation/group_summary_sheet.dart';
import 'package:new_jcvital/features/community/presentation/team_metric_consent_sheet.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

const _goal = {
  'id': 'goal-1',
  'groupId': 'g1',
  'title': 'Caminhar juntos',
  'category': 'activity',
  'metric': 'steps',
  'targetValue': 100000,
  'unit': 'passos',
  'status': 'active',
  'myCurrentValue': 0,
  'myProgressPercent': 0,
  'teamProgressPercent': 40,
  'participatingCount': 3,
  'canManage': false,
};

const _insight = {
  'insightId': 'i1',
  'type': 'sleep',
  'title': 'Sono e recuperação',
  'summary': 'Nas noites com mais sono a recuperação subiu.',
  'actionableSteps': ['Manter o horário'],
};

Map<String, dynamic> _response(String path) {
  if (path.endsWith('/goals')) {
    return {
      'items': [_goal],
    };
  }
  if (path.endsWith('/atlas')) {
    return {
      'items': [_insight],
    };
  }
  if (path.endsWith('/community/groups')) {
    return {
      'items': [
        {
          'id': 'g1',
          'name': 'Família',
          'description': '',
          'visibility': 'private',
          'membershipState': 'joined',
          'role': 'member',
          'memberCount': 3,
          'unreadCount': 0,
        },
      ],
    };
  }
  return {'items': []};
}

({ApiClient api, List<String> seen}) _mock() {
  final seen = <String>[];
  final api = ApiClient(
    baseUrl: Uri.parse('https://example.org/api/v1'),
    tokenProvider: () async => 'test-token',
    client: MockClient((request) async {
      final path = request.url.path;
      seen.add('${request.method} $path');
      return http.Response(
        jsonEncode({'code': 200, 'data': _response(path)}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  return (api: api, seen: seen);
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('pt', 'BR'),
  supportedLocales: const <Locale>[Locale('pt', 'BR')],
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: home,
);

/// The consent sheet shows a SnackBar, so it needs a Scaffold ancestor.
Widget _scaffoldApp(Widget child, {Key? key}) => _app(
  Scaffold(
    body: KeyedSubtree(key: key, child: child),
  ),
);

void main() {
  testWidgets(
    'CommunityPage loads standings for the supplied carousel design',
    (tester) async {
      tester.view.physicalSize = const Size(471, 990);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final m = _mock();
      addTearDown(m.api.close);
      await tester.pumpWidget(
        _app(CommunityPage(repository: RemoteCommunityRepository(m.api))),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();

      expect(
        m.seen.where((entry) => entry.contains('ranking')),
        hasLength(1),
        reason: 'December 7 home design uses standings on joined team cards',
      );
      expect(m.seen.any((e) => e.endsWith('/groups/g1/goals')), isTrue);
      expect(find.text('Ver ranking'), findsNothing);
      expect(find.byKey(const ValueKey('community-card-g1')), findsOneWidget);
      expect(find.text('Caminhar juntos'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('group summary shows collective progress without any ranking', (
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
        GroupSummarySheet(
          groupId: 'g1',
          groupName: 'Família',
          repository: RemoteCommunityRepository(m.api),
          consentStore: InMemoryGroupMetricConsentStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Sem ranking · sem placar · sem comparação entre pessoas'),
      findsOneWidget,
    );
    expect(find.text('40% concluído'), findsOneWidget);
    expect(find.text('3 participantes'), findsOneWidget);
    expect(find.text('Sono e recuperação'), findsOneWidget);
    expect(
      find.textContaining(
        '3 pessoas participam e o progresso coletivo é de 40%',
      ),
      findsOneWidget,
    );
    expect(find.text('Ver ranking'), findsNothing);
    expect(find.text('Placar'), findsNothing);
  });

  testWidgets('per-metric consent persists and can be fully turned off', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(471, 990);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = InMemoryGroupMetricConsentStore();
    await tester.pumpWidget(
      _scaffoldApp(TeamMetricConsentSheet(groupId: 'g1', store: store)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sono'), findsOneWidget);
    expect(find.text('Recuperação'), findsOneWidget);
    expect(find.text('Passos'), findsOneWidget);
    expect(find.text('Treino'), findsOneWidget);
    // Default is opt-in, never pre-authorized.
    expect(find.text('Autorizado'), findsNothing);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('Autorizado'), findsOneWidget);
    await tester.tap(find.text('Salvar preferências'));
    await tester.pumpAndSettle();

    final saved = await store.load('g1');
    expect(saved.isEnabled(GroupMetric.sleep), isTrue);
    expect(saved.enabled.length, 1);

    // Re-open with a fresh state: all-off must be allowed.
    await tester.pumpWidget(
      _scaffoldApp(
        TeamMetricConsentSheet(groupId: 'g1', store: store),
        key: const ValueKey('reopen'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma métrica autorizada'), findsOneWidget);
  });
}
