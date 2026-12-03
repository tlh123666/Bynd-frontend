import 'dart:math' as math;

class ReadingTrend {
  const ReadingTrend(this.days, {this.total = false});

  /// Calendar days in order. Missing measurements stay null.
  final List<num?> days;
  final bool total;

  List<num?> get bars => days.skip(math.max(0, days.length - 14)).toList();
  int get measuredDays =>
      days.skip(math.max(0, days.length - 7)).whereType<num>().length;
  num? get week => _aggregate(days.skip(math.max(0, days.length - 7)));
  num? get month => days.length < 30 ? null : _aggregate(days);

  num? _aggregate(Iterable<num?> points) {
    final values = points.whereType<num>().toList();
    if (values.isEmpty) return null;
    final sum = values.reduce((a, b) => a + b);
    return total ? sum : sum / values.length;
  }
}
