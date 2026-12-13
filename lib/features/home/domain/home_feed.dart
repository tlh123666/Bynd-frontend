class HomeAlert {
  const HomeAlert(this.id, this.title, this.severity);

  final String id, title, severity;

  static HomeAlert? fromJson(Object? value) {
    final json = homeObject(value);
    final id = json['id'];
    final title = json['title'];
    return id is String && id.isNotEmpty && title is String && title.isNotEmpty
        ? HomeAlert(id, title, json['severity'] as String? ?? '')
        : null;
  }
}

typedef HomeRestingHeartRateAlert = ({
  int currentBpm,
  int baselineLowerBpm,
  int baselineUpperBpm,
  int deviationBpm,
  int consecutiveNights,
});

HomeRestingHeartRateAlert? homeRestingHeartRateAlert(Object? experience) {
  final alerts = homeObject(homeObject(experience)['alerts']);
  return switch (alerts['restingHeartRateDeviation']) {
    {
      'currentBpm': final int currentBpm,
      'baselineLowerBpm': final int baselineLowerBpm,
      'baselineUpperBpm': final int baselineUpperBpm,
      'deviationBpm': final int deviationBpm,
      'consecutiveNights': final int consecutiveNights,
    }
        when baselineLowerBpm <= baselineUpperBpm &&
            deviationBpm != 0 &&
            consecutiveNights > 0 =>
      (
        currentBpm: currentBpm,
        baselineLowerBpm: baselineLowerBpm,
        baselineUpperBpm: baselineUpperBpm,
        deviationBpm: deviationBpm,
        consecutiveNights: consecutiveNights,
      ),
    _ => null,
  };
}

class HomeCyclePreview {
  const HomeCyclePreview({
    required this.settings,
    this.periodStarts = const [],
    this.temperatures = const [],
    this.demo = false,
  });

  final Map<String, dynamic> settings;
  final List<DateTime> periodStarts;
  final List<({DateTime date, double value})> temperatures;
  final bool demo;

  bool get enabled => settings['trackingEnabled'] == true;
  int? get cycleDays => (settings['typicalCycleDays'] as num?)?.toInt();
  int? get periodDays => (settings['typicalPeriodDays'] as num?)?.toInt();

  DateTime? lastStart(DateTime date) {
    final lastInSettings = DateTime.tryParse(
      settings['lastPeriodStartedOn'] as String? ?? '',
    );
    final dates =
        [...periodStarts, ?lastInSettings]
            .where(
              (day) => !day.isAfter(DateTime(date.year, date.month, date.day)),
            )
            .toList()
          ..sort();
    return dates.lastOrNull;
  }

  int? dayOfCycle(DateTime date) {
    final start = lastStart(date);
    if (start == null) return null;
    final days = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return days + 1;
  }
}

class HomeBedtimePlan {
  const HomeBedtimePlan(
    this.hour,
    this.minute, {
    this.title,
    this.wakeMinute,
    this.targetMinutes,
  });
  final int? wakeMinute, targetMinutes;

  final int hour, minute;
  final String? title;
}

class HomeChallenge {
  const HomeChallenge({
    required this.id,
    required this.slug,
    required this.title,
    required this.dayNumber,
    required this.completedDays,
    required this.totalDays,
    required this.yesterday,
  });

  final String id, slug, title;
  final int dayNumber, completedDays, totalDays;
  final bool yesterday;
}

class HomeFeed {
  const HomeFeed({
    this.cycle,
    this.sleepTarget,
    this.stepTarget,
    this.activeTarget,
    this.bedtime,
  });

  final HomeCyclePreview? cycle;
  final int? sleepTarget, stepTarget, activeTarget;
  final HomeBedtimePlan? bedtime;
}

Map<String, dynamic> homeObject(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

Iterable<Map<String, dynamic>> homeList(Object? value) =>
    (value is List ? value : const []).whereType<Map<String, dynamic>>();
