import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 分享卡片只读取会话快照；未知指标不使用示例值。
class ActivityShareData {
  const ActivityShareData({
    required this.name,
    required this.date,
    required this.time,
    required this.duration,
    this.load,
    this.averageHeartRate,
    this.demo = false,
  });
  final String name, date, time, duration;
  final String? load, averageHeartRate;
  final bool demo;

  factory ActivityShareData.fromSession(
    BuildContext context,
    Map<String, dynamic> session,
  ) {
    final locale = Localizations.localeOf(context).toString();
    DateTime? parse(Object? value) =>
        value is String ? DateTime.tryParse(value)?.toLocal() : null;
    final start = parse(session['startedAt']);
    final end = parse(session['endedAt']);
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
        : seconds >= 3600
        ? context.l10n.activityDurationHours(
            '${seconds ~/ 3600}',
            '${seconds ~/ 60 % 60}',
          )
        : seconds >= 60
        ? context.l10n.activityDurationMinutes('${seconds ~/ 60}')
        : context.l10n.activityDurationSeconds('$seconds');
    return ActivityShareData(
      name: activityName is String && activityName.trim().isNotEmpty
          ? activityName
          : '—',
      date: date,
      time: time,
      duration: duration,
      load:
          session['trainingLoad'] is num &&
              (session['trainingLoad'] as num).isFinite
          ? '${session['trainingLoad']}'
          : null,
      averageHeartRate:
          session['averageHeartRate'] is num &&
              (session['averageHeartRate'] as num).isFinite
          ? '${session['averageHeartRate']} bpm'
          : null,
    );
  }
}
