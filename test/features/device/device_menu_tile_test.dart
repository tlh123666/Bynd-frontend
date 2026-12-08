import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/device/domain/device_models.dart';
import 'package:new_jcvital/features/device/presentation/widgets/device_menu_tile.dart';

DeviceSnapshot _band({required bool connected, int? batteryPercent}) =>
    DeviceSnapshot(
      id: 'demo-7B0082',
      serialNumber: '7B0082 1901',
      batteryPercent: batteryPercent,
      connected: connected,
    );

Future<void> _pump(WidgetTester tester, DeviceSnapshot device) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeviceMenuTile(device: device, onTap: () {}),
        ),
      ),
    );

void main() {
  testWidgets('断开的设备不显示缓存的电量', (tester) async {
    await _pump(tester, _band(connected: false, batteryPercent: 64));

    expect(find.text('64%'), findsNothing);
    expect(find.text('Desconectada'), findsOneWidget);
  });

  testWidgets('已连接的设备仍显示实时电量', (tester) async {
    await _pump(tester, _band(connected: true, batteryPercent: 64));

    expect(find.text('64%'), findsOneWidget);
    expect(find.text('Conectada'), findsOneWidget);
  });

  testWidgets('已连接但电量未知时只显示状态', (tester) async {
    await _pump(tester, _band(connected: true));

    expect(find.textContaining('%'), findsNothing);
    expect(find.text('Conectada'), findsOneWidget);
  });
}
