import 'dart:convert';

import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/account_cache.dart';
import '../domain/device_models.dart';
import '../domain/device_repository.dart';
import 'device_store.dart';

class RemoteDeviceRepository
    implements DeviceRepository, OfflineDeviceRepository {
  RemoteDeviceRepository(this.api, this.store, {String? cacheAccountId})
    : _scope = AccountCache(
        'device',
        accountId: cacheAccountId,
        backend: api.baseUrl.toString(),
      ).key;
  final String? _scope;
  final int _ownerRevision = AuthSession.instance.revision;

  Future<String> _ownerToken() async {
    final token = await api.tokenProvider();
    if (_ownerRevision != AuthSession.instance.revision) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Sign in required',
        code: 'authentication_required',
      );
    }
    return token;
  }

  final ApiClient api;
  final DeviceStore store;
  String get _transportKey =>
      _scope == null ? 'bynd.device.transport.v1' : '$_scope.transport';
  String get _outboxKey =>
      _scope == null ? 'bynd.device.receipts.v1' : '$_scope.receipts';
  String get _snapshotKey => '${_scope ?? 'bynd.device'}.snapshot.v1';
  DeviceSnapshot? _local;

  @override
  Future<DeviceSnapshot?> restoreLocal() async {
    if (_scope == null) return null;
    if (_local != null) return _local;
    try {
      final raw = await store.read(_snapshotKey);
      if (raw == null || raw.isEmpty) return null;
      return _local = DeviceSnapshot.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      ).copyWith(connected: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheSnapshot(DeviceSnapshot snapshot) async {
    if (_scope == null) return;
    final cached = snapshot.copyWith(connected: false);
    _local = cached;
    try {
      await store.write(_snapshotKey, jsonEncode(cached.toJson()));
    } catch (_) {
      /* Keep the current BLE reading in memory. */
    }
  }

  @override
  Future<DeviceSnapshot?> restore() async {
    try {
      return await _restoreOnline();
    } on ApiException catch (error) {
      if (error.code == 'account_changed' ||
          error.code == 'authentication_required') {
        rethrow;
      }
      if (error.statusCode == null || (error.statusCode ?? 0) >= 500) {
        final cached = await restoreLocal();
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  final Map<String, Map<String, dynamic>> _receipts = {};

  Future<DeviceSnapshot?> _restoreOnline() async {
    final token = await _ownerToken();
    final storedReceipts = await store.read(_outboxKey);
    if (storedReceipts != null) {
      for (final entry in (jsonDecode(storedReceipts) as Map).entries) {
        _receipts[entry.key as String] = (entry.value as Map)
            .cast<String, dynamic>();
      }
    }
    // An acknowledgement is retried, never the physical command itself.
    for (final entry in _receipts.entries.toList()) {
      try {
        await api.request(
          'PATCH',
          entry.key,
          expectedAccessToken: token,
          body: entry.value,
        );
        _receipts.remove(entry.key);
      } on ApiException catch (error) {
        if (error.code == 'account_changed' ||
            error.code == 'authentication_required') {
          rethrow;
        }
        if (error.code == 'http_404' || error.code == 'http_409') {
          _receipts.remove(entry.key);
        }
      }
    }
    await _saveReceipts();
    final list = await api.request(
      'GET',
      '/me/devices',
      expectedAccessToken: token,
    );
    final devices = (list['items'] as List).cast<Map<String, dynamic>>();
    if (devices.isEmpty) {
      _local = null;
      await store.write(_snapshotKey, '');
      return null;
    }
    final primary = devices.firstWhere(
      (d) => d['isPrimary'] == true,
      orElse: () => devices.first,
    );
    final data = await api.request(
      'GET',
      '/me/devices/${primary['deviceId']}/management',
      expectedAccessToken: token,
    );
    final device = (data['device'] as Map).cast<String, dynamic>();
    final telemetry =
        (data['telemetry'] as Map?)?.cast<String, dynamic>() ?? {};
    final transports =
        jsonDecode(await store.read(_transportKey) ?? '{}') as Map;
    final snapshot = DeviceSnapshot.fromJson({
      ...device,
      ...telemetry,
      'connected': false,
      'transportId': transports[device['deviceId']],
    });
    await cacheSnapshot(snapshot);
    return snapshot;
  }

  @override
  Future<DeviceSnapshot> bind(
    DeviceSnapshot connected, {
    required String requestId,
    String? replacingDeviceId,
    Future<bool> Function()? confirmSkipQuestionnaire,
  }) async {
    final token = await _ownerToken();
    Future<Map<String, dynamic>> postBinding() => api.request(
      'POST',
      '/me/devices/bind',
      expectedAccessToken: token,
      body: {
        'serialNumber': connected.serialNumber,
        'manufacturer': connected.manufacturer,
        'modelCode': connected.modelCode,
        'modelName': connected.modelName,
        'firmwareVersion': connected.firmwareVersion,
        'hardwareRevision': connected.hardwareRevision,
        'clientRequestId': requestId,
        'setAsPrimary': true,
        'replaceDeviceId': ?replacingDeviceId,
      },
    );
    Future<Map<String, dynamic>> submit() async {
      // A timeout can occur after the binding transaction commits. Replay
      // once with the original idempotency key and the original account.
      for (var attempt = 0; ; attempt++) {
        try {
          final response = await postBinding();
          final id = response['deviceId'];
          if (id is! String || id.trim().isEmpty) {
            throw const ApiException(
              'Missing bound device',
              code: 'invalid_response',
            );
          }
          final serial = response['serialNumber'];
          if (serial != null &&
              (serial is! String ||
                  !sameBandIdentity(serial, connected.serialNumber))) {
            throw const ApiException(
              'Unexpected bound device',
              code: 'identity_mismatch',
            );
          }
          return response;
        } on ApiException catch (error) {
          final transient =
              const {
                'request_timeout',
                'network_error',
                'invalid_response',
              }.contains(error.code) ||
              const {502, 503, 504}.contains(error.statusCode);
          final delay = error.retryAfter ?? const Duration(milliseconds: 500);
          if (!transient ||
              attempt != 0 ||
              delay > const Duration(seconds: 10)) {
            rethrow;
          }
          await Future<void>.delayed(delay);
          if (await _ownerToken() != token) {
            throw const ApiException(
              'Account changed',
              code: 'account_changed',
            );
          }
        }
      }
    }

    late final Map<String, dynamic> data;
    try {
      data = await submit();
    } on ApiException catch (error) {
      // Older servers share the validation code across multiple bind errors.
      // Confirm the questionnaire state before offering any account change.
      if (error.statusCode != 400 ||
          error.serverCode != 100002 ||
          confirmSkipQuestionnaire == null) {
        rethrow;
      }
      final overview = await api.request(
        'GET',
        ApiEndpoints.bodyGuide,
        expectedAccessToken: token,
      );
      final questionnaire = overview['questionnaire'];
      if (questionnaire is! Map || questionnaire['status'] != 'not_started') {
        rethrow;
      }
      if (!await confirmSkipQuestionnaire()) {
        throw const DeviceFailure('Pairing cancelled', code: 'pair_cancelled');
      }
      final profile = await api.request(
        'POST',
        ApiEndpoints.bodyGuideQuestionnaireSkip,
        expectedAccessToken: token,
      );
      if (profile['status'] != 'skipped' && profile['status'] != 'completed') {
        rethrow;
      }
      data = await submit();
    }
    // Retain the server's spelling for legacy devices and pending uploads.
    final serial = data['serialNumber'];
    final result = connected.copyWith(
      id: data['deviceId'] as String,
      bindingId: data['bindingId'] as String?,
      boundAt: DateTime.tryParse(data['boundAt'] as String? ?? '')?.toUtc(),
      serialNumber:
          serial is String && sameBandIdentity(connected.serialNumber, serial)
          ? serial
          : connected.serialNumber,
    );
    // Cloud ownership has committed. A cache failure must not undo that fact.
    try {
      final transports =
          jsonDecode(await store.read(_transportKey) ?? '{}') as Map;
      if (replacingDeviceId != null) transports.remove(replacingDeviceId);
      transports[result.id] = connected.transportId;
      await store.write(_transportKey, jsonEncode(transports));
    } catch (_) {
      /* Re-pairing can recover the local transport address. */
    }
    await cacheSnapshot(result);
    return result;
  }

  @override
  Future<void> unbind(String deviceId) async {
    await api.request(
      'DELETE',
      '/me/devices/$deviceId',
      expectedAccessToken: await _ownerToken(),
    );
    // Unbinding can run before restoreLocal has loaded the persisted snapshot.
    if (_local == null || _local?.id == deviceId) {
      _local = null;
      try {
        await store.write(_snapshotKey, '');
      } catch (_) {
        // The controller must still disconnect after a successful server unlink.
      }
    }
    final prefix = '/me/devices/$deviceId/operations/';
    _receipts.removeWhere((path, _) => path.startsWith(prefix));
    try {
      final pending = jsonDecode(await store.read(_outboxKey) ?? '{}') as Map;
      pending.removeWhere((path, _) => path.toString().startsWith(prefix));
      await store.write(_outboxKey, jsonEncode(pending));
    } catch (_) {
      // Stale receipts also fail the server binding check.
    }
    try {
      final transports =
          jsonDecode(await store.read(_transportKey) ?? '{}') as Map;
      transports.remove(deviceId);
      await store.write(_transportKey, jsonEncode(transports));
    } catch (_) {
      /* The server remains the ownership authority. */
    }
  }

  @override
  Future<void> saveTelemetry(DeviceSnapshot snapshot) async {
    final token = await _ownerToken();
    await cacheSnapshot(snapshot);
    await api.request(
      'PUT',
      '/me/devices/${snapshot.id}/telemetry',
      expectedAccessToken: token,
      body: {
        'observedAt': (snapshot.observedAt ?? DateTime.now())
            .toUtc()
            .toIso8601String(),
        'connected': snapshot.connected,
        'batteryPercent': snapshot.batteryPercent,
        'rssi': snapshot.rssi,
        'firmwareVersion': snapshot.firmwareVersion,
        'lastSyncedAt': snapshot.lastSyncedAt?.toUtc().toIso8601String(),
      },
    );
  }

  @override
  Future<FirmwareRelease?> checkFirmware(DeviceSnapshot snapshot) async {
    final data = await api.request(
      'GET',
      '/me/devices/${snapshot.id}/firmware',
      expectedAccessToken: await _ownerToken(),
    );
    return data['updateAvailable'] == true
        ? FirmwareRelease.fromJson(
            (data['release'] as Map).cast<String, dynamic>(),
          )
        : null;
  }

  @override
  Future<DeviceOperation> beginOperation(
    DeviceSnapshot device,
    DeviceOperationType type,
    String requestId, {
    FirmwareRelease? release,
  }) async {
    final data = await api.request(
      'POST',
      '/me/devices/${device.id}/operations',
      expectedAccessToken: await _ownerToken(),
      body: {
        'type': type.apiValue,
        'clientRequestId': requestId,
        if (release != null) 'firmwareReleaseId': release.id,
      },
    );
    return DeviceOperation(
      id: data['id'] as String,
      type: type,
      status: data['status'] as String,
    );
  }

  Future<void> _saveReceipts() async {
    try {
      await store.write(_outboxKey, jsonEncode(_receipts));
    } catch (_) {
      /* HTTP is still attempted. */
    }
  }

  @override
  Future<void> finishOperation(
    DeviceSnapshot device,
    DeviceOperation operation, {
    required bool succeeded,
    String? errorCode,
    String? firmwareVersion,
  }) async {
    final path = '/me/devices/${device.id}/operations/${operation.id}';
    final body = <String, dynamic>{
      'status': succeeded ? 'succeeded' : 'failed',
      'errorCode': ?errorCode,
      'firmwareVersion': ?firmwareVersion,
    };
    _receipts[path] = body;
    await _saveReceipts();
    await api.request(
      'PATCH',
      path,
      expectedAccessToken: await _ownerToken(),
      body: body,
    );
    _receipts.remove(path);
    await _saveReceipts();
  }

  @override
  void close() => api.close();
}
