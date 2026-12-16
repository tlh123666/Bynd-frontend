import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/models/activity_workout_heart_rate_sample.dart';

bool useRouteSpeed(Object? id, String? display) => switch (display) {
  'speed' => true,
  'pace' => false,
  _ => _speedActivities.contains(id),
};

const _speedActivities = {
  'ciclismo',
  'mountain-bike',
  'patins',
  'esqui-cross',
  'esqui',
  'snowboard',
  'equitacao',
  'cadeira-rodas',
  'caiaque',
  'remo',
  'stand-up',
  'vela',
};

String speedLabel(BuildContext context, {bool average = false}) =>
    switch (context.l10n.localeName.split('_').first) {
      'zh' => average ? '平均速度' : '速度',
      'en' => average ? 'Average speed' : 'Speed',
      _ => average ? 'Velocidade média' : 'Velocidade',
    };

(String, String) routeRate(
  BuildContext context,
  String? id,
  Duration elapsed,
  double meters, {
  String? speedDisplay,
}) {
  final seconds = elapsed.inSeconds;
  if (useRouteSpeed(id, speedDisplay)) {
    final fmt = NumberFormat.decimalPatternDigits(
      locale: context.l10n.localeName,
      decimalDigits: 1,
    );
    return (
      speedLabel(context),
      seconds > 30 && meters > 0
          ? '${fmt.format(meters * 3.6 / seconds)} km/h'
          : '—',
    );
  }
  final pace = meters > 50 ? (seconds * 1000 / meters).round() : 0;
  return (
    context.l10n.livePace,
    pace > 0
        ? '${pace ~/ 60}:${(pace % 60).toString().padLeft(2, '0')} /km'
        : '—',
  );
}

class SessionPulse {
  SessionPulse(List<ActivityWorkoutHeartRateSample> samples) {
    int sum = 0;
    for (final point in samples) {
      sum += point.bpm;
      if (maximum == null || maximum! < point.bpm) maximum = point.bpm;
      if (latest == null || point.measuredAt.isAfter(latest!.measuredAt)) {
        latest = point;
      }
    }
    if (samples.isNotEmpty) average = (sum / samples.length).round();
  }
  int? average, maximum;
  ActivityWorkoutHeartRateSample? latest;
  String get bpm => '${latest?.bpm ?? '—'} bpm';
  String reading(BuildContext context) => latest == null
      ? context.l10n.liveNoSensor
      : MaterialLocalizations.of(
          context,
        ).formatTimeOfDay(TimeOfDay.fromDateTime(latest!.measuredAt.toLocal()));
  String stats(BuildContext context) =>
      '${context.l10n.liveAverage} ${average ?? '—'} · ${context.l10n.liveMaximum} ${maximum ?? '—'}';
}
