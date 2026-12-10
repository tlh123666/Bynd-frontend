import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/core/storage/account_cache.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/design_system/components/app_reference_background.dart';
import 'package:new_jcvital/features/profile/profile_page.dart';
import 'package:new_jcvital/features/profile/profile_edit_widgets.dart';
import 'package:new_jcvital/features/profile/profile_summary_drawer.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';

const profile = {
  'fullName': 'Clara Nunes',
  'birthDate': '1992-04-17',
  'biologicalSex': 'female',
  'createdAt': '2024-10-01T00:00:00Z',
};
const cycle = {
  'trackingEnabled': true,
  'reproductiveStage': 'menstruating',
  'typicalCycleDays': 28,
  'typicalPeriodDays': 5,
  'contraceptiveMethod': 'none',
  'temperatureTracking': true,
  'fertilePredictionEnabled': false,
  'periodReminderEnabled': true,
  'periodReminderDays': 2,
};
http.Response ok(Object data) => http.Response(
  jsonEncode({'code': 200, 'data': data}),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
ApiClient api(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(
      baseUrl: Uri.parse('https://profile.test'),
      tokenProvider: () async => 'token',
      client: MockClient(handler),
    );
Widget app(Widget child, {double scale = 1}) => MaterialApp(
  theme: AppTheme.dark,
  locale: const Locale('pt', 'BR'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: child,
);
Future<AccountCache> cache(String name) async {
  final cache = AccountCache(name, accountId: 'clara');
  await cache.merge({
    'profile': profile,
    'measurements': {'heightCm': 168, 'weightKg': 62},
    'cycleSettings': cycle,
  });
  return cache;
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!Directory('../_scratch').existsSync()) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '../_scratch/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  setUpAll(() async {
    await (FontLoader(
      'Urbanist',
    )..addFont(rootBundle.load('assets/fonts/Urbanist.ttf'))).load();
  });
  testWidgets(
    'new profile edits the name in a sheet and refreshes its cache without navigating',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final stored = await cache('test.new-profile-name');
      final requests = <http.Request>[];
      final client = api((request) async {
        requests.add(request);
        return ok({
          ...profile,
          ...jsonDecode(request.body) as Map<String, dynamic>,
        });
      });
      addTearDown(client.close);
      await tester.pumpWidget(app(ProfilePage(api: client, cache: stored)));
      await tester.pumpAndSettle();
      expect(find.text('Seu perfil'), findsOneWidget);
      expect(find.text('Nome e foto'), findsNothing);
      await tester.tap(find.byKey(const Key('profile-edit-name')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileEditPage), findsNothing);
      expect(find.byType(ProfileNameEditor), findsNothing);
      await tester.enterText(
        find.byKey(const Key('profile-name-input')),
        'Clara Souza',
      );
      await tester.tap(find.byKey(const Key('profile-inline-save')));
      await tester.pumpAndSettle();
      expect(find.text('Clara Souza'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(requests.map((r) => r.method), ['PATCH']);
      expect(stored.peek!['profile']['fullName'], 'Clara Souza');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('name save failures retain the draft for retry', (tester) async {
    var attempts = 0;
    final stored = await cache('test.new-profile-name-retry');
    final client = api((request) async {
      attempts++;
      return attempts == 1
          ? http.Response('{}', 503)
          : ok({...profile, 'fullName': 'Clara Souza'});
    });
    addTearDown(client.close);
    await tester.pumpWidget(app(ProfilePage(api: client, cache: stored)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-edit-name')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profile-name-input')),
      'Clara Souza',
    );
    await tester.tap(find.byKey(const Key('profile-inline-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-name-input')), findsOneWidget);
    expect(find.byType(AppNotice), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile-inline-save')));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(TextField), findsNothing);
  });
  testWidgets('inline method preserves the other cycle settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic>? saved;
    final stored = await cache('test.new-profile-method');
    final client = api((request) async {
      saved = jsonDecode(request.body) as Map<String, dynamic>;
      return ok(saved!);
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('capture'),
        child: app(ProfilePage(api: client, cache: stored)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Método'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Método'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-choice-group-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('profile-choice-group-3')),
      findsOneWidget,
    );
    await capture(tester, 'profile-method-grouped');
    await tester.ensureVisible(find.text('Minipílula'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Minipílula'));
    await tester.pumpAndSettle();
    expect(saved!['contraceptiveMethod'], 'mini_pill');
    expect(saved!['trackingEnabled'], isTrue);
    expect(saved!['temperatureTracking'], isTrue);
    expect(saved!['typicalCycleDays'], 28);
    expect(saved!['fertilePredictionEnabled'], isFalse);
    expect(find.text('Minipílula'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'right summary opens the profile only after its header is tapped',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final stored = await cache('test.new-profile-drawer');
      final summaryCache = AccountCache(
        'test.new-profile-summary',
        accountId: 'clara',
      );
      final client = api(
        (request) async => ok(
          request.url.path.endsWith('/summary')
              ? {
                  'daysBynd': 428,
                  'workouts': 37,
                  'distanceMeters': 128000,
                  'sleepMinutes': 45840,
                  'activeCalories': 24860,
                  'records': [
                    {
                      'key': 'sleep',
                      'value': 534,
                      'unit': 'min',
                      'date': '2026-12-01',
                    },
                    {
                      'key': 'hrv',
                      'value': 86,
                      'unit': 'ms',
                      'date': '2026-12-02',
                    },
                    {
                      'key': 'rhr',
                      'value': 48,
                      'unit': 'bpm',
                      'date': '2026-12-03',
                    },
                  ],
                }
              : profile,
        ),
      );
      addTearDown(client.close);
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => Scaffold(
              body: RepaintBoundary(
                key: const Key('capture'),
                child: Stack(
                  children: [
                    const AppReferenceBackground(
                      child: Center(child: Text('Hoje')),
                    ),
                    ProfileSummaryDrawer(
                      visible: true,
                      api: client,
                      profileCache: stored,
                      summaryCache: summaryCache,
                      onClose: () {},
                      onProfile: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProfilePage(api: client, cache: stored),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('SEU RESUMO'), findsOneWidget);
      expect(find.text('SEUS RECORDES'), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);
      expect(find.textContaining('428'), findsOneWidget);
      await capture(tester, 'profile-new-drawer');
      await tester.tap(find.byKey(const Key('profile-summary-open-profile')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('Seu perfil'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'cached summary stays visible offline and name sheet fits with keyboard',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final stored = await cache('test.profile.offline.drawer');
      final summaryCache = AccountCache(
        'test.profile.offline.summary',
        accountId: 'clara',
      );
      await summaryCache.merge({
        'summary': {'daysBynd': 428, 'workouts': 37},
      });
      final client = api((_) async => http.Response('', 503));
      addTearDown(client.close);
      await tester.pumpWidget(
        app(
          Scaffold(
            body: Stack(
              children: [
                ProfileSummaryDrawer(
                  visible: true,
                  api: client,
                  profileCache: stored,
                  summaryCache: summaryCache,
                  onClose: () {},
                  onProfile: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Clara Nunes'), findsOneWidget);
      expect(find.textContaining('428'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        app(ProfilePage(api: client, cache: stored), scale: 1.4),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-edit-name')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-name-input')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('new profile layout fits and renders the reference hierarchy', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final stored = await cache('test.new-profile-layout');
    final client = api((_) async => ok({}));
    addTearDown(client.close);
    await tester.pumpWidget(
      app(
        RepaintBoundary(
          key: const Key('capture'),
          child: ProfilePage(api: client, cache: stored),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nascimento'), findsOneWidget);
    expect(find.text('Duração do ciclo'), findsOneWidget);
    expect(find.text('Método'), findsOneWidget);
    await capture(tester, 'profile-new-page');
    expect(tester.takeException(), isNull);
  });
}
