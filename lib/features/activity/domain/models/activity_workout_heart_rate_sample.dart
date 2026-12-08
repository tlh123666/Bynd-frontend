/// One real heart-rate value received from the paired band during a workout.
class ActivityWorkoutHeartRateSample {
  const ActivityWorkoutHeartRateSample({
    required this.measuredAt,
    required this.bpm,
  });

  final DateTime measuredAt;
  final int bpm;

  Map<String, Object?> toJson() => {
    'measuredAt': measuredAt.toUtc().toIso8601String(),
    'bpm': bpm,
  };

  static ActivityWorkoutHeartRateSample? fromJson(Object? value) {
    if (value is! Map) return null;
    final measuredAt = DateTime.tryParse('${value['measuredAt'] ?? ''}');
    final bpm = value['bpm'];
    if (measuredAt == null || bpm is! num || !bpm.isFinite) return null;
    final rounded = bpm.round();
    if (rounded < 20 || rounded > 250) return null;
    return ActivityWorkoutHeartRateSample(
      measuredAt: measuredAt.toUtc(),
      bpm: rounded,
    );
  }
}
