import 'heart_models.dart';

/// Timestamped V8 facts only. Cached top-level metrics have no measurement
/// time and must not be stamped as today's HRV, oxygen or blood pressure.
Map<String, List<Map<String, dynamic>>> heartVitalsFromHistory(
  Map<String, dynamic> history,
) {
  final unique = <String, Map<String, dynamic>>{};
  int? integer(Object? value) {
    final number = value is num ? value : num.tryParse('$value');
    return number != null && number.isFinite ? number.round() : null;
  }

  DateTime? localSampleTime(Object? value) {
    final text = '$value'.trim().replaceFirstMapped(
      RegExp(r'^(\d{4})\.(\d{2})\.(\d{2})'),
      (m) => '${m[1]}-${m[2]}-${m[3]}',
    );
    return DateTime.tryParse(text)?.toLocal();
  }

  void put(
    String type,
    DateTime at, {
    num? value,
    String? unit,
    Map<String, dynamic>? payload,
  }) {
    final record = <String, dynamic>{
      'metricType': type,
      'valueType': 'sample',
      'statDate': heartDate(at),
      'measuredAt': at.toUtc().toIso8601String(),
      // 确定性幂等键：同一条历史读数无论哪次同步重新上报都是同一个 ID，
      // 服务端按 (userId, clientReadingId, readingScope) 跨批次去重。
      'clientReadingId': '$type@${at.toUtc().toIso8601String()}',
      'unit': unit,
      'value': ?value,
      'payload': ?payload,
    };
    unique['${at.toUtc().toIso8601String()}:$type'] = record;
  }

  for (final r in heartMaps(history['hrv'])) {
    final at = localSampleTime(r['date']);
    if (at == null) continue;
    final hrv = integer(r['hrv'] ?? r['hrvValue']);
    if (hrv != null && hrv > 0 && hrv <= 500) {
      put('hrv', at, value: hrv, unit: 'ms');
    }
    // The band reports stress alongside each HRV sample. Forward it as a
    // timestamped fact so the server can build a daily mean for MAPA's
    // Corpo e mente curve; cached top-level values are still ignored.
    final stress = integer(r['stress']);
    if (stress != null && stress > 0 && stress <= 100) {
      put('stress', at, value: stress, unit: 'score');
    }
    final high = integer(r['highBP'] ?? r['highPressure']),
        low = integer(r['lowBP'] ?? r['lowPressure']);
    if (high != null &&
        low != null &&
        high >= 50 &&
        high <= 260 &&
        low >= 30 &&
        low <= 180 &&
        high > low) {
      put(
        'blood_pressure',
        at,
        unit: 'mmHg',
        payload: {'systolic': high, 'diastolic': low},
      );
    }
  }
  for (final r in heartMaps(history['bloodOxygen'])) {
    final at = localSampleTime(r['date']),
        oxygen = integer(r['Blood_oxygen'] ?? r['automaticSpo2Data']);
    if (at != null && oxygen != null && oxygen >= 50 && oxygen <= 100) {
      put('spo2', at, value: oxygen, unit: '%');
    }
  }
  // 手环自动皮温（dataType 59/腋温历史）：10 分钟一条，单位摄氏度。
  // 后端批次接口按 skin_temperature 校验 20–45 °C。
  for (final r in heartMaps(history['temperature'])) {
    final at = DateTime.tryParse('${r['date']}'.replaceAll('.', '-')),
        temp = double.tryParse('${r['temperature']}');
    if (at != null && temp != null && temp >= 20 && temp <= 45) {
      put('skin_temperature', at, value: temp, unit: 'celsius');
    }
  }

  // The iOS V8 SDK provides one cumulative step count per local calendar day.
  // Include the count in the reading ID so a later sync can update today's
  // total. The backend merges cumulative records by max rather than summing.
  for (final r in heartMaps(history['totalActivity'])) {
    final at = DateTime.tryParse('${r['date']}'.replaceAll('.', '-'));
    final steps = integer(r['steps']);
    if (at == null || steps == null || steps < 0 || steps > 200000) continue;
    final day = heartDate(at);
    final key = '$day:steps';
    final previous = unique[key]?['value'] as int?;
    if (previous != null && previous >= steps) continue;
    unique[key] = {
      'metricType': 'steps',
      'valueType': 'aggregate',
      'statDate': day,
      'clientReadingId': 'steps:$day:$steps',
      'context': 'cumulative',
      'unit': 'count',
      'value': steps,
    };
  }
  final rows = unique.values.toList()
    ..sort((a, b) {
      final time = '${a['measuredAt']}'.compareTo('${b['measuredAt']}');
      return time != 0
          ? time
          : '${a['metricType']}'.compareTo('${b['metricType']}');
    });
  final grouped = <String, List<Map<String, dynamic>>>{};
  for (final r in rows) {
    grouped.putIfAbsent('${r['statDate']}', () => []).add(r);
  }
  return grouped;
}
