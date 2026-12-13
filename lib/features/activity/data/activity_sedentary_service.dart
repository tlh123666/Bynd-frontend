import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';

class SedentaryBucket {
  const SedentaryBucket(this.minute, this.minutes);

  /// Local start minute of the 15-minute interval.
  final int minute;
  final int minutes;
}

class SedentaryPeriod {
  const SedentaryPeriod(this.start, this.end, this.durationMinutes);
  final DateTime start;
  final DateTime end;
  final int durationMinutes;
  bool get isLong => durationMinutes >= 60;
}

class ActivitySedentaryData {
  const ActivitySedentaryData({
    this.totalMinutes,
    this.normalMin,
    this.normalMax,
    this.status = 'unknown',
    this.dataStatus = 'source_unavailable',
    this.dataSource,
    this.analysis,
    this.lastSyncedAt,
    this.buckets = const [],
    this.periods = const [],
    this.periodsTotalMinutes,
    this.error,
  });

  final int? totalMinutes, normalMin, normalMax, periodsTotalMinutes;
  final String status, dataStatus;
  final String? dataSource, analysis;
  final DateTime? lastSyncedAt;
  final List<SedentaryBucket> buckets;
  final List<SedentaryPeriod> periods;
  final Object? error;

  /// A personal range requires independently measured, comparable history.
  String get evaluatedStatus {
    final total = totalMinutes, low = normalMin, high = normalMax;
    if (total == null || low == null || high == null || low > high) {
      return 'unknown';
    }
    if (total < low) return 'below';
    if (total > high) return 'above';
    return 'stable';
  }
}

class ActivitySedentaryService {
  ActivitySedentaryService({ApiClient? client})
    : _client = client ?? ApiClient.configured();
  final ApiClient _client;
  void dispose() => _client.close();

  Future<ActivitySedentaryData> load(DateTime day) async {
    final key =
        '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    try {
      final response = await _client.request(
        'GET',
        '/me/health-data/sedentary/experience',
        queryParameters: {'date': key, 'timezone': localIanaTimezone(day)},
      );
      if (response['date'] != key) {
        throw const FormatException('Sedentary statistics date mismatch');
      }
      if (response['intervalMinutes'] != 15) {
        throw const FormatException('Unsupported sedentary interval');
      }
      return parse(response);
    } catch (error) {
      return ActivitySedentaryData(dataStatus: 'error', error: error);
    }
  }

  static ActivitySedentaryData parse(Map<String, dynamic> data) {
    int? integer(Object? value, {int max = 1440}) =>
        value is num &&
            value.isFinite &&
            value >= 0 &&
            value <= max &&
            value == value.roundToDouble()
        ? value.toInt()
        : null;
    final total = integer(data['totalMinutes']);
    final rawBuckets = data['buckets'];
    final buckets = <SedentaryBucket>[];
    if (rawBuckets is List) {
      final seen = <int>{};
      for (final row in rawBuckets) {
        if (row is! Map) continue;
        final minute = integer(row['minute']);
        final value = integer(row['minutes'], max: 15);
        if (minute == null ||
            minute > 1425 ||
            minute % 15 != 0 ||
            value == null ||
            !seen.add(minute)) {
          continue;
        }
        buckets.add(SedentaryBucket(minute, value));
      }
      buckets.sort((a, b) => a.minute.compareTo(b.minute));
    }
    final periods = <SedentaryPeriod>[];
    if (data['periods'] case final List rawPeriods) {
      final seenPeriods = <String>{};
      for (final row in rawPeriods) {
        if (row is! Map) continue;
        final start = DateTime.tryParse('${row['startAt'] ?? ''}');
        final end = DateTime.tryParse('${row['endAt'] ?? ''}');
        final duration = integer(row['durationMinutes']);
        if (start == null ||
            end == null ||
            duration == null ||
            !end.isAfter(start) ||
            end.difference(start).inMinutes != duration) {
          continue;
        }
        if (!seenPeriods.add(
          '${start.microsecondsSinceEpoch}:${end.microsecondsSinceEpoch}',
        )) {
          continue;
        }
        periods.add(SedentaryPeriod(start, end, duration));
      }
      periods.sort((a, b) => b.start.compareTo(a.start));
    }
    final periodSum = periods.fold<int>(0, (sum, p) => sum + p.durationMinutes);
    final reportedPeriodTotal = integer(data['periodsTotalMinutes']);
    return ActivitySedentaryData(
      totalMinutes: total,
      normalMin: integer(data['normalMin']),
      normalMax: integer(data['normalMax']),
      status: '${data['status'] ?? 'unknown'}',
      dataStatus: '${data['dataStatus'] ?? 'source_unavailable'}',
      dataSource: data['dataSource'] as String?,
      analysis: data['analysis'] as String?,
      lastSyncedAt: DateTime.tryParse('${data['lastSyncedAt'] ?? ''}'),
      buckets: buckets,
      periods: periods,
      periodsTotalMinutes: reportedPeriodTotal == periodSum
          ? reportedPeriodTotal
          : (periods.isEmpty ? null : periodSum),
    );
  }
}

String formatSedentaryMinutes(int? minutes) {
  if (minutes == null) return '—';
  if (minutes < 60) return '$minutes min';
  return '${minutes ~/ 60}h${(minutes % 60).toString().padLeft(2, '0')}';
}
