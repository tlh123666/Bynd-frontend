import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';
import '../../device/data/band_history_upload.dart';
import '../../device/domain/device_models.dart';

typedef ReadBandSteps = Future<Map<String, dynamic>> Function(DeviceSnapshot);

class BandStepsSync {
  BandStepsSync(this.client, {ReadBandSteps? read, AuthSession? session})
    : _read = read ?? _readNative,
      _session = session ?? AuthSession.instance;

  static const _channel = MethodChannel('com.bynd/device_management');
  final ApiClient client;
  final ReadBandSteps _read;
  final AuthSession _session;

  static Future<Map<String, dynamic>> _readNative(
    DeviceSnapshot device,
  ) async =>
      await _channel
          .invokeMapMethod<String, dynamic>('readStepsHistory', {
            'deviceId': device.transportId,
            'serialNumber': device.serialNumber,
          })
          .timeout(const Duration(seconds: 65)) ??
      const {};

  Future<int> sync(DeviceSnapshot device) async {
    final token = _session.accessToken;
    if (token == null) {
      throw const ApiException(
        'Sign in to sync',
        code: 'authentication_required',
      );
    }
    final upload = BandHistoryUpload(client, _session, token, device, 'steps');
    final data = await _read(device);
    upload.check();
    final now = DateTime.now();
    final records = bandStepRecords(
      data['history'] is Map ? data['history'] as Map : const {},
      device.serialNumber,
      now,
      boundAt: device.historyStart,
    );
    var saved = 0;
    if (records.isNotEmpty) {
      final zone = localIanaTimezone(now);
      final digest = sha256.convert(
        utf8.encode(jsonEncode([device.id, zone, records])),
      );
      final result = await upload.send(
        '/me/health-data/batches',
        partialCode: 'partial_step_sync',
        body: {
          'clientBatchId': 'band-steps-$digest',
          'deviceId': device.id,
          'deviceSerial': device.serialNumber,
          'timezone': zone,
          'source': 'device',
          'records': records,
        },
      );
      upload.check();
      saved = (result['acceptedCount'] as num?)?.toInt() ?? 0;
    }
    if (data['historyComplete'] != true) {
      throw const ApiException(
        'Steps history was incomplete',
        code: 'partial_step_sync',
      );
    }
    await upload.finish();
    return saved;
  }
}

String stepsDateKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

final _bandDateFormat = RegExp(
  r'^\d{4}-\d{2}-\d{2}(?:[ T]\d{2}:\d{2}:\d{2})?$',
);

/// V8 daily totals and ten-minute buckets are two views of the same steps.
List<Map<String, Object>> bandStepRecords(
  Map history,
  String serial,
  DateTime now, {
  DateTime? boundAt,
}) {
  if (serial.trim().isEmpty) return const [];
  final first = stepsDateKey(DateTime(now.year, now.month, now.day - 29));
  final today = stepsDateKey(now);
  final deviceKey = sha256
      .convert(utf8.encode(serial.trim().toUpperCase()))
      .toString();
  final totals = <String, int>{};
  final distanceMeters = <String, int>{};
  final activityCalories = <String, int>{};
  final buckets = <(String, int), ({DateTime start, int steps})>{};

  for (final feed in ['totalActivity', 'detailActivity']) {
    final rows = history[feed];
    if (rows is! List) continue;
    final total = feed == 'totalActivity';
    for (final row in rows.whereType<Map>()) {
      final raw = '${row['date']}'.trim().replaceAll('.', '-');
      if (!_bandDateFormat.hasMatch(raw) || (!total && raw.length == 10)) {
        continue;
      }
      final date = DateTime.tryParse(raw);
      if (date == null) continue;
      final day = stepsDateKey(date);
      if (!raw.startsWith(day) ||
          (raw.length > 10 && date.isAfter(now)) ||
          day.compareTo(first) < 0 ||
          day.compareTo(today) > 0) {
        continue;
      }
      if (total) {
        // Day totals cannot separate two people who wore the band on the same day.
        if (boundAt != null &&
            DateTime(date.year, date.month, date.day).isBefore(boundAt)) {
          continue;
        }
        // Both V8 SDKs return the daily distance in km. Detail rows overlap it.
        final km = num.tryParse('${row['distance']}');
        if (km != null && km.isFinite && km >= 0 && km <= 300) {
          final meters = (km * 1000).round();
          if (meters > (distanceMeters[day] ?? -1)) {
            distanceMeters[day] = meters;
          }
        }
        final energy = num.tryParse('${row['calories']}');
        if (energy != null &&
            energy.isFinite &&
            energy >= 0 &&
            energy <= 20000) {
          final kcal = energy.round();
          if (kcal >= (activityCalories[day] ?? -1)) {
            activityCalories[day] = kcal;
          }
        }
      }
      final value = num.tryParse(
        '${total ? row['step'] ?? row['steps'] : row['detailMinterStep'] ?? row['step']}',
      );
      if (value == null ||
          !value.isFinite ||
          value < 0 ||
          value > 200000 ||
          value != value.toInt()) {
        continue;
      }
      final count = value.toInt();
      if (total) {
        if (count >= (totals[day] ?? -1)) totals[day] = count;
        continue;
      }
      final minute = date.minute ~/ 10 * 10;
      final start = DateTime(
        date.year,
        date.month,
        date.day,
        date.hour,
        minute,
      );
      if (boundAt != null && start.isBefore(boundAt)) continue;
      if (start.add(const Duration(minutes: 10)).isAfter(now)) continue;
      final key = (day, date.hour * 60 + minute);
      if (count >= (buckets[key]?.steps ?? -1)) {
        buckets[key] = (start: start, steps: count);
      }
    }
  }

  return [
    for (final day in totals.keys.toList()..sort())
      {
        'metricType': 'steps',
        'valueType': 'aggregate',
        'statDate': day,
        'clientReadingId': 'steps:$deviceKey:$day:${totals[day]}',
        'context': 'cumulative',
        'unit': 'count',
        'value': totals[day]!,
      },
    for (final day in distanceMeters.keys.toList()..sort())
      {
        'metricType': 'distance',
        'valueType': 'aggregate',
        'statDate': day,
        'clientReadingId': 'distance:$deviceKey:$day:${distanceMeters[day]}',
        'context': 'cumulative',
        'unit': 'm',
        'value': distanceMeters[day]!,
      },
    for (final day in activityCalories.keys.toList()..sort())
      {
        'metricType': 'calories',
        'valueType': 'aggregate',
        'statDate': day,
        'clientReadingId':
            'activity-kcal:$deviceKey:$day:${activityCalories[day]}',
        'context': 'band_activity_kcal',
        'unit': 'kcal',
        'value': activityCalories[day]!,
      },
    for (final key
        in buckets.keys.toList()..sort((a, b) {
          final date = a.$1.compareTo(b.$1);
          return date != 0 ? date : a.$2.compareTo(b.$2);
        }))
      {
        'metricType': 'steps',
        'valueType': 'aggregate',
        'statDate': key.$1,
        'clientReadingId':
            'step-10m:$deviceKey:${key.$1}:${key.$2}:${buckets[key]!.steps}',
        'context': 'band_steps_10min',
        'unit': 'count',
        'startAt': buckets[key]!.start.toUtc().toIso8601String(),
        'endAt': buckets[key]!.start
            .add(const Duration(minutes: 10))
            .toUtc()
            .toIso8601String(),
        'value': buckets[key]!.steps,
      },
  ];
}
