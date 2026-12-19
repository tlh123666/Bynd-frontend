import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:new_jcvital/features/device/presentation/pages/band_settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_session.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/device/data/band_settings.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import '../../support/auth_fakes.dart' show MemoryAccessStorage;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const pressure = {'sys': 120, 'dia': 80};
  const reply = {'minDia': 70, 'maxDia': 90, 'minSys': 110, 'maxSys': 130};
  var actions = <String>[];
  late AuthSession session;
  late BandSettings settings;
  setUp(() async {
    session = AuthSession(storage: MemoryAccessStorage());
    await session.setAccessToken('token');
    actions = [];
    final client = ApiClient(
      baseUrl: Uri.parse('https://example.test/api/v1'),
      tokenProvider: () async => session.accessToken,
      client: MockClient((r) async {
        final body = jsonDecode(r.body);
        expect(body['bindingId'], 'binding');
        expect(body['deviceId'], 'cloud');
        actions.add(body['action']);
        if (body['action'] == 'confirm') expect(body['revision'], 'v1');
        return http.Response(
          jsonEncode({
            'code': 200,
            'data': {'revision': 'v1', 'verifiedAt': '2026-01-01T00:00:00Z'},
          }),
          200,
        );
      }),
    );
    addTearDown(client.close);
    settings = BandSettings(
      const DeviceSnapshot(
        id: 'cloud',
        serialNumber: 'serial',
        bindingId: 'binding',
        transportId: 'ble',
      ),
      client,
      session,
    );
  });
  tearDown(
    () => messenger.setMockMethodCallHandler(BandSettings.channel, null),
  );
  test(
    'server confirmation follows identity-scoped hardware readback',
    () async {
      messenger.setMockMethodCallHandler(BandSettings.channel, (call) async {
        expect(call.method, 'bandSetting');
        expect(call.arguments['deviceId'], 'ble');
        expect(call.arguments['serialNumber'], 'serial');
        actions.add(call.arguments['values'] == null ? 'read' : 'write');
        return reply;
      });
      expect(await settings.apply('pressure', pressure), DateTime.utc(2026));
      expect((await settings.calibration())?.revision, 'v1');
      expect(actions, ['prepare', 'write', 'confirm', 'read', 'check']);
    },
  );
  test('a single wrong calibration endpoint suppresses confirmation', () async {
    messenger.setMockMethodCallHandler(
      BandSettings.channel,
      (call) async => {...reply, 'maxDia': 91},
    );
    await expectLater(
      settings.apply('pressure', pressure),
      throwsFormatException,
    );
    expect(await settings.calibration(), isNull);
    expect(actions, ['prepare']);
  });
  test(
    'account switch while waiting for BLE invalidates confirmation',
    () async {
      messenger.setMockMethodCallHandler(BandSettings.channel, (call) async {
        await session.setAccessToken('other');
        return reply;
      });
      await expectLater(
        settings.apply('pressure', pressure),
        throwsA(isA<ApiException>()),
      );
      expect(actions, ['prepare']);
    },
  );
  test('all-day interval and profile require matching settings', () {
    const v = {'mode': 2, 'interval': 15};
    expect(BandSettings.matches('auto3', v, {...v, 'allDay': 0}), isFalse);
    expect(BandSettings.matches('auto3', v, {...v, 'allDay': 1}), isTrue);
    expect(
      BandSettings.matches('profile', {'stride': 71}, {'stride': 72}),
      isFalse,
    );
  });

  testWidgets(
    'custom schedule requires explicit replacement and confirmation',
    (tester) async {
      var calls = 0;
      messenger.setMockMethodCallHandler(BandSettings.channel, (call) async {
        calls++;
        expect(call.arguments['values'], isNull);
        return {'mode': 2, 'interval': 10, 'allDay': 0};
      });
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BandSettingsPage(settings.device),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('10 min · Custom'), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNothing);
      await tester.tap(find.text('Set up all-day monitoring…'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply and verify').first);
      await tester.pumpAndSettle();
      expect(find.text('Replace current schedule?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(actions, isEmpty);
      expect(calls, 1);
    },
  );

  for (final locale in const [Locale('zh'), Locale('en'), Locale('pt', 'BR')]) {
    testWidgets('compact setup reads the band without writes in $locale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(340, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      messenger.setMockMethodCallHandler(BandSettings.channel, (call) async {
        calls++;
        expect(call.arguments['values'], isNull);
        return {'mode': 2, 'interval': 15, 'allDay': 1};
      });
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BandSettingsPage(settings.device),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.byType(SwitchListTile), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(actions, isEmpty);
    });
  }
}
