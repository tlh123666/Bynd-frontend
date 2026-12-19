import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../domain/device_gateway.dart';
import '../domain/device_models.dart';

bool get supportsNativeBand =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

class DemoDeviceGateway implements DeviceGateway {
  @override
  Future<List<DiscoveredBand>> scan() async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return const [
      DiscoveredBand(
        transportId: 'demo-7B0082',
        name: 'BYND ONE · 7B0082',
        rssi: -52,
      ),
      DiscoveredBand(
        transportId: 'demo-5A0047',
        name: 'BYND ONE · 5A0047',
        rssi: -62,
      ),
    ];
  }

  @override
  Future<DeviceSnapshot> connect(DiscoveredBand band) async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    return DeviceSnapshot(
      id: band.transportId,
      serialNumber: '${band.transportId.replaceFirst('demo-', '')} 1901',
      firmwareVersion: '2.4.1',
      hardwareRevision: '1.0',
      batteryPercent: 82,
      rssi: band.rssi,
      connected: true,
      observedAt: DateTime.now(),
      lastSyncedAt: DateTime.now(),
      transportId: band.transportId,
    );
  }

  @override
  Future<void> disconnect(DeviceSnapshot device) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }

  @override
  Future<DeviceSnapshot> read(DeviceSnapshot device) async =>
      device.copyWith(connected: true, observedAt: DateTime.now());
  @override
  Future<void> execute(DeviceSnapshot device, DeviceOperationType type) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }

  @override
  Future<void> installFirmware(
    DeviceSnapshot device,
    FirmwareRelease release,
    void Function(double) onProgress,
  ) async {
    for (var i = 1; i <= 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      onProgress(i / 10);
    }
  }
}

class MethodChannelDeviceGateway
    implements
        DeviceGateway,
        ManagedDeviceGateway,
        ReconnectingDeviceGateway,
        DeviceOperationCapabilities {
  const MethodChannelDeviceGateway({
    this.channel = const MethodChannel('com.bynd/device_management'),
    this.events = const EventChannel('com.bynd/device_management_events'),
  });
  final MethodChannel channel;
  final EventChannel events;

  Future<T?> _call<T>(String method, [Map<String, dynamic>? arguments]) async {
    try {
      return await channel
          .invokeMethod<T>(method, arguments)
          .timeout(
            Duration(
              seconds:
                  method == 'scanDevices' ||
                      method == 'connect' ||
                      method == 'readStatus'
                  ? 120
                  : 30,
            ),
          );
    } on MissingPluginException {
      throw const DeviceFailure(
        'O Bluetooth da pulseira ainda não está disponível nesta versão do app.',
        code: 'unsupported_platform',
      );
    } on TimeoutException {
      throw const DeviceFailure(
        'A pulseira não respondeu. Aproxime-a do celular e tente novamente.',
        code: 'device_timeout',
      );
    } on PlatformException catch (error) {
      throw DeviceFailure(switch (error.code) {
        'permission_denied' =>
          'Permita o acesso ao Bluetooth nas configurações do celular.',
        'bluetooth_off' => 'Ative o Bluetooth para conectar sua pulseira.',
        'device_disconnected' =>
          'A pulseira desconectou. Aproxime-a do celular.',
        'disconnected' => 'A pulseira desconectou. Aproxime-a do celular.',
        'location_disabled' =>
          'Ative a localização do celular para procurar pulseiras nesta versão do Android.',
        'bluetooth_unavailable' =>
          'Este aparelho não tem Bluetooth compatível.',
        'identity_missing' =>
          'A pulseira não informou sua identificação. Aproxime-a e tente novamente.',
        'identity_mismatch' =>
          'Esta pulseira não é a que está vinculada à sua conta. Procure a pulseira correta.',
        'unsupported_device' =>
          'Este dispositivo Bluetooth não é uma pulseira BYND compatível.',
        'unsupported_operation' =>
          'Esta operação ainda não é compatível com o SDK desta pulseira.',
        'connection_timeout' =>
          'A conexão demorou demais. Aproxime a pulseira e tente novamente.',
        'unsupported_platform' =>
          'O Bluetooth da pulseira ainda não está disponível nesta versão do app.',
        _ => 'Não foi possível comunicar com a pulseira. Tente novamente.',
      }, code: error.code);
    }
  }

  @override
  Future<void> stopScan() => _lifecycle('stopScan');

  Future<void> _lifecycle(String method) async {
    // Both native handlers finish synchronously. Do not create a new timeout
    // timer while Flutter is disposing the widget tree / engine.
    try {
      await channel.invokeMethod<void>(method);
    } on MissingPluginException {
      /* Other platforms have no native driver. */
    } on PlatformException {
      /* Native Activity teardown is authoritative. */
    }
  }

  @override
  Future<void> close() async {
    // The native Activity owns the driver. Teardown disconnects only this
    // installation's physical transport, never a cloud binding.
    await _lifecycle('close');
  }

  @override
  Future<bool> supportsOperation(DeviceOperationType type) async {
    try {
      final supported = await _call<Map>('capabilities');
      return supported?[switch (type) {
            DeviceOperationType.restart => 'restart',
            DeviceOperationType.eraseData => 'eraseUnsyncedData',
            DeviceOperationType.firmwareUpdate => 'installFirmware',
          }] ==
          true;
    } on DeviceFailure catch (error) {
      if (error.code == 'unsupported_platform') return false;
      rethrow;
    }
  }

  Map<String, dynamic> _args(DeviceSnapshot device) {
    if (device.transportId == null) {
      throw const DeviceFailure(
        'Encontre sua pulseira novamente para conectar este celular.',
        code: 'transport_missing',
      );
    }
    return {
      'deviceId': device.transportId,
      'serialNumber': device.serialNumber,
    };
  }

  Never _invalidReply() => throw const DeviceFailure(
    'Resposta inválida da pulseira.',
    code: 'invalid_reply',
  );

  // Validate the platform payload before converting it to a cloud snapshot.
  // Never let a native status packet replace ownership or binding fields.
  Map<String, dynamic> _status(Object? value, String transport) {
    if (value is! Map) _invalidReply();
    for (final key in ['deviceId', 'transportId']) {
      if (value[key] != null && value[key] != transport) _invalidReply();
    }
    final result = <String, dynamic>{};
    for (final key in [
      'serialNumber',
      'manufacturer',
      'modelCode',
      'modelName',
      'firmwareVersion',
      'hardwareRevision',
    ]) {
      final entry = value[key];
      if (entry != null && entry is! String) _invalidReply();
      if (entry != null) result[key] = entry;
    }
    for (final key in ['batteryPercent', 'rssi']) {
      final entry = value[key];
      if (entry != null &&
          (entry is! num || !entry.isFinite || entry != entry.truncate())) {
        _invalidReply();
      }
      if (key == 'batteryPercent' &&
          entry != null &&
          (entry < 0 || entry > 100)) {
        _invalidReply();
      }
      if (value.containsKey(key)) result[key] = entry;
    }
    if (value.containsKey('connected')) {
      if (value['connected'] is! bool) _invalidReply();
      result['connected'] = value['connected'];
    }
    return result;
  }

  @override
  Future<List<DiscoveredBand>> scan() async {
    final values = await _call<Object>('scanDevices');
    if (values is! List) _invalidReply();
    return values.map((item) {
      if (item is! Map) _invalidReply();
      final id = item['deviceId'], name = item['name'], rssi = item['rssi'];
      if (id is! String ||
          id.trim().isEmpty ||
          (name != null && name is! String) ||
          rssi is! num ||
          !rssi.isFinite ||
          rssi != rssi.truncate()) {
        _invalidReply();
      }
      return DiscoveredBand(
        transportId: id,
        name: (name as String?)?.trim() ?? '',
        rssi: rssi.toInt(),
      );
    }).toList();
  }

  @override
  Future<DeviceSnapshot> connect(DiscoveredBand band) async {
    final data = _status(
      await _call<Object>('connect', {'deviceId': band.transportId}),
      band.transportId,
    );
    if (data['connected'] == false) {
      throw const DeviceFailure(
        'A pulseira desconectou.',
        code: 'disconnected',
      );
    }
    if ((data['serialNumber'] as String? ?? '').trim().isEmpty) {
      throw const DeviceFailure(
        'Não foi possível confirmar o número de série da pulseira.',
        code: 'identity_missing',
      );
    }
    return DeviceSnapshot.fromJson({
      ...data,
      'deviceId': band.transportId,
      'transportId': band.transportId,
      'connected': true,
      'observedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> disconnect(DeviceSnapshot device) async {
    await _call<void>('disconnect', _args(device));
  }

  @override
  void listenForDisconnect(
    void Function(String)? listener, {
    void Function()? onBluetoothReady,
  }) {
    channel.setMethodCallHandler(
      listener == null
          ? null
          : (call) async {
              if (call.method == 'bandDisconnected' &&
                  call.arguments is String) {
                listener(call.arguments as String);
              } else if (call.method == 'bandBluetoothReady') {
                onBluetoothReady?.call();
              }
            },
    );
  }

  @override
  Future<DeviceSnapshot> reconnect(DeviceSnapshot device) =>
      _read(device, automatic: true);

  @override
  Future<DeviceSnapshot> read(DeviceSnapshot device) => _read(device);

  Future<DeviceSnapshot> _read(
    DeviceSnapshot device, {
    bool automatic = false,
  }) async {
    final args = _args(device);
    final data = _status(
      await _call<Object>('readStatus', {
        ...args,
        if (automatic) 'automatic': true,
      }),
      device.transportId!,
    );
    final actualSerial = data['serialNumber'] as String?;
    if (actualSerial == null ||
        !sameBandIdentity(actualSerial, device.serialNumber)) {
      throw const DeviceFailure(
        'Esta pulseira não é a que está vinculada à sua conta.',
        code: 'identity_mismatch',
      );
    }
    return DeviceSnapshot.fromJson({
      ...device.toJson(),
      ...data,
      'deviceId': device.id,
      'serialNumber': device.serialNumber,
      'observedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> execute(DeviceSnapshot device, DeviceOperationType type) async {
    final method = switch (type) {
      DeviceOperationType.restart => 'restart',
      DeviceOperationType.eraseData => 'eraseUnsyncedData',
      DeviceOperationType.firmwareUpdate => throw ArgumentError.value(
        type,
        'type',
        'Firmware updates require installFirmware and release metadata.',
      ),
    };
    await _call<void>(method, _args(device));
  }

  @override
  Future<void> installFirmware(
    DeviceSnapshot device,
    FirmwareRelease release,
    void Function(double) onProgress,
  ) async {
    if (release.downloadUrl.scheme != 'https' ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(release.sha256) ||
        release.sizeBytes <= 0) {
      throw const DeviceFailure(
        'O pacote de atualização não pôde ser verificado.',
        code: 'invalid_firmware',
      );
    }
    if (!await supportsOperation(DeviceOperationType.firmwareUpdate)) {
      throw const DeviceFailure(
        'Atualização de firmware indisponível.',
        code: 'unsupported_operation',
      );
    }
    StreamSubscription<dynamic>? subscription;
    try {
      subscription = events.receiveBroadcastStream().listen((event) {
        if (event is Map &&
            event['deviceId'] == device.transportId &&
            event['type'] == 'firmwareProgress' &&
            event['progress'] is num &&
            (event['progress'] as num).isFinite) {
          onProgress(((event['progress'] as num).toDouble()).clamp(0, 1));
        }
      }, onError: (_) {});
      // The native SDK must verify SHA-256, model compatibility and its signed package.
      await channel
          .invokeMethod<void>('installFirmware', {
            ..._args(device),
            'release': release.toJson(),
          })
          .timeout(const Duration(minutes: 10));
      onProgress(1);
    } on MissingPluginException {
      throw const DeviceFailure(
        'Atualização de firmware indisponível nesta plataforma.',
        code: 'unsupported_platform',
      );
    } on TimeoutException {
      throw const DeviceFailure(
        'A atualização não foi confirmada pela pulseira. Verifique a conexão.',
        code: 'device_timeout',
      );
    } on PlatformException {
      throw const DeviceFailure(
        'A atualização foi interrompida. Mantenha a pulseira por perto e tente novamente.',
        code: 'firmware_failed',
      );
    } finally {
      await subscription?.cancel();
    }
  }
}
