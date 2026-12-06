import '../../../core/network/api_client.dart';
import '../../sleep/domain/sleep_models.dart';
import '../domain/home_feed.dart';
import '../domain/home_models.dart';

class RemoteHomeFeed {
  const RemoteHomeFeed(this.client);

  final ApiClient client;

  Future<Map<String, dynamic>> _optionalGet(
    String route, {
    Map<String, String>? query,
  }) async {
    try {
      return await client.request('GET', route, queryParameters: query);
    } on ApiException catch (e) {
      if (e.code == 'authentication_required' || e.code == 'account_changed') {
        rethrow;
      }
      return const {};
    }
  }

  Future<HomeFeed> load(DateTime date) async {
    final weekday = 1 << (date.weekday % 7);
    final results = await Future.wait([
      loadCycle(date),
      _optionalGet('/me/sleep/preferences'),
      _optionalGet('/me/health-data/vitality/preferences'),
      _optionalGet('/me/sleep-plans'),
    ]);
    final sleep = results[1] as Map<String, dynamic>;
    final vitality = results[2] as Map<String, dynamic>;
    final plans = results[3] as Map<String, dynamic>;
    final plan = homeList(plans['items']).where((item) {
      final mask = item['week'];
      return item['enabled'] == true && mask is int && mask & weekday != 0;
    }).firstOrNull;
    final preferences = sleep.isNotEmpty ? SleepPreferences(sleep) : null;
    final target = preferences?.bedtime;
    final hour = target != null ? target ~/ 60 : plan?['bedtimeHour'];
    final minute = target != null ? target % 60 : plan?['bedtimeMinute'];
    final wakeDay = DateTime(date.year, date.month, date.day + 1).weekday;
    final wake = wakeDay >= DateTime.saturday
        ? preferences?.weekendWake ?? preferences?.wake
        : preferences?.wake;
    return HomeFeed(
      cycle: results[0] as HomeCyclePreview?,
      sleepTarget: _goal(sleep['targetSleepMinutes']),
      stepTarget: _goal(vitality['stepGoal']),
      activeTarget: _goal(vitality['activeMinutesGoal']),
      bedtime:
          hour is int &&
              hour >= 0 &&
              hour < 24 &&
              minute is int &&
              minute >= 0 &&
              minute < 60
          ? HomeBedtimePlan(
              hour,
              minute,
              title: plan?['title'] as String?,
              wakeMinute: wake != null && wake >= 0 && wake < 1440
                  ? wake
                  : null,
              targetMinutes: _goal(sleep['targetSleepMinutes']),
            )
          : null,
    );
  }

  int? _goal(Object? value) => value is int && value > 0 ? value : null;

  Future<HomeCyclePreview?> loadCycle(DateTime date) async {
    final settings = await _optionalGet('/me/cycle/settings');
    if (settings.isEmpty) return null;
    if (settings['trackingEnabled'] != true) {
      return HomeCyclePreview(settings: settings);
    }
    final from = homeDay(date, 27);
    final to = homeDay(date, -1);
    final results = await Future.wait([
      _optionalGet('/me/cycle/records', query: {'pageSize': '50'}),
      if (settings['temperatureTracking'] == true)
        _optionalGet(
          '/me/health-data/readings',
          query: {
            'metricType': 'skin_temperature',
            'from': from.toUtc().toIso8601String(),
            'to': to.toUtc().toIso8601String(),
            'limit': '1000',
          },
        ),
    ]);
    final starts = [
      for (final row in homeList(results[0]['items']))
        if (DateTime.tryParse(row['startedOn'] as String? ?? '')
            case final DateTime day)
          day,
    ]..sort();
    final data = results.length > 1 ? results[1] : const <String, dynamic>{};
    final groups = <DateTime, List<double>>{};
    for (final row in homeList(data['readings'])) {
      final day = DateTime.tryParse(row['statDate'] as String? ?? '');
      final value = row['value'];
      if (day == null ||
          day.isBefore(from) ||
          !day.isBefore(to) ||
          value is! num ||
          !value.isFinite ||
          value < 20 ||
          value > 45) {
        continue;
      }
      groups.putIfAbsent(day, () => []).add(value.toDouble());
    }
    final days = groups.keys.toList()..sort();
    final means = {
      for (final day in days)
        day: groups[day]!.reduce((a, b) => a + b) / groups[day]!.length,
    };
    // Plot the difference from this user's recent mean. Keep dates without
    // measurements empty and wait for multiple nights before showing a trend.
    final baseline = means.isEmpty
        ? 0
        : means.values.reduce((a, b) => a + b) / means.length;
    return HomeCyclePreview(
      settings: settings,
      periodStarts: starts,
      temperatures: [
        if (means.length >= 3)
          for (final day in days) (date: day, value: means[day]! - baseline),
      ],
    );
  }
}
