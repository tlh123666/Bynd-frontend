import 'dart:math';
import 'dart:async';
import 'package:flutter/widgets.dart';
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

  Future<void> initialize() => _initialization ??= _initialize();

  Timer? _retry;
  AppLifecycleListener? _lifecycle;
  int _attempt = 0;
  int _linkRevision = 0;
  String? _bindingTransport;
  bool _bindingLost = false;
  final int _ownerRevision = AuthSession.instance.revision;
  bool get _activeOwner =>
      !_disposed && (isDemo || _ownerRevision == AuthSession.instance.revision);

  void _requireOwner() {
    if (!_activeOwner) {
      throw const DeviceFailure('Account changed', code: 'account_changed');
    }
  }

  bool _reconnectBlocked = false;
  bool _permissionBlocked = false;

  void _cancelReconnect({bool blocked = false}) {
    _retry?.cancel();
    _retry = null;
    _attempt = 0;
    _reconnectBlocked = blocked;
    _permissionBlocked = false;
  }

  static const _delays = [2, 5, 15];

  Future<void> _initialize() async {
    final driver = gateway;
    if (!isDemo && driver is ReconnectingDeviceGateway) {
      (driver as ReconnectingDeviceGateway).listenForDisconnect(
        (id) {
          if (_disposed || _ownerRevision != AuthSession.instance.revision) {
            return;
          }
          if (id == _bindingTransport) _bindingLost = true;
          if (device?.transportId != id) return;
          _linkRevision++;
          device = device!.copyWith(connected: false);
          _emit();
          _scheduleReconnect();
        },
        onBluetoothReady: () {
          if (_disposed || _ownerRevision != AuthSession.instance.revision) {
            return;
          }
          // A power transition may lift a permission block, never an identity block.
          if (_permissionBlocked) _cancelReconnect();
          _attempt = 0;
          _scheduleReconnect();
        },
      );
      _lifecycle = AppLifecycleListener(
        onResume: () {
          _attempt = 0;
          _scheduleReconnect();
        },
      );
    }
    await refresh();
  }

  void _scheduleReconnect() {
    final target = device;
    if (_disposed ||
        _lifecycle == null ||
        _ownerRevision != AuthSession.instance.revision ||
        _reconnectBlocked ||
        target == null ||
        target.connected ||
        target.transportId == null ||
        _retry != null ||
        _attempt >= _delays.length) {
      return;
    }
    final revision = AuthSession.instance.revision;
    bool valid() =>
        !_disposed &&
        revision == AuthSession.instance.revision &&
        device?.id == target.id &&
        device?.transportId == target.transportId &&
        device?.connected == false;
    _retry = Timer(Duration(seconds: _delays[_attempt]), () async {
      _retry = null;
      if (!valid()) return;
      final state = WidgetsBinding.instance.lifecycleState;
      if (state != null && state != AppLifecycleState.resumed) return;
      if (loading || busy) {
        _scheduleReconnect();
        return;
      }
      final link = _linkRevision;
      loading = true;
      _attempt++;
      _emit();
      try {
        final live = await (gateway as ReconnectingDeviceGateway).reconnect(
          target,
        );
        if (!valid() || link != _linkRevision) return;
        if (!sameBandIdentity(target.serialNumber, live.serialNumber)) {
          _cancelReconnect(blocked: true);
          return;
        }
        if (!live.connected) {
          _scheduleReconnect();
          return;
        }
        device = live;
        _attempt = 0;
      } on DeviceFailure catch (e) {
        if (valid() &&
            (e.code == 'identity_mismatch' || e.code == 'permission_denied')) {
          _cancelReconnect(blocked: true);
          _permissionBlocked = e.code == 'permission_denied';
        } else if (valid() &&
            const {
              'busy',
              'connection_timeout',
              'connection_failed',
              'disconnected',
              'device_disconnected',
              'device_timeout',
              'bluetooth_off',
              'service_discovery_failed',
              'characteristic_discovery_failed',
              'notification_failed',
              'identity_missing',
            }.contains(e.code)) {
          _scheduleReconnect();
        }
      } finally {
        loading = false;
        _emit();
      }
    });
  }

  Future<void> refresh({bool throwOnFailure = false}) async {
    if (!_activeOwner) {
      if (throwOnFailure) _requireOwner();
      return;
    }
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
        _requireOwner();
        final link = _linkRevision;
        final live = await gateway.read(target);
        _requireOwner();
        if (link != _linkRevision) {
          return target.copyWith(connected: false);
        }
        await localRepository?.cacheSnapshot(live);
        _requireOwner();
        return link == _linkRevision ? live : live.copyWith(connected: false);
      } on DeviceFailure catch (failure) {
        _requireOwner();
        if (failure.code == 'busy' && target.connected) return target;
        if (failure.code == 'identity_mismatch' ||
            failure.code == 'permission_denied') {
          _cancelReconnect(blocked: true);
          _permissionBlocked = failure.code == 'permission_denied';
        }
        if (throwOnFailure) rethrow;
        return target.copyWith(connected: false);
      }
    }

    try {
      if (device == null) {
        final local = await localRepository?.restoreLocal();
        _requireOwner();
        device = local;
        if (device != null) _emit();
      }
      final localTarget = device;
      if (!isDemo && device?.transportId != null) {
        device = await readBand(device!);
        _emit(); // Publish local Bluetooth data before any cloud request.
      }
      _requireOwner();
      final restored = await repository.restore();
      // Restoring a binding can finish after sign-out or disposal. Do not
      // reopen the old peripheral on the shared native driver.
      _requireOwner();
      if (restored == null) {
        device = null;
      } else if (isDemo) {
        device = restored;
      } else if (restored.transportId == null) {
        device = restored.copyWith(connected: false);
      } else if (localTarget?.id != restored.id ||
          localTarget?.bindingId != restored.bindingId ||
          localTarget?.boundAt != restored.boundAt ||
          localTarget?.transportId != restored.transportId ||
          !sameBandIdentity(localTarget!.serialNumber, restored.serialNumber)) {
        device = restored.copyWith(connected: false);
        device = await readBand(device!);
      }
      // For the same binding, the live BLE result (including a disconnect)
      // takes precedence over a cached or remote connection flag.
      if (!isDemo && device != null) {
        try {
          _requireOwner();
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
      if (!_activeOwner) {
        if (throwOnFailure) _requireOwner();
        return;
      }
      error = _failure(cause).message;
      device ??= previous;
      if (throwOnFailure) {
        if (localRepository == null) device = previous;
        rethrow;
      }
    } finally {
      loading = false;
      initialized = true;
      if (device?.connected == true) _cancelReconnect();
      _scheduleReconnect();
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
    _requireOwner();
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
    late final DeviceSnapshot connected;
    try {
      connected = await gateway.connect(band);
    } catch (_) {
      // A single-GATT driver may already have closed the previous link.
      if (!stale() && !isDemo && previous != null) {
        device = previous.copyWith(connected: false);
      }
      rethrow;
    }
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
      _bindingTransport = connected.transportId;
      _bindingLost = false;
      final bound = await repository.bind(
        binding,
        confirmSkipQuestionnaire: confirmSkipQuestionnaire,
        requestId: _requestId(),
        replacingDeviceId: sameBand ? null : previous?.id,
      );
      if (stale()) throw changed;
      device = _bindingLost ? bound.copyWith(connected: false) : bound;
      _cancelReconnect();
      if (_bindingLost) _scheduleReconnect();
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
    } finally {
      _bindingTransport = null;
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
    _cancelReconnect();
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
      _requireOwner();
      final current = await gateway.read(before);
      _requireOwner();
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
      _requireOwner();
      final operation = await repository.beginOperation(
        current,
        type,
        _requestId(),
        release: release,
      );
      _requireOwner();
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
    _retry?.cancel();
    if (_lifecycle != null) {
      (gateway as ReconnectingDeviceGateway).listenForDisconnect(null);
      _lifecycle!.dispose();
    }
    final driver = gateway;
    if (driver is ManagedDeviceGateway) {
      unawaited((driver as ManagedDeviceGateway).close());
    }
    repository.close();
    super.dispose();
  }
}
