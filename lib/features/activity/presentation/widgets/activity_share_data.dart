import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../l10n/app_localizations_context.dart';

import '../../domain/models/activity_workout_heart_rate_sample.dart';
import '../format_activity_time.dart';
import 'activity_session_metrics.dart';

/// 分享卡片只读取会话快照；未知指标不使用示例值。
class ActivityShareData {
  const ActivityShareData({
    required this.name,
    required this.date,
    required this.time,
    required this.duration,
    this.load,
    this.averageHeartRate,
    this.maximumHeartRate,
    this.heartRates = const [],
    this.distanceKm,
    this.pace,
    this.demo = false,
  });
  final String name, date, time, duration;
  final String? load, averageHeartRate;
  final String? maximumHeartRate, distanceKm, pace;
  final List<int> heartRates;
  final bool demo;

  factory ActivityShareData.fromSession(
    BuildContext context,
    Map<String, dynamic> session,
  ) {
    final locale = Localizations.localeOf(context).toString();
    DateTime? parse(Object? value) =>
        value is String ? DateTime.tryParse(value)?.toLocal() : null;
    final start = parse(session['startedAt'] ?? session['startAt']);
    final end = parse(session['endedAt'] ?? session['endAt']);
    final date = start == null
        ? '—'
        : DateUtils.isSameDay(start, DateTime.now())
        ? context.l10n.today
        : DateFormat.yMMMd(locale).format(start);
    final time = start == null || end == null
        ? '—'
        : '${DateFormat.Hm(locale).format(start)}–${DateFormat.Hm(locale).format(end)}';
    final millis = session['durationMilliseconds'];
    final activityName = session['activityName'];
    final seconds = millis is num && millis.isFinite && millis >= 0
        ? millis.toInt() ~/ 1000
        : null;
    final duration = seconds == null
        ? '—'
        : seconds >= 60 && seconds % 60 != 0
        ? formatActivityTime(Duration(seconds: seconds), compactMinutes: true)
        : seconds >= 3600
        ? context.l10n.activityDurationHours(
            '${seconds ~/ 3600}',
            '${seconds ~/ 60 % 60}',
          )
        : seconds >= 60
        ? context.l10n.activityDurationMinutes('${seconds ~/ 60}')
        : context.l10n.activityDurationSeconds('$seconds');
    final load = session['load'] ?? session['trainingLoad'];
    final raw = session['heartRateSamples'];
    final preview = raw is! List || raw.isEmpty;
    final rows = preview ? session['heartRatePreview'] : raw;
    final samples = rows is List
        ? rows
              .map(ActivityWorkoutHeartRateSample.fromJson)
              .whereType<ActivityWorkoutHeartRateSample>()
              .toList()
        : <ActivityWorkoutHeartRateSample>[];
    final stats = SessionPulse(samples);
    // A downsampled history preview cannot establish full-session statistics.
    int? bpm(Object? value, int? fallback) =>
        value is num && value.isFinite && value >= 20 && value <= 250
        ? value.round()
        : preview
        ? null
        : fallback;
    final average = bpm(
      session['avgHeartRate'] ?? session['averageHeartRate'],
      stats.average,
    );
    final maximum = bpm(session['maxHeartRate'], stats.maximum);
    final meters = session['distanceMeters'];
    final km = meters is num && meters.isFinite && meters > 0
        ? meters / 1000
        : null;
    final rawPace = session['avgPaceSecondsPerKm'];
    final paceSeconds = km == null
        ? null
        : rawPace is num && rawPace.isFinite && rawPace > 0
        ? rawPace.round()
        : (km > 0.05 || session['distanceSource'] == 'manual') &&
              seconds != null &&
              seconds > 0
        ? (seconds / km).round()
        : null;
    final format = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: km != null && km < 0.1 ? 3 : 1,
    );
    return ActivityShareData(
      name: activityName is String && activityName.trim().isNotEmpty
          ? activityName
          : '—',
      date: date,
      time: time,
      duration: duration,
      load: load is num && load.isFinite ? '$load' : null,
      averageHeartRate: average == null ? null : '$average bpm',
      maximumHeartRate: maximum?.toString(),
      heartRates: [for (final sample in samples) sample.bpm],
      distanceKm: km == null ? null : format.format(km),
      pace: paceSeconds == null || paceSeconds == 0
          ? null
          : '${paceSeconds ~/ 60}:${(paceSeconds % 60).toString().padLeft(2, '0')}',
      demo: session['demo'] == true,
    );
  }
}
