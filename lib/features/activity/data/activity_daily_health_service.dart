import '../../../core/network/api_client.dart';

/// Daily metrics reported by the health platform. Missing fields stay null so
/// the UI can distinguish unavailable data from an actual value of zero.
class ActivityDailyHealthMetrics {
  const ActivityDailyHealthMetrics({
    this.activeCalories,
    this.activeMinutes,
    this.steps,
    this.stepGoal,
    this.activeMinutesGoal,
    this.summaryError,
    this.preferencesError,
  });

  final int? activeCalories;
  final int? activeMinutes;
  final int? steps;
  final int? stepGoal;
  final int? activeMinutesGoal;
  final Object? summaryError;
  final Object? preferencesError;
}

class ActivityDailyHealthService {
  ActivityDailyHealthService({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  final ApiClient _client;

  void dispose() => _client.close();

  Future<ActivityDailyHealthMetrics> load(DateTime date) async {
    final key = _dateKey(date);
    final results = await Future.wait<Object?>([
      _getSummary(
        key,
      ).then<Object?>((value) => value, onError: (Object e) => e),
      _getPreferences().then<Object?>(
        (value) => value,
        onError: (Object e) => e,
      ),
    ]);
    final summary = results[0] is Map<String, dynamic>
        ? results[0] as Map<String, dynamic>
        : const <String, dynamic>{};
    final preferences = results[1] is Map<String, dynamic>
        ? results[1] as Map<String, dynamic>
        : const <String, dynamic>{};

    int? readInt(Map<String, dynamic> map, String key) {
      final value = map[key];
      return value is num && value.isFinite ? value.round() : null;
    }

    return ActivityDailyHealthMetrics(
      activeCalories: readInt(summary, 'activeCalories'),
      activeMinutes: readInt(summary, 'activeMinutes'),
      steps: readInt(summary, 'steps'),
      stepGoal: readInt(preferences, 'stepGoal'),
      activeMinutesGoal: readInt(preferences, 'activeMinutesGoal'),
      summaryError: results[0] is Map<String, dynamic> ? null : results[0],
      preferencesError: results[1] is Map<String, dynamic> ? null : results[1],
    );
  }

  Future<Map<String, dynamic>> _getSummary(String date) async {
    try {
      return await _client.request(
        'GET',
        '/me/health-data/daily-summary',
        queryParameters: {'statDate': date},
      );
    } on ApiException catch (error) {
      if (error.code == 'http_404') return const {};
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _getPreferences() =>
      _client.request('GET', '/me/health-data/vitality/preferences');

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
