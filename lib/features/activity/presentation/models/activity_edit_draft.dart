import '../../domain/models/activity_type.dart';
import '../../domain/models/activity_type_catalog.dart';

/// 真实运动记录的编辑草稿。未修改字段原样保留，避免丢失传感器数据和秒级精度。
class ActivityEditDraft {
  ActivityEditDraft(Map<String, dynamic> session)
    : original = Map<String, dynamic>.from(session),
      originalStart = DateTime.tryParse(
        '${session['startedAt'] ?? ''}',
      )?.toLocal(),
      type = ActivityTypeCatalog.findById('${session['activityId'] ?? ''}'),
      durationMilliseconds = _validMilliseconds(
        session['durationMilliseconds'],
      ),
      distanceMeters = _validDistance(session['distanceMeters']),
      effort = _validEffort(session['effort']) {
    final start = originalStart;
    day = start == null ? null : DateTime(start.year, start.month, start.day);
    minuteOfDay = start == null ? null : start.hour * 60 + start.minute;
  }

  final Map<String, dynamic> original;
  final DateTime? originalStart;
  ActivityType? type;
  DateTime? day;
  int? minuteOfDay;
  int? durationMilliseconds;
  double? distanceMeters;
  int? effort;
  bool typeChanged = false;
  bool dayChanged = false;
  bool timeChanged = false;
  bool durationChanged = false;
  bool distanceChanged = false;
  bool effortChanged = false;

  static int? _validMilliseconds(Object? value) =>
      value is num && value.isFinite && value >= 0 ? value.toInt() : null;

  static double? _validDistance(Object? value) =>
      value is num && value.isFinite && value >= 0 ? value.toDouble() : null;

  static int? _validEffort(Object? value) =>
      value is int && value >= 1 && value <= 10 ? value : null;

  /// 修改时间或时长时重新计算结束时间；仅改其它字段时保留原时间戳。
  Map<String, Object?> buildSession(String? localizedTypeName, DateTime now) {
    final next = Map<String, Object?>.from(original);
    if (typeChanged) {
      if (type == null || localizedTypeName == null) {
        throw const FormatException('Invalid activity type');
      }
      next['activityId'] = type!.id;
      next['activityName'] = localizedTypeName;
    }
    if (dayChanged || timeChanged || durationChanged) {
      if (day == null ||
          minuteOfDay == null ||
          minuteOfDay! < 0 ||
          minuteOfDay! >= 1440 ||
          durationMilliseconds == null ||
          durationMilliseconds! < 0 ||
          (durationChanged && durationMilliseconds == 0)) {
        throw const FormatException('Invalid activity time');
      }
      final date = day!;
      final minute = minuteOfDay!;
      final start = DateTime(
        date.year,
        date.month,
        date.day,
        minute ~/ 60,
        minute % 60,
        timeChanged ? 0 : (originalStart?.second ?? 0),
        timeChanged ? 0 : (originalStart?.millisecond ?? 0),
        timeChanged ? 0 : (originalStart?.microsecond ?? 0),
      );
      final end = start.add(Duration(milliseconds: durationMilliseconds!));
      if (end.isAfter(now)) {
        throw const FormatException('Activity ends in future');
      }
      next['startedAt'] = start.toUtc().toIso8601String();
      next['endedAt'] = end.toUtc().toIso8601String();
      next['durationMilliseconds'] = durationMilliseconds;
    }
    if (distanceChanged) {
      if (distanceMeters == null ||
          distanceMeters! < 0 ||
          !distanceMeters!.isFinite) {
        throw const FormatException('Invalid distance');
      }
      next['distanceMeters'] = distanceMeters;
    }
    if (effortChanged) {
      if (effort == null || effort! < 1 || effort! > 10) {
        throw const FormatException('Invalid effort');
      }
      next['effort'] = effort;
    }
    return next;
  }

  bool get changed =>
      typeChanged ||
      dayChanged ||
      timeChanged ||
      durationChanged ||
      distanceChanged ||
      effortChanged;
}
