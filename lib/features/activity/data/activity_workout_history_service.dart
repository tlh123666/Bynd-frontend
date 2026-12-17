import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/local_timezone.dart';

class ActivityWorkoutLoadDay {
  const ActivityWorkoutLoadDay({
    required this.date,
    required this.load,
    required this.scoredSessions,
    required this.unscoredSessions,
  });

  final String date;
  final int load;
  final int scoredSessions;
  final int unscoredSessions;
}

class ActivityWorkoutLoadTrend {
  const ActivityWorkoutLoadTrend({
    required this.algorithmVersion,
    required this.days,
    required this.baselineDays,
    required this.baselineValidDays,
    required this.baselineScoredDays,
    required this.items,
    this.normalLow,
    this.normalHigh,
  });

  final int algorithmVersion;
  final int days;
  final int baselineDays;
  final int baselineValidDays;
  final int baselineScoredDays;
  final int? normalLow;
  final int? normalHigh;
  final List<ActivityWorkoutLoadDay> items;

  factory ActivityWorkoutLoadTrend.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Invalid workout load trend');
    }
    int readInt(Object? value) => value is num ? value.toInt() : 0;
    return ActivityWorkoutLoadTrend(
      algorithmVersion: readInt(json['algorithmVersion']),
      days: readInt(json['days']),
      baselineDays: readInt(json['baselineDays']),
      baselineValidDays: readInt(json['baselineValidDays']),
      baselineScoredDays: readInt(json['baselineScoredDays']),
      normalLow: json['normalLow'] is num
          ? (json['normalLow'] as num).toInt()
          : null,
      normalHigh: json['normalHigh'] is num
          ? (json['normalHigh'] as num).toInt()
          : null,
      items: rawItems
          .whereType<Map>()
          .map((raw) {
            final item = Map<String, dynamic>.from(raw);
            if (item['date'] is! String) {
              throw const FormatException('Invalid workout load date');
            }
            return ActivityWorkoutLoadDay(
              date: item['date'] as String,
              load: readInt(item['load']),
              scoredSessions: readInt(item['scoredSessions']),
              unscoredSessions: readInt(item['unscoredSessions']),
            );
          })
          .toList(growable: false),
    );
  }
}

class ActivityWorkoutSummary {
  const ActivityWorkoutSummary({
    required this.id,
    required this.activityId,
    required this.startAt,
    required this.endAt,
    required this.activeSeconds,
    required this.elapsedSeconds,
    this.averageHeartRate,
    this.calories,
    this.distanceMeters,
    this.steps,
    this.load,
  });

  final String id;
  final String activityId;
  final DateTime startAt;
  final DateTime endAt;
  final int activeSeconds;
  final int elapsedSeconds;
  final int? averageHeartRate;
  final int? calories;
  final int? distanceMeters;
  final int? steps;

  /// Session-RPE load (effort × active minutes). Null when the session has no
  /// effort rating; the list must show nothing rather than a zero.
  final int? load;

  factory ActivityWorkoutSummary.fromJson(Map<String, dynamic> json) {
    final startAt = DateTime.tryParse('${json['startAt'] ?? ''}');
    final endAt = DateTime.tryParse('${json['endAt'] ?? ''}');
    final id = json['id'];
    final activityId = json['activityId'];
    if (id is! String ||
        activityId is! String ||
        startAt == null ||
        endAt == null) {
      throw const FormatException('Invalid workout summary');
    }
    int? nullableInt(Object? value) => value is num ? value.round() : null;
    final durationMilliseconds = json['durationMilliseconds'];
    final activeSeconds = json['activeSeconds'];
    return ActivityWorkoutSummary(
      id: id,
      activityId: activityId,
      startAt: startAt,
      endAt: endAt,
      activeSeconds: activeSeconds is num
          ? activeSeconds.toInt()
          : durationMilliseconds is num
          ? durationMilliseconds.toInt() ~/ 1000
          : 0,
      elapsedSeconds:
          (json['elapsedSeconds'] as num?)?.toInt() ??
          (json['durationSeconds'] as num?)?.toInt() ??
          0,
      averageHeartRate: nullableInt(json['avgHeartRate']),
      calories: nullableInt(json['calories']),
      distanceMeters: nullableInt(json['distanceMeters']),
      steps: nullableInt(json['steps']),
      load: nullableInt(json['load']),
    );
  }
}

class ActivityWorkoutHistoryPage {
  const ActivityWorkoutHistoryPage({required this.items, this.nextCursor});
  final List<ActivityWorkoutSummary> items;
  final String? nextCursor;
}

class ActivityRecentWorkoutType {
  const ActivityRecentWorkoutType({
    required this.activityId,
    required this.iconKey,
    required this.name,
  });
  final String activityId;
  final String iconKey;
  final String name;
}

/// A route as returned by the display-only endpoint.
///
/// [sampled] is the important one: when true the points are a compressed copy
/// and must never be uploaded back.
class ActivityWorkoutRoute {
  const ActivityWorkoutRoute({
    required this.points,
    required this.sampled,
    required this.totalPoints,
    this.splits = const [],
  });
  final List<Map<String, dynamic>> points;
  final bool sampled;
  final int totalPoints;
  final List<Map<String, dynamic>> splits;
}

class ActivityWorkoutHistoryService {
  ActivityWorkoutHistoryService({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  final ApiClient _client;

  Future<ActivityWorkoutHistoryPage> fetchPage({
    String? cursor,
    int pageSize = 50,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final data = await _client.request(
      'GET',
      ApiEndpoints.workouts,
      queryParameters: {
        'pageSize': '$pageSize',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        if (startDate != null) 'startDate': _date(startDate),
        if (endDate != null) 'endDate': _date(endDate),
      },
    );
    final rawItems = data['items'];
    if (rawItems is! List) throw const FormatException('Invalid workout page');
    final next = data['nextCursor'];
    return ActivityWorkoutHistoryPage(
      items: rawItems
          .whereType<Map>()
          .map(
            (item) => ActivityWorkoutSummary.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false),
      nextCursor: next is String && next.isNotEmpty ? next : null,
    );
  }

  Future<Map<String, dynamic>> fetchDetail(String id) =>
      _client.request('GET', ApiEndpoints.workout(id));

  Future<ActivityWorkoutLoadTrend> fetchLoadTrend({
    int days = 7,
    DateTime? endDate,
  }) async {
    final data = await _client.request(
      'GET',
      ApiEndpoints.workoutLoadTrend,
      queryParameters: {
        'days': '$days',
        'timezone': localIanaTimezone(DateTime.now()),
        if (endDate != null) 'endDate': _date(endDate),
      },
    );
    return ActivityWorkoutLoadTrend.fromJson(data);
  }

  /// Loads every raw route point for a workout, page by page. This is what the
  /// edit path must use: the server caps a page at 100 points, so a long
  /// activity costs dozens of round trips, but every point is preserved.
  Future<List<Map<String, dynamic>>> fetchRoutePoints(String workoutId) async {
    const pageSize = 100;
    final points = <Map<String, dynamic>>[];
    final seenCursors = <String>{};
    String? cursor;
    do {
      final data = await _client.request(
        'GET',
        ApiEndpoints.workoutRoute(workoutId),
        queryParameters: {
          'pageSize': '$pageSize',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
      );
      final rawItems = data['items'];
      if (rawItems is! List) {
        throw const FormatException('Invalid workout route page');
      }
      points.addAll(
        rawItems.whereType<Map>().map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
      final next = data['nextCursor'];
      cursor = next is String && next.isNotEmpty ? next : null;
      if (cursor != null && !seenCursors.add(cursor)) {
        throw const FormatException('Workout route cursor did not advance');
      }
    } while (cursor != null);
    return List.unmodifiable(points);
  }

  /// Loads a single, server-simplified copy of the route for rendering.
  ///
  /// One request instead of dozens, at the cost of detail the map cannot show
  /// anyway. The result is **not** a substitute for [fetchRoutePoints]: writing
  /// it back would replace thousands of raw points with a few hundred. The
  /// [ActivityWorkoutRoute.sampled] flag carries that warning to the editor.
  Future<ActivityWorkoutRoute> fetchRoutePreview(
    String workoutId, {
    int maxPoints = 800,
  }) async {
    final data = await _client.request(
      'GET',
      ApiEndpoints.workoutRoute(workoutId),
      queryParameters: {'maxPoints': '$maxPoints'},
    );
    final rawItems = data['items'];
    if (rawItems is! List) {
      throw const FormatException('Invalid workout route page');
    }
    final points = rawItems
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
    final total = data['totalPoints'];
    final splits = data['splits'];
    return ActivityWorkoutRoute(
      points: List.unmodifiable(points),
      splits: splits is List
          ? splits.whereType<Map<String, dynamic>>().toList(growable: false)
          : const [],
      sampled:
          data['sampled'] == true || (total is num && total > points.length),
      totalPoints: total is num && total >= points.length
          ? total.toInt()
          : points.length,
    );
  }

  Future<List<ActivityRecentWorkoutType>> fetchRecentActivities({
    bool frequent = false,
    int limit = 5,
    String? locale,
  }) async {
    final data = await _client.request(
      'GET',
      ApiEndpoints.recentWorkoutActivities,
      queryParameters: {
        if (frequent) 'order': 'frequent',
        'limit': '$limit',
        if (locale != null && locale.trim().isNotEmpty) 'locale': locale.trim(),
      },
    );
    final items = data['items'];
    if (items is! List) {
      throw const FormatException('Invalid recent activities');
    }
    return items
        .whereType<Map>()
        .map((item) {
          final id = item['activityId'];
          final icon = item['iconKey'];
          final name = item['name'];
          if (id is! String ||
              id.isEmpty ||
              icon is! String ||
              icon.isEmpty ||
              name is! String ||
              name.isEmpty) {
            throw const FormatException('Invalid recent activity type');
          }
          return ActivityRecentWorkoutType(
            activityId: id,
            iconKey: icon,
            name: name,
          );
        })
        .toList(growable: false);
  }

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
