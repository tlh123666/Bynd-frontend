import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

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

  Future<List<ActivityRecentWorkoutType>> fetchRecentActivities({
    int limit = 5,
    String? locale,
  }) async {
    final data = await _client.request(
      'GET',
      ApiEndpoints.recentWorkoutActivities,
      queryParameters: {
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
