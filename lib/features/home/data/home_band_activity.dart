import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/local_timezone.dart';
import '../../device/domain/device_models.dart';

class HomeBandActivity {
  const HomeBandActivity({
    required this.id,
    required this.device,
    required this.started,
    required this.seconds,
    required this.activityId,
    this.bpm,
    this.distance,
    this.calories,
    this.steps,
  });

  final String id, activityId;
  final DeviceSnapshot device;
  final DateTime started;
  final int seconds;
  final int? bpm, distance, calories, steps;

  DateTime get ended => started.add(Duration(seconds: seconds));

  static final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');
  static const _activities = {
    0: 'corrida',
    1: 'ciclismo',
    2: 'badminton',
    3: 'futebol',
    4: 'tenis',
    5: 'yoga',
    7: 'danca',
    8: 'basquete',
    9: 'caminhada',
    10: 'musculacao',
    11: 'criquete',
    12: 'trilha',
    14: 'tenis-mesa',
    15: 'pular-corda',
    17: 'volei',
  };

  static HomeBandActivity? fromBand(
    Map row,
    DeviceSnapshot device,
    DateTime now,
  ) {
    final rawDate = '${row['date']}'.trim().replaceAll('.', '-');
    if (!_datePattern.hasMatch(rawDate)) return null;
    final started = DateTime.tryParse(rawDate);
    final duration = int.tryParse('${row['ExerciseTime']}');
    final mode = int.tryParse('${row['sportModel']}');
    if (started == null ||
        device.boundAt == null ||
        started.isBefore(device.historyStart) ||
        duration == null ||
        duration <= 0 ||
        duration > 86400 ||
        mode == null ||
        mode < 0 ||
        mode == 6 ||
        device.serialNumber.isEmpty ||
        started.year != now.year ||
        started.month != now.month ||
        started.day != now.day ||
        started.add(Duration(seconds: duration)).isAfter(now)) {
      return null;
    }
    int? metric(String key, int max, {int multiplier = 1}) {
      final value = double.tryParse('${row[key]}'.replaceAll(',', '.'));
      if (value == null ||
          !value.isFinite ||
          value <= 0 ||
          value * multiplier > max) {
        return null;
      }
      return (value * multiplier).round();
    }

    final digest = sha256.convert(
      utf8.encode('${device.serialNumber.toUpperCase()}:$rawDate'),
    );
    return HomeBandActivity(
      id: 'band-exercise-$digest',
      device: device,
      started: started,
      seconds: duration,
      activityId: _activities[mode] ?? 'outro',
      bpm: metric('heartRate', 250),
      distance: metric('distance', 10000000, multiplier: 1000),
      calories: metric('calories', 100000),
      steps: metric('step', 1000000),
    );
  }
}

class HomeBandActivityStore {
  HomeBandActivityStore(this.userId);

  final String userId;
  static const _channel = MethodChannel('com.bynd/device_management');
  String _decisionKey(HomeBandActivity activity) =>
      'home.band.activity.v1.$userId.${activity.id}';

  Future<List<HomeBandActivity>> read(
    DeviceSnapshot device,
    DateTime now,
  ) async {
    final response = await _channel
        .invokeMapMethod<String, dynamic>('readExerciseHistory', {
          'deviceId': device.transportId,
          'serialNumber': device.serialNumber,
        })
        .timeout(const Duration(seconds: 22));
    if (response?['historyComplete'] != true) {
      throw StateError('Exercise history was incomplete');
    }
    final rows =
        (response?['history'] as Map?)?['exercise'] as List? ?? const [];
    final preferences = await SharedPreferences.getInstance();
    final activities = <String, HomeBandActivity>{};
    for (final row in rows.whereType<Map>()) {
      final activity = HomeBandActivity.fromBand(row, device, now);
      if (activity != null &&
          !preferences.containsKey(_decisionKey(activity))) {
        activities[activity.id] = activity;
      }
    }
    return activities.values.toList()
      ..sort((a, b) => b.started.compareTo(a.started));
  }

  Future<void> resolve(HomeBandActivity activity, String decision) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(_decisionKey(activity), decision)) {
      throw StateError('Exercise decision could not be stored');
    }
  }

  Future<void> confirm(
    ApiClient client,
    HomeBandActivity activity, {
    required String token,
    required String activityId,
    int? effort,
  }) async {
    await client.request(
      'POST',
      ApiEndpoints.workouts,
      expectedAccessToken: token,
      body: {
        'schemaVersion': 1,
        'clientRequestId': activity.id,
        'activityId': activityId,
        'source': 'device',
        'deviceSerial': activity.device.serialNumber,
        'startAt': activity.started.toUtc().toIso8601String(),
        'endAt': activity.ended.toUtc().toIso8601String(),
        'timezone': localIanaTimezone(activity.started),
        'effort': ?effort,
        if (activity.steps != null) 'steps': activity.steps,
        if (activity.calories != null) 'calories': activity.calories,
        if (activity.distance != null) ...{
          'distanceMeters': activity.distance,
          'distanceSource': 'device',
        },
      },
    );
    await resolve(activity, 'confirmed');
  }
}
