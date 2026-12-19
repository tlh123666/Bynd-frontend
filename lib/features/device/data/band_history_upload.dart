import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../domain/device_models.dart';

String _digest(Object data) =>
    sha256.convert(utf8.encode(jsonEncode(data))).toString();

/// Re-read the band after interruption, skipping only identical, acknowledged
/// batches. Never persist the bearer token, raw device identifiers or readings.
class BandHistoryUpload {
  BandHistoryUpload(
    this.client,
    this.session,
    this.token,
    DeviceSnapshot device,
    String stream,
  ) : revision = session.revision,
      key =
          'band.history.v1.${_digest([client.baseUrl.toString(), token, device.id, device.serialNumber, device.bindingId, device.boundAt?.toUtc().toIso8601String(), stream])}';

  final ApiClient client;
  final AuthSession session;
  final String token, key;
  final int revision;
  final _done = <String>{};
  SharedPreferences? _prefs;
  bool _loaded = false;

  void check() {
    if (session.revision != revision || session.accessToken != token) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      _done.addAll(_prefs?.getStringList(key) ?? const []);
    } catch (_) {
      // Storage unavailable: server-side idempotency still makes replay safe.
      _prefs = null;
    }
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    for (var attempt = 0; ; attempt++) {
      check();
      try {
        return await client.request(
          'POST',
          path,
          expectedAccessToken: token,
          body: body,
        );
      } on ApiException catch (error) {
        check();
        final transient =
            error.code == 'network_error' ||
            error.code == 'request_timeout' ||
            const {408, 429, 500, 502, 503, 504}.contains(error.statusCode);
        final delay =
            error.retryAfter ?? Duration(milliseconds: 500 << attempt);
        if (!transient || attempt >= 2 || delay > const Duration(seconds: 10)) {
          rethrow;
        }
        await Future<void>.delayed(delay);
      }
    }
  }

  Future<Map<String, dynamic>> send(
    String path, {
    required Map<String, dynamic> body,
    required String partialCode,
  }) async {
    await _load();
    check();
    final id = _digest([path, body]);
    if (_done.contains(id)) return const {};
    final data = await _post(path, body);
    check();
    final rows =
        (body['records'] ?? body['samples'] ?? body['sessions']) as List;
    // Only non-negative integer counts constitute an acknowledgement.
    // A malformed counter must not cancel out another one in the sum.
    bool count(String key) => data[key] is int && (data[key] as int) >= 0;
    final confirmed = body.containsKey('records')
        ? count('acceptedCount') &&
              count('rejectedCount') &&
              data['acceptedCount'] == rows.length &&
              data['rejectedCount'] == 0
        : count('accepted') &&
              [
                'duplicated',
                'updated',
                'filtered',
              ].every((key) => !data.containsKey(key) || count(key)) &&
              (data['accepted'] as int) +
                      (data['duplicated'] as int? ?? 0) +
                      (data['updated'] as int? ?? 0) ==
                  rows.length &&
              (data['filtered'] ?? 0) == 0;
    if (!confirmed) {
      throw ApiException('Incomplete band upload', code: partialCode);
    }
    _done.add(id);
    if (_done.length > 512) _done.remove(_done.first);
    try {
      await _prefs?.setStringList(key, _done.toList());
    } catch (_) {
      /* Replay safely on next sync. */
    }
    check();
    return data;
  }

  Future<void> finish() async {
    check();
    await _load();
    try {
      await _prefs?.remove(key);
    } catch (_) {
      /* Only confirmed batches can be skipped. */
    }
    check();
  }
}
