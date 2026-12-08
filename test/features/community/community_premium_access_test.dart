import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/community/data/remote_community_repository.dart';
import 'package:new_jcvital/features/community/presentation/community_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  for (final scenario in ['locked', 'expired', 'member', 'other forbidden']) {
    testWidgets('challenge access: $scenario', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var joins = 0;
      var enrolled = false;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((request) async {
          final challenge = <String, Object>{
            'id': 'c1',
            'title': 'Caminhar todos os dias',
            'domain': 'body',
            'durationDays': 14,
            'summary': 'Um passo por dia.',
            'premiumRequired': scenario != 'other forbidden',
            'accessState': scenario == 'locked' ? 'locked' : 'available',
            'enrollmentStatus': enrolled ? 'participating' : '',
            'progressSummaryAvailable': enrolled,
            'currentDayNumber': 1,
          };
          Object data = {'items': <Object>[]};
          if (request.url.path.endsWith('/challenges/c1/join')) {
            joins++;
            if (scenario == 'expired' || scenario == 'other forbidden') {
              return http.Response(
                jsonEncode({
                  'code': 403,
                  'message': scenario == 'expired'
                      ? 'premium membership is required'
                      : 'Forbidden by policy',
                }),
                403,
                headers: {'content-type': 'application/json'},
              );
            }
            enrolled = true;
            data = challenge;
          } else if (request.url.path.endsWith('/challenges')) {
            data = {
              'items': [challenge],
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
      await tester.tap(find.byKey(const ValueKey('community-tab-2')));
      await tester.pumpAndSettle();
      final action = find.byKey(
        const ValueKey('community-challenge-action-c1'),
      );
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      if (scenario == 'locked' || scenario == 'expired') {
        expect(
          find.byKey(const Key('community-premium-required')),
          findsOneWidget,
        );
        expect(
          find.textContaining('assinatura BYND Premium ativa'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('community-premium-plans')),
          findsOneWidget,
        );
        expect(joins, scenario == 'locked' ? 0 : 1);
        await tester.tap(find.byKey(const Key('community-premium-later')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('community-premium-required')),
          findsNothing,
        );
      } else {
        expect(joins, 1);
        expect(
          find.byKey(const Key('community-premium-required')),
          findsNothing,
        );
        expect(enrolled, scenario == 'member');
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
