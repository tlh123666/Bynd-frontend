import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';
import 'checkin_card.dart';

/// Check-in 面板的数据源：只读真实的每日健康汇总，不编演示数字。
abstract class CheckinMetricsSource {
  Future<List<CheckinMetric>> load(String locale);
}

class RemoteCheckinMetricsSource implements CheckinMetricsSource {
  RemoteCheckinMetricsSource(this.client, {String Function()? timezone})
    : _timezone = timezone ?? localIanaTimezone;

  final ApiClient client;
  final String Function() _timezone;

  @override
  Future<List<CheckinMetric>> load(String locale) async {
    final now = DateTime.now();
    final date =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    Map<String, dynamic> summary;
    try {
      summary = await client.request(
        'GET',
        '/me/health-data/daily-summary',
        queryParameters: {'statDate': date},
      );
    } on ApiException catch (error) {
      if (error.code != 'http_404') rethrow;
      summary = const {};
    }

    // 恢复分来自 vitality 体验接口；未开通/无数据时留空，不编分数。
    String? recovery;
    try {
      final vitality = await client.request(
        'GET',
        '/me/health-data/vitality/recovery/experience',
        queryParameters: {
          'date': date,
          'timezone': _timezone(),
          'days': '7',
        },
      );
      final score = vitality['score'];
      if (score is num && score.isFinite) {
        recovery = score.round().toString();
      }
    } on ApiException {
      recovery = null;
    }

    final sleep = _int(summary['sleepMinutes']);
    final steps = _int(summary['steps']);
    final active = _int(summary['activeMinutes']);
    return [
      CheckinMetric(
        key: CheckinMetricKey.sleep,
        value: sleep == null ? null : _hours(sleep),
      ),
      CheckinMetric(key: CheckinMetricKey.recovery, value: recovery),
      CheckinMetric(
        key: CheckinMetricKey.steps,
        value: steps == null ? null : _count(steps, locale),
      ),
      CheckinMetric(
        key: CheckinMetricKey.workout,
        value: active == null || active <= 0 ? null : '$active min',
      ),
    ];
  }

  static int? _int(Object? value) =>
      value is num && value.isFinite ? value.round() : null;

  static String _hours(int minutes) =>
      '${minutes ~/ 60}h${(minutes % 60).toString().padLeft(2, '0')}';

  static String _count(int value, String locale) {
    final digits = '$value';
    final separator = locale.startsWith('en') ? ',' : '.';
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
