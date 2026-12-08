import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/core/config/app_config.dart';
import 'package:new_jcvital/features/device/application/device_controller.dart';
import 'package:new_jcvital/features/device/application/device_scope.dart';
import 'package:new_jcvital/features/device/presentation/pages/device_firmware_page.dart';
import 'package:new_jcvital/features/profile/account_settings_page.dart';
import 'package:new_jcvital/features/sleep/data/demo_sleep_repository.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../device/device_test_support.dart';

void main() {
  testWidgets('a saved bedtime reminder can be disabled from settings', (
    tester,
  ) async {
    final previous = AppConfig.current;
    addTearDown(() => AppConfig.configure(previous));
    AppConfig.configure(
      AppConfig.resolve(defines: const {'MAPA_USE_DEMO_DATA': 'true'}),
    );
    SharedPreferences.setMockInitialValues({
      'bynd.sleep.demo.plans': jsonEncode([
        {
          'id': 'saved-plan',
          'bedtimeHour': 23,
          'bedtimeMinute': 0,
          'remindBeforeMinutes': 60,
          'week': 127,
          'timezone': 'UTC',
          'enabled': true,
        },
      ]),
    });
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('pt', 'BR'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AccountSettingsPage(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'desacelerar');
    await tester.pumpAndSettle();
    final control = find.byType(Switch);
    expect(tester.widget<Switch>(control).value, true);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(control).value, false);
    final saved = (await DemoSleepRepository().plans()).single;
    expect(saved['id'], 'saved-plan');
    expect(saved['enabled'], false);
    expect(saved['remindBeforeMinutes'], 60);
  });

  testWidgets('settings shows bound hardware and routes search results', (
    tester,
  ) async {
    final gateway = TestDeviceGateway();
    final controller = DeviceController(
      repository: TestDeviceRepository(testDeviceStore()),
      gateway: gateway,
      isDemo: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final device = controller.device!;
    await tester.pumpWidget(
      DeviceScope(
        controller: controller,
        child: const MaterialApp(
          locale: Locale('pt', 'BR'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AccountSettingsPage(),
        ),
      ),
    );
    expect(find.text(device.firmwareVersion), findsOneWidget);
    expect(find.text(device.serialNumber), findsOneWidget);

    final search = find.byType(TextField);
    await tester.enterText(search, 'reiniciar');
    await tester.pumpAndSettle();
    expect(find.text('Número de série'), findsNothing);
    await tester.tap(find.text('Reiniciar a pulseira'));
    await tester.pumpAndSettle();
    expect(find.text('Reiniciar a pulseira?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(gateway.commands, 0);

    await tester.enterText(search, 'atualizar');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atualizar a pulseira'));
    await tester.pumpAndSettle();
    expect(find.byType(DeviceFirmwarePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
