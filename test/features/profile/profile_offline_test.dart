import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/core/storage/account_cache.dart';
import 'package:new_jcvital/design_system/components/elastic_refresh_container.dart';
import 'package:new_jcvital/design_system/components/app_notice.dart';
import 'package:new_jcvital/features/profile/profile_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  setUpAll(() async {
    await (FontLoader(
      'Urbanist',
    )..addFont(rootBundle.load('assets/fonts/Urbanist.ttf'))).load();
  });
  testWidgets(
    'female section exists on first cached frame and survives offline refresh',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final cache = AccountCache('test.profile.widget', accountId: 'alice');
      await cache.merge({
        'profile': {
          'fullName': 'Alice',
          'biologicalSex': 'female',
          'birthDate': '1992-04-17',
        },
        'measurements': {'heightCm': 168, 'weightKg': 62},
        'cycleSettings': {'trackingEnabled': true},
      });
      final requests = Completer<void>();
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((r) async {
          await requests.future;
          throw http.ClientException('offline');
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ProfilePage(api: api, cache: cache),
        ),
      );
      await tester.pump();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Saúde da mulher'), findsOneWidget);
      final refresh = tester.widget<ElasticRefreshContainer>(
        find.byType(ElasticRefreshContainer),
      );
      final refreshing = refresh.controller!.refresh();
      await tester.pump();
      requests.complete();
      await tester.pump(const Duration(seconds: 2));
      await refreshing;
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Saúde da mulher'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'cancelling inline name editing issues no refresh request or toast',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final cache = AccountCache('test.profile.readonly', accountId: 'alice');
      await cache.merge({
        'profile': {'fullName': 'Alice', 'biologicalSex': 'male'},
        'measurements': <String, dynamic>{},
        'cycleSettings': <String, dynamic>{},
      });
      var requests = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((r) async {
          requests++;
          return http.Response('{"code":0,"data":{}}', 200);
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ProfilePage(api: api, cache: cache),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-edit-name')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(requests, 0);
      expect(find.byType(AppNotice), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('inline sex selection updates the profile without an extra GET', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cache = AccountCache(
      'test.profile.sex.reference',
      accountId: 'alice',
    );
    final profile = <String, dynamic>{
      'fullName': 'Alice',
      'biologicalSex': 'male',
    };
    await cache.merge({
      'profile': profile,
      'measurements': <String, dynamic>{},
      'cycleSettings': <String, dynamic>{},
    });
    final methods = <String>[];
    final api = ApiClient(
      baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((r) async {
        methods.add(r.method);
        return http.Response(
          jsonEncode({
            'code': 0,
            'data': {...profile, ...jsonDecode(r.body)},
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ProfilePage(api: api, cache: cache),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sexo biol\u00f3gico'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feminino'));
    await tester.pumpAndSettle();
    expect(find.text('Qual \u00e9 o seu'), findsNothing);
    expect(find.text('Sa\u00fade da mulher'), findsOneWidget);
    expect(methods, ['PATCH']);
    expect(find.byType(AppNotice), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  for (final save in [false, true]) {
    testWidgets(
      'cycle duration edits inline and safely closes wheel (save=$save)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(375, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final cache = AccountCache(
          'test.profile.cycle.$save',
          accountId: 'alice',
        );
        await cache.merge({
          'profile': {'fullName': 'Alice', 'biologicalSex': 'female'},
          'measurements': <String, dynamic>{},
          'cycleSettings': {
            'trackingEnabled': true,
            'reproductiveStage': 'menstruating',
            'typicalCycleDays': 28,
            'typicalPeriodDays': 5,
          },
        });
        var writes = 0;
        final api = ApiClient(
          baseUrl: Uri.parse('https://example.org/api/v1'),
          tokenProvider: () async => 'token',
          client: MockClient((r) async {
            if (r.method == 'PUT') writes++;
            return http.Response(
              jsonEncode({
                'code': 0,
                'data': r.body.isEmpty ? {} : jsonDecode(r.body),
              }),
              200,
            );
          }),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: ProfilePage(api: api, cache: cache),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Duração do ciclo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Duração do ciclo'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        if (save) {
          await tester.drag(
            find.byType(ListWheelScrollView),
            const Offset(0, -32),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Pronto'));
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(writes, save ? 1 : 0);
        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsNothing);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets(
    'drawer-only cache loads cycle details and retries failed settings on reopen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final cache = AccountCache(
        'test.profile.partial-cache',
        accountId: 'alice',
      );
      await cache.merge({
        'profile': {'fullName': 'Alice', 'biologicalSex': 'female'},
      });
      var failCycle = true;
      var cycleReads = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((r) async {
          if (r.url.path.endsWith('/profile')) {
            return http.Response(
              jsonEncode({
                'code': 0,
                'data': {'fullName': 'Alice', 'biologicalSex': 'female'},
              }),
              200,
            );
          }
          if (r.url.path.endsWith('/measurements')) {
            return http.Response(
              jsonEncode({
                'code': 0,
                'data': {
                  'items': [
                    {'weightKg': 62, 'recordedAt': '2026-12-01T00:00:00Z'},
                  ],
                },
              }),
              200,
            );
          }
          cycleReads++;
          if (failCycle) return http.Response('', 503);
          return http.Response(
            jsonEncode({
              'code': 0,
              'data': {
                'trackingEnabled': true,
                'typicalCycleDays': 22,
                'contraceptiveMethod': 'copper_iud',
              },
            }),
            200,
          );
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          home: ProfilePage(api: api, cache: cache),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Saúde da mulher'), findsOneWidget);
      expect(cache.peek?['cycleSettingsLoaded'], isFalse);
      expect(cycleReads, 1);
      await tester.pumpWidget(const SizedBox());
      failCycle = false;
      await tester.pumpWidget(
        MaterialApp(
          home: ProfilePage(api: api, cache: cache),
        ),
      );
      await tester.pumpAndSettle();
      expect(cycleReads, 2);
      expect(find.text('Duração do ciclo'), findsOneWidget);
      expect(find.text('22 dias'), findsOneWidget);
      expect(find.text('DIU de cobre'), findsOneWidget);
      expect(cache.peek?['cycleSettingsLoaded'], isTrue);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'failed measurements preserve the cached weight date and male profiles hide cycle',
    (tester) async {
      final cache = AccountCache(
        'test.profile.measurement-failure',
        accountId: 'bob',
      );
      await cache.merge({
        'profile': {'fullName': 'Bob', 'biologicalSex': 'male'},
        'measurements': {
          'weightKg': 62,
          'weightRecordedAt': '2026-12-01T00:00:00Z',
        },
        'cycleSettings': {'trackingEnabled': true},
      });
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((r) async {
          if (r.url.path.endsWith('/measurements')) {
            return http.Response('', 503);
          }
          return http.Response(
            jsonEncode({
              'code': 0,
              'data': r.url.path.endsWith('/profile')
                  ? {'fullName': 'Bob', 'biologicalSex': 'male'}
                  : {'trackingEnabled': true},
            }),
            200,
          );
        }),
      );
      addTearDown(api.close);
      await tester.pumpWidget(
        MaterialApp(
          home: ProfilePage(api: api, cache: cache),
        ),
      );
      await tester.pumpAndSettle();
      final refresh = tester.widget<ElasticRefreshContainer>(
        find.byType(ElasticRefreshContainer),
      );
      final pending = refresh.controller!.refresh();
      await tester.pumpAndSettle();
      await pending;
      expect(find.text('Saúde da mulher'), findsNothing);
      expect(
        (cache.peek?['measurements'] as Map)['weightRecordedAt'],
        '2026-12-01T00:00:00Z',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'uncached profile waits for complete layout before showing female section',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final cache = AccountCache('test.profile.cold', accountId: 'alice');
      final requests = Completer<void>();
      final api = ApiClient(
        baseUrl: Uri.parse('https://example.org/api/v1'),
        tokenProvider: () async => 'token',
        client: MockClient((r) async {
          await requests.future;
          return http.Response(
            jsonEncode({
              'code': 0,
              'data': r.url.path.endsWith('/profile')
                  ? {'fullName': 'Alice', 'biologicalSex': 'female'}
                  : r.url.path.endsWith('/measurements')
                  ? {'items': []}
                  : {'trackingEnabled': true},
            }),
            200,
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ProfilePage(api: api, cache: cache),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('profile-edit-name')), findsNothing);
      requests.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-edit-name')), findsOneWidget);
      expect(find.text('Saúde da mulher'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
