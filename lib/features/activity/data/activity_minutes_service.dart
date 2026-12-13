import '../../../core/network/api_client.dart';
import 'activity_daily_health_service.dart';

class ActivityMinutePoint {
  const ActivityMinutePoint(this.at, this.total);
  final DateTime at;
  final int total;
}

class ActivityMinutesData {
  const ActivityMinutesData({
    required this.total,
    required this.goal,
    required this.points,
    required this.intensity,
    this.readingsError,
    this.summaryError,
    this.goalError,
  });

  final int? total;
  final int? goal;
  final List<ActivityMinutePoint> points;

  /// Explicitly classified minutes only. Unclassified time remains unknown.
  final Map<String, int> intensity;
  final Object? readingsError;
  final Object? summaryError;
  final Object? goalError;

  int? get percent => total == null || goal == null || goal! <= 0
      ? null
      : (total! * 100 / goal!).round().clamp(0, 999);
  int? get remaining => total == null || goal == null || goal! <= 0
      ? null
      : (goal! - total!).clamp(0, goal!);
}

/// Uses the same daily summary and user goal as the activity overview.
/// Only timestamped cumulative readings can form a day timeline. A daily
/// aggregate without timestamps cannot be distributed over invented hours.
class ActivityMinutesService {
  ActivityMinutesService({ApiClient? client})
    : this._(client ?? ApiClient.configured());

  ActivityMinutesService._(this._client)
    : _daily = ActivityDailyHealthService(client: _client);

  final ApiClient _client;
  final ActivityDailyHealthService _daily;
  void dispose() {
    _daily.dispose();
  }

  Future<ActivityMinutesData> load(DateTime date) async {
    final day = DateTime(date.year, date.month, date.day);
    final next = DateTime(day.year, day.month, day.day + 1);
    final results = await Future.wait<Object?>([
      _daily.load(day).then<Object?>((v) => v, onError: (Object e) => e),
      _readings(day, next).then<Object?>((v) => v, onError: (Object e) => e),
    ]);
    final daily = results[0] is ActivityDailyHealthMetrics
        ? results[0] as ActivityDailyHealthMetrics
        : null;
    final readings = results[1] is List<Map<String, dynamic>>
        ? results[1] as List<Map<String, dynamic>>
        : const <Map<String, dynamic>>[];
    final classified = classifiedMinutes(readings, day);
    final classifiedTotal = classified.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    return ActivityMinutesData(
      total: daily?.activeMinutes,
      goal: daily?.activeMinutesGoal,
      points: cumulativePoints(readings, day),
      intensity:
          daily?.activeMinutes != null &&
              classifiedTotal <= daily!.activeMinutes!
          ? classified
          : const {},
      summaryError: daily?.summaryError ?? (daily == null ? results[0] : null),
      goalError: daily?.preferencesError,
      readingsError: results[1] is List<Map<String, dynamic>>
          ? null
          : results[1],
    );
  }

  Future<List<Map<String, dynamic>>> _readings(
    DateTime day,
    DateTime next,
  ) async {
    final rows = <Map<String, dynamic>>[];
    for (var offset = 0; offset < 5000; offset += 1000) {
      final response = await _client.request(
        'GET',
        '/me/health-data/readings',
        queryParameters: {
          'metricType': 'active_minutes',
          'from': day.toUtc().toIso8601String(),
          'to': next.toUtc().toIso8601String(),
          'limit': '1000',
          'offset': '$offset',
        },
      );
      final page = response['readings'];
      if (page is! List) throw const FormatException('Invalid minute readings');
      rows.addAll(
        page.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
      final total = (response['total'] as num?)?.toInt();
      if (total == null || rows.length >= total) return rows;
    }
    throw const FormatException('Minute series exceeds supported page count');
  }

  static bool _sameDay(DateTime at, DateTime day) =>
      at.year == day.year && at.month == day.month && at.day == day.day;

  static List<ActivityMinutePoint> cumulativePoints(
    List<Map<String, dynamic>> readings,
    DateTime day,
  ) {
    // Keep a single source. Combining device totals would double count time.
    final bySource = <String, List<ActivityMinutePoint>>{};
    for (final row in readings) {
      if (row['valueType'] != 'aggregate' ||
          row['context'] != 'cumulative' ||
          row['value'] is! num ||
          row['measuredAt'] is! String ||
          row['deviceId'] is! String) {
        continue;
      }
      final at = DateTime.tryParse(row['measuredAt'] as String)?.toLocal();
      final value = (row['value'] as num).toDouble();
      if (at == null || !_sameDay(at, day) || !value.isFinite || value < 0) {
        continue;
      }
      bySource
          .putIfAbsent(row['deviceId'] as String, () => [])
          .add(ActivityMinutePoint(at, value.round()));
    }
    final candidates = bySource.values
        .map((items) {
          items.sort((a, b) => a.at.compareTo(b.at));
          final clean = <ActivityMinutePoint>[];
          var last = -1;
          for (final item in items) {
            if (item.total < last) {
              continue;
            }
            if (clean.isNotEmpty && item.at == clean.last.at) {
              if (item.total > clean.last.total) {
                clean[clean.length - 1] = item;
              }
            } else {
              clean.add(item);
            }
            last = clean.last.total;
          }
          return clean;
        })
        .where((items) => items.isNotEmpty)
        .toList();
    if (candidates.isEmpty) {
      return const [];
    }
    candidates.sort((a, b) {
      final latest = b.last.at.compareTo(a.last.at);
      return latest != 0 ? latest : b.length.compareTo(a.length);
    });
    return candidates.first;
  }

  static Map<String, int> classifiedMinutes(
    List<Map<String, dynamic>> readings,
    DateTime day,
  ) {
    // Classification requires explicit source intensity and a bounded session.
    // Workout names and steps are never used as intensity evidence.
    final intervals = <String, List<(DateTime, DateTime)>>{};
    for (final row in readings) {
      if (row['valueType'] != 'session' || row['payload'] is! Map) {
        continue;
      }
      final kind = (row['payload'] as Map)['intensity'];
      if (kind != 'vigorous' && kind != 'moderate' && kind != 'light') {
        continue;
      }
      final start = DateTime.tryParse('${row['startAt'] ?? ''}')?.toLocal();
      final end = DateTime.tryParse('${row['endAt'] ?? ''}')?.toLocal();
      if (start == null ||
          end == null ||
          !_sameDay(start, day) ||
          !_sameDay(end, day) ||
          !end.isAfter(start)) {
        continue;
      }
      intervals.putIfAbsent(kind as String, () => []).add((start, end));
    }
    final result = <String, int>{};
    final all = <(DateTime, DateTime, String)>[
      for (final entry in intervals.entries)
        for (final interval in entry.value)
          (interval.$1, interval.$2, entry.key),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    // Cross-category overlap cannot be attributed reliably to one intensity.
    if (all.isNotEmpty) {
      var activeEnd = all.first.$2;
      var activeKind = all.first.$3;
      for (var i = 1; i < all.length; i++) {
        if (all[i].$1.isBefore(activeEnd) && all[i].$3 != activeKind) {
          return const {};
        }
        if (all[i].$2.isAfter(activeEnd)) {
          activeEnd = all[i].$2;
          activeKind = all[i].$3;
        }
      }
    }
    for (final entry in intervals.entries) {
      final sorted = entry.value..sort((a, b) => a.$1.compareTo(b.$1));
      var start = sorted.first.$1;
      var end = sorted.first.$2;
      var seconds = 0;
      for (final interval in sorted.skip(1)) {
        if (interval.$1.isAfter(end)) {
          seconds += end.difference(start).inSeconds;
          start = interval.$1;
          end = interval.$2;
        } else if (interval.$2.isAfter(end)) {
          end = interval.$2;
        }
      }
      seconds += end.difference(start).inSeconds;
      result[entry.key] = seconds ~/ 60;
    }
    return result;
  }
}
