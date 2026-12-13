import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../activity/data/local_activity_session_store.dart';
import '../../activity/domain/services/activity_training_scope.dart';
import '../../home/domain/home_models.dart';
import '../../sleep/data/remote_sleep_repository.dart';
import '../../vitality/data/remote_vitality_repository.dart';
import '../../vitality/domain/vitality_models.dart';
import '../domain/reading_article.dart';
import '../domain/reading_trend.dart';

abstract final class ReadingMetrics {
  static Future<ReadingTrend?> load(
    ReadingMetric metric, {
    required DateTime date,
    required String? userId,
    required bool demo,
  }) async {
    final session = AuthSession.instance;
    final token = session.accessToken;
    if (metric == ReadingMetric.workouts) {
      final result = await _localWorkouts(date, userId);
      return session.accessToken == token ? result : null;
    }
    if (demo || token == null) return null;

    final client = ApiClient.configured(session: session);
    try {
      final values = await switch (metric) {
        ReadingMetric.recovery => _recovery(client, session, date),
        ReadingMetric.deepSleep ||
        ReadingMetric.regularity => _sleep(client, session, date, metric),
        _ => _summaries(client, token, date, metric),
      };
      return session.accessToken == token ? values : null;
    } finally {
      client.close();
    }
  }

  static Future<ReadingTrend> _summaries(
    ApiClient client,
    String token,
    DateTime date,
    ReadingMetric metric,
  ) async {
    final key = switch (metric) {
      ReadingMetric.activeMinutes => 'activeMinutes',
      ReadingMetric.hrv => 'hrvMs',
      ReadingMetric.restingHeartRate => 'restingHeartRate',
      ReadingMetric.stress => 'stressScore',
      _ => throw ArgumentError.value(metric, 'metric'),
    };
    try {
      final data = await client.request(
        'GET',
        '/me/health-data/daily-summaries',
        queryParameters: {'endDate': homeDateKey(date), 'days': '30'},
        expectedAccessToken: token,
      );
      final byDay = {
        for (final row in data['days'] as List? ?? const [])
          if (row is Map && row['statDate'] is String)
            row['statDate'] as String: _measurement(row[key]),
      };
      return ReadingTrend(_calendar(date, 30, byDay));
    } on ApiException catch (e) {
      // Older servers still expose a single-day summary.
      if (e.statusCode != 404 &&
          e.statusCode != 405 &&
          e.code != 'invalid_response') {
        rethrow;
      }
      final values = await Future.wait(
        List.generate(7, (index) async {
          try {
            final data = await client.request(
              'GET',
              '/me/health-data/daily-summary',
              queryParameters: {
                'statDate': homeDateKey(homeDay(date, 6 - index)),
              },
              expectedAccessToken: token,
            );
            return data['dataQuality'] == 'missing'
                ? null
                : _measurement(data[key]);
          } on ApiException catch (error) {
            if (error.statusCode == 404) return null;
            rethrow;
          }
        }),
      );
      return ReadingTrend(values);
    }
  }

  static Future<ReadingTrend> _recovery(
    ApiClient client,
    AuthSession session,
    DateTime date,
  ) async {
    final repository = RemoteVitalityRepository(client, session: session);
    final snapshot = await repository.load(
      VitalityKind.recovery,
      date,
      days: 30,
    );
    final values = {
      for (final point in snapshot.trend)
        homeDateKey(point.at): _measurement(point.score),
    };
    final days = snapshot.trend.length >= 30 ? 30 : 7;
    return ReadingTrend(_calendar(date, days, values));
  }

  static Future<ReadingTrend> _sleep(
    ApiClient client,
    AuthSession session,
    DateTime date,
    ReadingMetric metric,
  ) async {
    final repository = RemoteSleepRepository(client, session: session);
    var trend = await repository.trend(date, 30);
    var days = 30;
    if (trend.locked) {
      trend = await repository.trend(date, 7);
      days = 7;
    }
    final key = metric == ReadingMetric.deepSleep
        ? 'deepSleepMinutes'
        : 'consistencyPercent';
    final values = {
      for (final row in trend.days)
        if (row['hasData'] == true && row['statDate'] is String)
          row['statDate'] as String: _measurement(row[key]),
    };
    return ReadingTrend(_calendar(date, days, values));
  }

  static Future<ReadingTrend> _localWorkouts(
    DateTime date,
    String? userId,
  ) async {
    final sessions = await LocalActivitySessionStore(userId).load();
    final days = List<num?>.filled(14, null);
    final end = DateTime.utc(date.year, date.month, date.day);
    for (final session in sessions) {
      final id = session['activityId'];
      if (id is! String ||
          !ActivityTrainingScope.isTrainingSession(session)) {
        continue;
      }
      final start = DateTime.tryParse(
        session['startedAt']?.toString() ?? '',
      )?.toLocal();
      if (start == null) continue;
      final age = end
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays;
      if (age < 0 || age >= days.length) continue;
      final index = days.length - 1 - age;
      days[index] = (days[index] ?? 0) + 1;
    }
    return ReadingTrend(days, total: true);
  }

  static num? _measurement(Object? value) =>
      value is num && value.isFinite && value >= 0 ? value : null;

  static List<num?> _calendar(
    DateTime date,
    int count,
    Map<String, num?> values,
  ) => List.generate(
    count,
    (i) => values[homeDateKey(homeDay(date, count - 1 - i))],
  );
}
