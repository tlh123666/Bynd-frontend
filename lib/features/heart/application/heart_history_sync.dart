import 'dart:math' as math;
import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';
import '../../device/data/band_history_upload.dart';
import '../../device/data/band_settings.dart';
import '../../device/domain/device_models.dart';
import '../data/heart_band_gateway.dart';
import '../domain/heart_models.dart';
import '../domain/heart_rate_sample_upload.dart';
import '../domain/heart_vital_history.dart';

class HeartHistorySync {
  HeartHistorySync(this.client, this.gateway, {AuthSession? session})
    : session = session ?? AuthSession.instance;
  final ApiClient client;
  final HeartBandGateway gateway;
  final AuthSession session;
  bool _busy = false;
  Future<int> sync(DeviceSnapshot device) async {
    if (_busy) throw const ApiException('Sync in progress', code: 'busy');
    final token = session.accessToken;
    if (token == null) {
      throw const ApiException(
        'Sign in to sync',
        code: 'authentication_required',
      );
    }
    final upload = BandHistoryUpload(client, session, token, device, 'heart');
    _busy = true;
    try {
      final data = await gateway.readHistory(device);
      upload.check();
      final boundary = device.historyStart;
      final now = DateTime.now();
      final history = heartMap(data['history']);
      final samples =
          heartRateSamplesFromHistory({
                for (final e in history.entries) e.key: heartMaps(e.value),
              })
              .where(
                (s) =>
                    !s.measuredAt.isBefore(boundary) &&
                    !s.measuredAt.isAfter(now),
              )
              .toList();
      var written = 0;
      for (var start = 0; start < samples.length; start += 500) {
        upload.check();
        final batch = samples.sublist(
          start,
          math.min(start + 500, samples.length),
        );
        final r = await upload.send(
          '/me/heart-rate/samples',
          partialCode: 'partial_sync',
          body: HeartRateSampleUploadCommand(
            timezone: localIanaTimezone(),
            deviceSerial: device.serialNumber,
            deviceId: device.id,
            samples: batch,
          ).toJson(),
        );
        upload.check();
        written += (r['accepted'] as num? ?? 0).round();
      }
      // The server rebuilds daily aggregates from persisted, unique readings.
      const pageSize = 1000;
      final zone = localIanaTimezone();
      final vitals = heartVitalsFromHistory(history);
      Calibration? calibration;
      if (vitals.values
          .expand((rows) => rows)
          .any((row) => row['metricType'] == 'blood_pressure')) {
        try {
          calibration = await BandSettings(
            device,
            client,
            session,
          ).calibration();
        } catch (_) {
          // Missing readback, changed device or offline: omit only BP.
          upload.check();
        }
      }
      for (final rows in vitals.values) {
        final day = rows.where((row) {
          final at = DateTime.tryParse(
            '${row['measuredAt'] ?? row['statDate']}',
          );
          if (at == null || at.isBefore(boundary) || at.isAfter(now)) {
            return false;
          }
          if (row['metricType'] == 'blood_pressure') {
            if (calibration == null || !at.isAfter(calibration.at)) {
              return false;
            }
            (row['payload'] as Map)['calibrationRevision'] =
                calibration.revision;
          }
          return true;
        }).toList();
        for (var start = 0; start < day.length; start += pageSize) {
          upload.check();
          final group = day.sublist(
            start,
            math.min(start + pageSize, day.length),
          );
          final fingerprint = sha256.convert(
            utf8.encode(jsonEncode([device.serialNumber, zone, group])),
          );
          await upload.send(
            '/me/health-data/batches',
            partialCode: 'partial_sync',
            body: {
              'clientBatchId': 'heart-vitals-$fingerprint',
              'deviceId': device.id,
              'deviceSerial': device.serialNumber,
              'timezone': zone,
              'source': 'device',
              'records': group,
            },
          );
          upload.check();
        }
      }
      if (data['historyComplete'] != true) {
        throw const ApiException(
          'The band did not finish sending its history',
          code: 'partial_sync',
        );
      }
      await upload.finish();
      return written;
    } finally {
      _busy = false;
    }
  }
}
