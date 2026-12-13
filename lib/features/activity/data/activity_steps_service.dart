import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';

class ActivityStepPoint {
  const ActivityStepPoint(this.minute, this.total);
  final int minute;
  final int total;
}

class ActivityStepsData {
  const ActivityStepsData({
    required this.total,
    required this.goal,
    required this.points,
    this.error,
    this.incompleteTimeline = false,
    this.historicalAverage,
    this.normalMin,
    this.normalMax,
    this.changePercentage,
    this.dataSource,
    this.dataStatus,
    this.lastSyncedAt,
  });

  final int? total;
  final int? goal;
  final List<ActivityStepPoint> points;
  final Object? error;
  final bool incompleteTimeline;
  final int? historicalAverage;
  final int? normalMin;
  final int? normalMax;
  final int? changePercentage;
  final String? dataSource;
  final String? dataStatus;
  final DateTime? lastSyncedAt;

  int? get percent => total == null || goal == null || goal! <= 0
      ? null
      : (total! * 100 / goal!).round().clamp(0, 999);
  int? get remaining => total == null || goal == null || goal! <= 0
      ? null
      : (goal! - total!).clamp(0, goal!);
}

/// The backend chooses one device and returns daily totals and ten-minute
/// increments. A timeline is only shown when its increments reconcile with
/// the daily total; otherwise time of the missing steps is unknowable.
class ActivityStepsService {
  ActivityStepsService({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  final ApiClient _client;
  void dispose() => _client.close();

  Future<ActivityStepsData> load(DateTime date) async {
    final key =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    try {
      final response = await _client.request(
        'GET',
        '/me/health-data/steps/experience',
        queryParameters: {'date': key, 'timezone': localIanaTimezone(date)},
      );
      if (response['date'] != key) {
        throw const FormatException('Step statistics date mismatch');
      }
      final total = _nonnegativeInt(response['total']);
      final goal = _nonnegativeInt(response['goal']);
      final intervals = response['intervals'];
      if (intervals is! List) {
        throw const FormatException('Invalid step intervals');
      }
      final points = cumulativePoints(intervals, total);
      return ActivityStepsData(
        total: total,
        goal: goal,
        points: points,
        incompleteTimeline:
            response['dataStatus'] == 'partial' ||
            (total != null && intervals.isNotEmpty && points.isEmpty),
        historicalAverage: _nonnegativeInt(response['historicalAverage']),
        normalMin: _nonnegativeInt(response['normalMin']),
        normalMax: _nonnegativeInt(response['normalMax']),
        changePercentage: (response['changePercentage'] as num?)?.round(),
        dataSource: response['dataSource'] as String?,
        dataStatus: response['dataStatus'] as String?,
        lastSyncedAt: DateTime.tryParse('${response['lastSyncedAt'] ?? ''}'),
      );
    } catch (error) {
      return ActivityStepsData(
        total: null,
        goal: null,
        points: const [],
        error: error,
      );
    }
  }

  static int? _nonnegativeInt(Object? value) {
    if (value is! num ||
        !value.isFinite ||
        value < 0 ||
        value > 200000 ||
        value != value.roundToDouble()) {
      return null;
    }
    return value.toInt();
  }

  static List<ActivityStepPoint> cumulativePoints(List intervals, int? total) {
    if (total == null || intervals.isEmpty) return const [];
    final byMinute = <int, int>{};
    for (final item in intervals) {
      if (item is! Map) return const [];
      final minute = _nonnegativeInt(item['minute']);
      final steps = _nonnegativeInt(item['steps']);
      if (minute == null ||
          minute > 1430 ||
          minute % 10 != 0 ||
          steps == null ||
          byMinute.containsKey(minute)) {
        return const [];
      }
      byMinute[minute] = steps;
    }
    final minutes = byMinute.keys.toList()..sort();
    var sum = 0;
    final result = <ActivityStepPoint>[];
    for (final minute in minutes) {
      if (result.isNotEmpty && minute > result.last.minute) {
        // Reconciliation with the daily total confirms no omitted steps.
        // Keep the line level across a gap until the next recorded bucket.
        result.add(ActivityStepPoint(minute, sum));
      }
      sum += byMinute[minute]!;
      if (sum > total) return const [];
      result.add(ActivityStepPoint(minute + 10, sum));
    }
    return sum == total ? result : const [];
  }
}
