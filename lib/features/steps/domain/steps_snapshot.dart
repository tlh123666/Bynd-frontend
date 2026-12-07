class StepsSnapshot {
  const StepsSnapshot({
    required this.total,
    required this.goal,
    this.dailyTotals = const {},
    this.intervals = const {},
  });

  final int? total;
  final int goal;
  final Map<DateTime, int> dailyTotals;

  /// Ten-minute buckets keyed by the start minute on the band's local clock.
  final Map<int, int> intervals;

  int? get average {
    if (dailyTotals.isEmpty) return null;
    return (dailyTotals.values.reduce((sum, value) => sum + value) /
            dailyTotals.length)
        .round();
  }

  Map<int, int> get cumulative {
    var sum = 0;
    return {
      for (final minute in intervals.keys.toList()..sort())
        minute + 10: sum += intervals[minute]!,
    };
  }

  factory StepsSnapshot.fromJson(Map<String, dynamic> json, DateTime selected) {
    final start = DateTime(selected.year, selected.month, selected.day - 30);
    return StepsSnapshot(
      total: _count(json['total']),
      goal: switch (_count(json['goal'])) {
        final int goal when goal >= 1000 && goal <= 50000 => goal,
        _ => 8000,
      },
      dailyTotals: {
        for (final row in (json['days'] as List? ?? const []).whereType<Map>())
          if (DateTime.tryParse('${row['date']}') case final DateTime date)
            if (!date.isBefore(start) && date.isBefore(selected))
              if (_count(row['steps']) case final int steps) date: steps,
      },
      intervals: {
        for (final row
            in (json['intervals'] as List? ?? const []).whereType<Map>())
          if (row['minute'] case final int minute
              when minute >= 0 && minute < 1440 && minute % 10 == 0)
            if (_count(row['steps']) case final int steps) minute: steps,
      },
    );
  }

  static int? _count(Object? value) =>
      value is int && value >= 0 && value <= 200000 ? value : null;
}
