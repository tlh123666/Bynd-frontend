import 'package:flutter/services.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../domain/device_models.dart';

typedef BandValues = Map<String, int>;
typedef Calibration = ({DateTime at, String revision});

class BandSettings {
  BandSettings(this.device, this.api, this.session)
    : token = session.accessToken,
      revision = session.revision;
  final DeviceSnapshot device;
  final ApiClient api;
  final AuthSession session;
  final String? token;
  final int revision;
  static const channel = MethodChannel('com.bynd/device_management');

  void _check() {
    if (token == null ||
        session.accessToken != token ||
        session.revision != revision ||
        device.bindingId == null ||
        device.transportId == null) {
      throw const ApiException(
        'Refresh device binding',
        code: 'account_changed',
      );
    }
  }

  Future<BandValues> read(String kind, {BandValues? write}) async {
    _check();
    final data = await channel
        .invokeMapMethod<String, int>('bandSetting', {
          'deviceId': device.transportId,
          'serialNumber': device.serialNumber,
          'kind': kind,
          'values': ?write,
        })
        .timeout(const Duration(seconds: 90));
    _check();
    if (data == null) throw const FormatException();
    return data;
  }

  Future<Map<String, dynamic>> _server(
    String action,
    String kind,
    BandValues values, [
    String? version,
  ]) async {
    _check();
    final result = await api.request(
      'POST',
      '/me/health-data/band-settings',
      expectedAccessToken: token,
      body: {
        'deviceId': device.id,
        'deviceSerial': device.serialNumber,
        'bindingId': device.bindingId,
        'kind': kind,
        'action': action,
        'revision': ?version,
        'values': kind == 'profile' ? <String, int>{} : values,
      },
    );
    _check();
    return result;
  }

  static BandValues? pressure(BandValues raw) {
    final d = (raw['minDia'] ?? -100) + 10, s = (raw['minSys'] ?? -100) + 10;
    if (d < 30 ||
        d > 180 ||
        s < 50 ||
        s > 245 ||
        s <= d ||
        raw['maxDia'] != d + 10 ||
        raw['maxSys'] != s + 10) {
      return null;
    }
    return {'sys': s, 'dia': d};
  }

  static bool matches(String kind, BandValues expected, BandValues actual) {
    final v = kind == 'pressure' ? pressure(actual) : actual;
    if (v == null || expected.isEmpty) return false;
    if (kind.startsWith('auto') &&
        expected['mode'] == 2 &&
        actual['allDay'] != 1) {
      return false;
    }
    return expected.entries.every((e) => v[e.key] == e.value);
  }

  Future<DateTime> apply(String kind, BandValues values) async {
    final prepared = await _server('prepare', kind, values);
    final version = prepared['revision'] as String;
    final actual = await read(kind, write: values);
    if (!matches(kind, values, actual)) throw const FormatException('readback');
    final confirmed = await _server('confirm', kind, values, version);
    return DateTime.parse(confirmed['verifiedAt'] as String);
  }

  Future<Calibration?> calibration() async {
    if (device.bindingId == null) return null;
    final values = pressure(await read('pressure'));
    if (values == null) return null;
    final info = await _server('check', 'pressure', values);
    final at = DateTime.tryParse('${info['verifiedAt']}');
    final version = info['revision'];
    if (at == null || version is! String || version.isEmpty) return null;
    return (at: at, revision: version);
  }

  Future<BandValues> profile() async {
    _check();
    final p = await api.request(
      'GET',
      ApiEndpoints.userProfile,
      expectedAccessToken: token,
    );
    final m = await api.request(
      'GET',
      ApiEndpoints.bodyMeasurements,
      queryParameters: const {'pageSize': '30'},
      expectedAccessToken: token,
    );
    _check();
    final values = <String, int>{};
    final birth = DateTime.tryParse('${p['birthDate']}');
    final now = DateTime.now();
    if (birth != null) {
      values['age'] =
          now.year -
          birth.year -
          (now.month < birth.month ||
                  now.month == birth.month && now.day < birth.day
              ? 1
              : 0);
    }
    if (p['biologicalSex'] == 'male' || p['biologicalSex'] == 'female') {
      values['sex'] = p['biologicalSex'] == 'male' ? 1 : 0;
    }
    for (final item in (m['items'] as List? ?? []).whereType<Map>()) {
      for (final key in ['height', 'weight']) {
        final n = item[key == 'height' ? 'heightCm' : 'weightKg'];
        if (n is num) values.putIfAbsent(key, n.round);
      }
    }
    return values;
  }
}
