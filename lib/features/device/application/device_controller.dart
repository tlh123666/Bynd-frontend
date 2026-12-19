import 'dart:math';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../domain/device_gateway.dart';
import '../domain/device_models.dart';
import '../domain/device_repository.dart';

class DeviceController extends ChangeNotifier {
  DeviceController({
    required this.repository,
    required this.gateway,
    required this.isDemo,
  }) : device = isDemo ? DeviceSnapshot.reference() : null;
  final DeviceRepository repository;
  final DeviceGateway gateway;
  final bool isDemo;
  DeviceSnapshot? device;
  bool loading = false;
  bool busy = false;
  bool _syncingHealthHistory = false;
  bool get syncingHealthHistory => _syncingHealthHistory;
  bool initialized = false;
  bool _disposed = false;
  String? error;
  String? operationLabel;
  double? progress;
  int healthHistoryRevision = 0;
  Future<void>? _initialization;
  static final _random = Random.secure();
  String _requestId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${List.generate(12, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  DeviceFailure _failure(Object error) => error is DeviceFailure
      ? error
      : error is ApiException
      ? DeviceFailure(error.message, code: error.code)
      : const DeviceFailure(
          'Não foi possível salvar a alteração. Tente novamente.',
          code: 'storage_error',
        );

  Future<void> initialize() => _initialization ??= refresh();

  Future<void> refresh({bool throwOnFailure = false}) async {
    if (loading || busy) {
      if (throwOnFailure) {
        throw const DeviceFailure('Device refresh is busy', code: 'busy');
      }
      return;
    }
    final previous = device;
    loading = true;
    error = null;
    _emit();
    final localRepository = repository is OfflineDeviceRepository
        ? repository as OfflineDeviceRepository
        : null;
    Future<DeviceSnapshot> readBand(DeviceSnapshot target) async {
      try {
        final live = await gateway.read(target);
        await localRepository?.cacheSnapshot(live);
        return live;
      } on DeviceFailure {
        if (throwOnFailure) rethrow;
        return target.copyWith(connected: false);
      }
    }

    try {
      if (device == null) {
        device = await localRepository?.restoreLocal();
        if (device != null) _emit();
      }
      if (!isDemo && device?.transportId != null) {
        device = await readBand(device!);
        _emit(); // Publish local Bluetooth data before any cloud request.
      }
      final restored = await repository.restore();
      if (restored == null) {
        device = null;
      } else if (isDemo ||
          device?.id != restored.id ||
          device?.connected != true) {
        device = restored;
        if (!isDemo && restored.transportId != null) {
          device = await readBand(restored);
        }
      }
      if (!isDemo && device != null) {
        try {
          await repository.saveTelemetry(device!);
        } on ApiException catch (cause) {
          if (cause.code == 'authentication_required' ||
              cause.statusCode == 403) {
            rethrow;
          }
          // The local reading is valid even while the server is unreachable.
        }
      }
    } catch (cause) {
      error = _failure(cause).message;
      device ??= previous;
      if (throwOnFailure) {
        if (localRepository == null) device = previous;
        rethrow;
      }
    } finally {
      loading = false;
      initialized = true;
      _emit();
    }
  }

  Future<T> syncHealthHistory<T>(
    String label,
    Future<T> Function(DeviceSnapshot device) sync,
  ) => _run(label, () async {
    final current = device;
    if (current == null || !current.connected || current.transportId == null) {
      throw const DeviceFailure(
        'Connect your linked band before syncing',
        code: 'device_not_connected',
      );
    }
    try {
      return await sync(current);
    } finally {
      // A partially completed sync may already have saved records.
      healthHistoryRevision++;
    }
  }, backgroundHistorySync: true);

  Future<T> _run<T>(
    String label,
    Future<T> Function() action, {
    bool backgroundHistorySync = false,
  }) async {
    if (busy || loading) {
      throw const DeviceFailure(
        'Aguarde a operação atual terminar.',
        code: 'busy',
      );
    }
    busy = true;
    _syncingHealthHistory = backgroundHistorySync;
    operationLabel = label;
    error = null;
    progress = null;
    _emit();
    try {
      return await action();
    } catch (cause) {
      if (backgroundHistorySync) rethrow;
      final failure = _failure(cause);
      error = failure.code == 'pair_cancelled' ? null : failure.message;
      throw failure;
    } finally {
      busy = false;
      _syncingHealthHistory = false;
      operationLabel = null;
      progress = null;
      _emit();
    }
  }

  Future<List<DiscoveredBand>> scan() =>
      _run('Procurando pulseiras…', () async {
        final found = await gateway.scan();
        return found
            .where(
              (band) =>
                  band.transportId != device?.transportId ||
                  device?.connected != true,
            )
            .toList();
      });

  Future<void> stopScan() async {
    final driver = gateway;
    if (driver is ManagedDeviceGateway) {
      await (driver as ManagedDeviceGateway).stopScan();
    }
  }

  Future<void> pair(
    DiscoveredBand band, {
    Future<bool> Function()? confirmSkipQuestionnaire,
  }) => _run('Conectando pulseira…', () async {
    final previous = device;
    // Bluetooth connection can outlive the account that started it.
    final revision = AuthSession.instance.revision;
    bool stale() => _disposed || AuthSession.instance.revision != revision;
    const changed = DeviceFailure('Account changed', code: 'account_changed');
    final connected = await gateway.connect(band);
    // CoreBluetooth supplies a local UUID. Match the MAC the band reports to
    // the cloud binding before sending an identifier formatted by this SDK.
    final sameBand =
        previous != null &&
        sameBandIdentity(previous.serialNumber, connected.serialNumber);
    final binding = sameBand
        ? connected.copyWith(serialNumber: previous.serialNumber)
        : connected;
    try {
      if (stale()) throw changed;
      final bound = await repository.bind(
        binding,
        confirmSkipQuestionnaire: confirmSkipQuestionnaire,
        requestId: _requestId(),
        replacingDeviceId: sameBand ? null : previous?.id,
      );
      if (stale()) throw changed;
      device = bound;
    } catch (_) {
      try {
        await gateway.disconnect(connected);
      } catch (_) {}
      if (stale()) throw changed;
      device = previous;
      if (!isDemo && previous != null) {
        device = previous.copyWith(connected: false);
        try {
          device = await gateway.read(previous);
        } catch (_) {
          /* Keep truthful disconnected state. */
        }
      }
      rethrow;
    }
    // A previous physical link can be closed after the account swap commits.
    if (previous != null && previous.transportId != connected.transportId) {
      try {
        await gateway.disconnect(previous);
      } catch (_) {}
    }
    if (stale()) throw changed;
    try {
      await repository.saveTelemetry(device!);
    } catch (_) {
      if (stale()) throw changed;
      throw const DeviceFailure(
        'Pulseira pareada. Não foi possível enviar o estado ao servidor; atualize para tentar novamente.',
        code: 'telemetry_pending',
      );
    }
    if (stale()) throw changed;
  });

  Future<void> unpair() => _run('Despareando pulseira…', () async {
    final current = device;
    if (current == null) return;
    await repository.unbind(current.id);
    device = null;
    try {
      if (current.transportId != null) await gateway.disconnect(current);
    } catch (_) {
      throw const DeviceFailure(
        'Pulseira removida da conta. Desative o Bluetooth para encerrar a conexão deste celular.',
        code: 'disconnect_pending',
      );
    }
  });

  Future<FirmwareRelease?> checkFirmware() =>
      _run('Verificando atualização…', () async {
        final current = device;
        if (current == null) {
          throw const DeviceFailure(
            'Pareie uma pulseira para verificar atualizações.',
          );
        }
        return repository.checkFirmware(current);
      });

  Future<bool> supportsOperation(DeviceOperationType type) async {
    final driver = gateway;
    if (driver is DeviceOperationCapabilities) {
      return (driver as DeviceOperationCapabilities).supportsOperation(type);
    }
    return true;
  }

  Future<void> perform(
    DeviceOperationType type, {
    FirmwareRelease? release,
  }) => _run(
    type == DeviceOperationType.restart
        ? 'Reiniciando pulseira…'
        : type == DeviceOperationType.eraseData
        ? 'Apagando dados da pulseira…'
        : 'Atualizando firmware…',
    () async {
      final before = device;
      if (before == null || !before.connected) {
        throw const DeviceFailure(
          'Conecte a pulseira antes de continuar.',
          code: 'device_disconnected',
        );
      }
      if (!await supportsOperation(type)) {
        throw const DeviceFailure(
          'Esta operação ainda não é compatível com o SDK desta pulseira.',
          code: 'unsupported_operation',
        );
      }
      final current = await gateway.read(before);
      device = current;
      if (!current.connected) {
        throw const DeviceFailure(
          'A pulseira desconectou. Conecte novamente antes de continuar.',
          code: 'device_disconnected',
        );
      }
      await repository.saveTelemetry(current);
      if (type == DeviceOperationType.firmwareUpdate &&
          (release == null ||
              current.batteryPercent == null ||
              current.batteryPercent! < 30)) {
        throw const DeviceFailure(
          'A pulseira precisa de pelo menos 30% de bateria para atualizar.',
          code: 'battery_low',
        );
      }
      final operation = await repository.beginOperation(
        current,
        type,
        _requestId(),
        release: release,
      );
      if (operation.status == 'succeeded') return;
      if (operation.status != 'pending') {
        throw const DeviceFailure(
          'Esta operação já foi encerrada. Atualize a página.',
        );
      }
      try {
        if (type == DeviceOperationType.firmwareUpdate) {
          await gateway.installFirmware(current, release!, (value) {
            progress = value;
            _emit();
          });
        } else {
          await gateway.execute(current, type);
        }
      } catch (cause) {
        try {
          await repository.finishOperation(
            current,
            operation,
            succeeded: false,
            errorCode: _failure(cause).code,
          );
        } catch (_) {}
        rethrow;
      }
      if (release != null) {
        device = current.copyWith(firmwareVersion: release.version);
      }
      if (type == DeviceOperationType.restart && !isDemo) {
        device = device?.copyWith(connected: false);
      }
      try {
        await repository.finishOperation(
          current,
          operation,
          succeeded: true,
          firmwareVersion: release?.version,
        );
        if (device != null) await repository.saveTelemetry(device!);
      } catch (_) {
        throw const DeviceFailure(
          'A pulseira concluiu a operação. O registro no servidor será reenviado ao atualizar.',
          code: 'result_pending',
        );
      }
    },
  );

  @override
  void dispose() {
    _disposed = true;
    final driver = gateway;
    if (driver is ManagedDeviceGateway) {
      unawaited((driver as ManagedDeviceGateway).close());
    }
    repository.close();
    super.dispose();
  }
}
