import '../../../core/network/api_client.dart';
import 'activity_workout_history_service.dart';

class ActivityCaloriePoint {
  const ActivityCaloriePoint(this.start, this.kcal);
  final DateTime start;
  final double kcal;
}

class ActivityCaloriesData {
  const ActivityCaloriesData({
    required this.total,
    required this.workouts,
    required this.points,
    this.normalLow,
    this.normalHigh,
    this.summaryError,
    this.historyError,
    this.readingsError,
    this.workoutsError,
  });

  final int? total;
  final int? normalLow;
  final int? normalHigh;
  final List<ActivityCaloriePoint> points;
  final List<ActivityWorkoutSummary> workouts;
  final Object? summaryError;
  final Object? historyError;
  final Object? readingsError;
  final Object? workoutsError;
}

/// Active calories come from the daily health summary. Workout calories are
/// shown separately and must never be added to that total.
class ActivityCaloriesService {
  ActivityCaloriesService({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  final ApiClient _client;

  void dispose() => _client.close();

  Future<(int?, int?)> fetchBaseline(DateTime date) async {
    final response = await _client.request(
      'GET',
      '/me/health-data/daily-summaries',
      queryParameters: {
        'endDate': _key(DateTime(date.year, date.month, date.day - 1)),
        'days': '30',
      },
    );
    return _baseline(response);
  }

  Future<ActivityCaloriesData> load(DateTime date) async {
    final day = DateTime(date.year, date.month, date.day);
    final next = DateTime(day.year, day.month, day.day + 1);
    final results = await Future.wait<Object?>([
      _summary(day).then<Object?>((v) => v, onError: (Object e) => e),
      fetchBaseline(day).then<Object?>((v) => v, onError: (Object e) => e),
      _readings(day, next).then<Object?>((v) => v, onError: (Object e) => e),
      _workouts(day).then<Object?>((v) => v, onError: (Object e) => e),
    ]);
    final summary = results[0] is Map<String, dynamic>
        ? results[0] as Map<String, dynamic>
        : const <String, dynamic>{};
    final baseline = results[1] is (int?, int?)
        ? results[1] as (int?, int?)
        : (null, null);
    final readings = results[2] is List<Map<String, dynamic>>
        ? results[2] as List<Map<String, dynamic>>
        : const <Map<String, dynamic>>[];
    return ActivityCaloriesData(
      total: summary['activeCalories'] is num
          ? (summary['activeCalories'] as num).round()
          : null,
      normalLow: baseline.$1,
      normalHigh: baseline.$2,
      points: _points(readings, day),
      workouts: results[3] is List<ActivityWorkoutSummary>
          ? results[3] as List<ActivityWorkoutSummary>
          : const [],
      summaryError: results[0] is Map<String, dynamic> ? null : results[0],
      historyError: results[1] is (int?, int?) ? null : results[1],
      readingsError: results[2] is List<Map<String, dynamic>>
          ? null
          : results[2],
      workoutsError: results[3] is List<ActivityWorkoutSummary>
          ? null
          : results[3],
    );
  }

  Future<List<ActivityWorkoutSummary>> _workouts(DateTime date) async {
    final service = ActivityWorkoutHistoryService(client: _client);
    final items = <ActivityWorkoutSummary>[];
    final cursors = <String>{};
    String? cursor;
    do {
      final page = await service.fetchPage(
        startDate: date,
        endDate: date,
        pageSize: 100,
        cursor: cursor,
      );
      items.addAll(page.items);
      cursor = page.nextCursor;
      if (cursor != null && !cursors.add(cursor)) {
        throw const FormatException('Repeated workout cursor');
      }
    } while (cursor != null);
    return items;
  }

  Future<Map<String, dynamic>> _summary(DateTime date) async {
    try {
      return await _client.request(
        'GET',
        '/me/health-data/daily-summary',
        queryParameters: {'statDate': _key(date)},
      );
    } on ApiException catch (error) {
      if (error.code == 'http_404') return const {};
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _readings(
    DateTime start,
    DateTime end,
  ) async {
    final rows = <Map<String, dynamic>>[];
    for (var offset = 0; offset < 5000; offset += 1000) {
      final response = await _client.request(
        'GET',
        '/me/health-data/readings',
        queryParameters: {
          'metricType': 'calories',
          'from': start.toUtc().toIso8601String(),
          'to': end.toUtc().toIso8601String(),
          'limit': '1000',
          'offset': '$offset',
        },
      );
      final page = response['readings'];
      if (page is! List) {
        throw const FormatException('Invalid calorie readings');
      }
      rows.addAll(
        page.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
      );
      if (rows.length >=
          ((response['total'] as num?)?.toInt() ?? rows.length)) {
        return rows;
      }
    }
    // A truncated series could imply a false zero or a false daily shape.
    throw const FormatException('Calorie series exceeds supported page count');
  }

  static (int?, int?) _baseline(Map<String, dynamic> history) {
    final raw = history['days'];
    if (raw is! List) return (null, null);
    final values =
        raw
            .whereType<Map>()
            .map((e) => e['activeCalories'])
            .whereType<num>()
            .map((e) => e.round())
            .where((e) => e >= 0)
            .toList()
          ..sort();
    if (values.length < 7) return (null, null);
    return (
      values[((values.length - 1) * .25).round()],
      values[((values.length - 1) * .75).round()],
    );
  }

  static List<ActivityCaloriePoint> _points(
    List<Map<String, dynamic>> readings,
    DateTime day,
  ) {
    // The band_activity_kcal aggregate is a cumulative daily reading.
    // Consecutive readings from the same device yield actual interval spend.
    // Other calorie contexts can mean total metabolic calories and are excluded.
    final band =
        readings
            .where(
              (r) =>
                  r['context'] == 'band_activity_kcal' &&
                  r['valueType'] == 'aggregate' &&
                  r['value'] is num &&
                  r['measuredAt'] is String &&
                  r['deviceId'] is String,
            )
            .toList()
          ..sort(
            (a, b) => (a['measuredAt'] as String).compareTo(
              b['measuredAt'] as String,
            ),
          );
    final previous = <String, (DateTime, double)>{};
    final buckets = <DateTime, double>{};
    for (final reading in band) {
      final at = DateTime.tryParse(reading['measuredAt'] as String)?.toLocal();
      if (at == null ||
          at.year != day.year ||
          at.month != day.month ||
          at.day != day.day) {
        continue;
      }
      final device = reading['deviceId'] as String;
      final value = (reading['value'] as num).toDouble();
      final prior = previous[device];
      previous[device] = (at, value);
      if (prior == null ||
          at.difference(prior.$1) > const Duration(hours: 1) ||
          at.difference(prior.$1) <= Duration.zero ||
          value < prior.$2) {
        continue;
      }
      final bucket = DateTime(
        at.year,
        at.month,
        at.day,
        at.hour,
        (at.minute ~/ 15) * 15,
      );
      // If multiple devices overlap, use the largest interval rather than sum.
      final delta = value - prior.$2;
      buckets[bucket] = delta > (buckets[bucket] ?? -1)
          ? delta
          : buckets[bucket]!;
    }
    return (buckets.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
        .map((e) => ActivityCaloriePoint(e.key, e.value))
        .toList();
  }

  static String _key(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
