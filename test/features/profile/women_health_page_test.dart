import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/profile/women_health_page.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('cycle page uses overview rather than fourteen daily requests', (
    tester,
  ) async {
    final seen = <http.Request>[];
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((request) async {
        seen.add(request);
        final overview = request.url.path.endsWith('/cycle/overview');
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': overview
                ? {
                    'cycleDay': 7,
                    'phase': 'menstruation_reported',
                    'settings': {
                      'trackingEnabled': true,
                      'typicalCycleDays': 28,
                      'reproductiveStage': 'menstruating',
                    },
                    'trends': {
                      'recordedCycles': 3,
                      'minCycleDays': 27,
                      'maxCycleDays': 29,
                      'cycleVariationDays': 2,
                    },
                    'reading': {'skinTemperatureDeviationCelsius': -.2},
                    'history': [
                      {
                        'statDate': request.url.queryParameters['statDate'],
                        'skinTemperatureDeviationCelsius': null,
                      },
                    ],
                    'symptoms': [],
                    'diaryObservations': [],
                    'temperatureInsight': {'available': false},
                  }
                : {},
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: WomenHealthPage(api: api, onSettings: () async => false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('7'), findsOneWidget);
    expect(find.text('MENSTRUAÇÃO REGISTRADA'), findsOneWidget);
    expect(seen.length, 2);
    expect(seen.any((r) => r.url.path.endsWith('/daily-summary')), isFalse);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(
      seen.length,
      2,
      reason: 'Viewing settings without changes must not refresh',
    );
    await tester.tap(find.text('Ontem'));
    await tester.pumpAndSettle();
    final requests = seen
        .where((r) => r.url.path.endsWith('/cycle/overview'))
        .toList();
    expect(requests.length, 2);
    expect(
      requests[0].url.queryParameters['statDate'],
      isNot(requests[1].url.queryParameters['statDate']),
    );
    expect(tester.takeException(), isNull);
  });
}
