import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/local_timezone.dart';

class TrainingGoal {
  const TrainingGoal({
    required this.suggested,
    required this.current,
    required this.recovery,
    required this.low,
    required this.high,
  });

  final int suggested, current, recovery, low, high;

  int projected(int selected) =>
      (current + (100 - current) * selected / 100).round();

  static Future<TrainingGoal?> fetch({ApiClient? client}) async {
    final data = await (client ?? ApiClient.configured()).request(
      'GET',
      ApiEndpoints.workoutLoadRecommendation,
      queryParameters: {'timezone': localIanaTimezone()},
      responseTimeout: const Duration(seconds: 5),
    );
    if (data['status'] == 'missing_recovery' ||
        data['status'] == 'missing_training_load') {
      return null;
    }
    if (data['status'] != 'ready') {
      throw const FormatException('Unknown recommendation status');
    }
    int points(String key) {
      final value = data[key];
      if (value is! num ||
          !value.isFinite ||
          value < 0 ||
          value > 100 ||
          (key != 'recovery' && value != value.round())) {
        throw FormatException('Invalid $key');
      }
      return value.round();
    }

    final goal = TrainingGoal(
      suggested: points('suggestedLoad'),
      current: points('dailyLoad'),
      recovery: points('recovery'),
      low: points('targetMin'),
      high: points('targetMax'),
    );
    if (goal.low > goal.high) {
      throw const FormatException('Invalid target range');
    }
    return goal;
  }
}
