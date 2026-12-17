import '../../domain/services/activity_route_splits.dart';
import '../../domain/models/activity_type.dart';
import '../../data/activity_type_directory_service.dart';
import '../../../../core/utils/local_timezone.dart';

/// 真实运动记录的编辑草稿。未修改字段原样保留，避免丢失传感器数据和秒级精度。
class ActivityEditDraft {
  ActivityEditDraft(Map<String, dynamic> session)
    : original = Map<String, dynamic>.from(session),
      originalStart = DateTime.tryParse(
        '${session['startedAt'] ?? ''}',
      )?.toLocal(),
      type = resolveActivityType('${session['activityId'] ?? ''}'),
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

  /// 修改时间时平移整条时间线，修改有效时长时调整运动段并裁剪越界轨迹。
  Map<String, Object?> buildSession(String? localizedTypeName, DateTime now) {
    final next = Map<String, Object?>.from(original);
    if (typeChanged) {
      if (type == null || localizedTypeName == null) {
        throw const FormatException('Invalid activity type');
      }
      next['activityId'] = type!.id;
      next['activityName'] = localizedTypeName;
      next['isTraining'] = type!.isTraining;
      if (!type!.usesStrengthSets) {
        next.remove('workout');
        next.remove('completedSets');
        next.remove('strengthVolumeKgReps');
      }
      if (!type!.hasRouteToggle) {
        next.remove('routeSegments');
        next.remove('routeRequested');
        next.remove('routeSplits');
        next.remove('hasRoute');
        next.remove('elevationGainMeters');
        if (!type!.usesMachineDistance &&
            type!.livePageFamily != ActivityLivePageFamily.pool) {
          next.remove('distanceMeters');
          next.remove('distanceSource');
        }
      }
      // Laps, match stages and machine readings refer to the previous sport.
      next.remove('activityProgress');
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
      _adjustTimeline(
        next,
        start,
        durationChanged ? durationMilliseconds! : null,
        shiftStart: dayChanged || timeChanged,
      );
      final adjustedEnd = DateTime.parse('${next['endedAt']}');
      if (adjustedEnd.isAfter(now)) {
        throw const FormatException('Activity ends in future');
      }
      if (dayChanged || timeChanged) {
        next['timezone'] = localIanaTimezone(start);
      }
    }
    if (durationChanged || distanceChanged || typeChanged) {
      next.remove('avgPaceSecondsPerKm');
      next.remove('avgSpeedMps');
    }
    if (distanceChanged &&
        (!typeChanged ||
            type!.hasRouteToggle ||
            type!.usesMachineDistance ||
            type!.livePageFamily == ActivityLivePageFamily.pool)) {
      if (distanceMeters == null ||
          distanceMeters! < 0 ||
          !distanceMeters!.isFinite) {
        throw const FormatException('Invalid distance');
      }
      next['distanceMeters'] = distanceMeters;
      next['distanceSource'] = 'manual';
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

  void _adjustTimeline(
    Map<String, Object?> next,
    DateTime newStart,
    int? targetActiveMilliseconds, {
    required bool shiftStart,
  }) {
    final oldStart = DateTime.tryParse('${original['startedAt'] ?? ''}');
    final recordedEnd = DateTime.tryParse('${original['endedAt'] ?? ''}');
    final activeDuration = _validMilliseconds(original['durationMilliseconds']);
    final oldEnd =
        recordedEnd ??
        (oldStart != null && activeDuration != null && activeDuration > 0
            ? oldStart.add(Duration(milliseconds: activeDuration))
            : null);
    if (oldStart == null || oldEnd == null || !oldEnd.isAfter(oldStart)) {
      throw const FormatException('Invalid activity time range');
    }
    final oldStartUtc = oldStart.toUtc();
    final oldEndUtc = oldEnd.toUtc();
    final adjustedStart = shiftStart ? newStart.toUtc() : oldStartUtc;
    final shift = adjustedStart.difference(oldStartUtc);

    final source = original['segments'];
    final segments = <Map<String, Object?>>[];
    if (source is List && source.isNotEmpty) {
      for (final value in source) {
        if (value is! Map) {
          throw const FormatException('Invalid activity segment');
        }
        final row = Map<String, Object?>.from(value);
        final startAt = DateTime.tryParse('${row['startAt'] ?? ''}');
        final endAt = DateTime.tryParse('${row['endAt'] ?? ''}');
        if (startAt == null || endAt == null || !endAt.isAfter(startAt)) {
          throw const FormatException('Invalid activity segment time');
        }
        if (segments.isNotEmpty &&
            startAt
                .toUtc()
                .add(shift)
                .isBefore(DateTime.parse('${segments.last['endAt']}'))) {
          throw const FormatException('Activity segments overlap');
        }
        segments.add({
          ...row,
          'startAt': startAt.toUtc().add(shift).toIso8601String(),
          'endAt': endAt.toUtc().add(shift).toIso8601String(),
        });
      }
    } else {
      final active =
          _validMilliseconds(original['durationMilliseconds']) ??
          oldEndUtc.difference(oldStartUtc).inMilliseconds;
      if (active <= 0) throw const FormatException('Invalid activity duration');
      segments.add({
        'index': 0,
        'startAt': oldStartUtc.add(shift).toIso8601String(),
        'endAt': oldStartUtc
            .add(shift)
            .add(Duration(milliseconds: active))
            .toIso8601String(),
        'startReason': 'start',
        'endReason': 'finish',
      });
    }

    var activeMilliseconds = _activeMilliseconds(segments);
    final oldLastEnd = DateTime.parse(
      '${segments.last['endAt']}',
    ).subtract(shift);
    final trailingGap = oldEndUtc.difference(oldLastEnd);
    if (trailingGap.isNegative) {
      throw const FormatException(
        'Activity ends before its last active segment',
      );
    }

    if (targetActiveMilliseconds != null) {
      if (targetActiveMilliseconds <= 0) {
        throw const FormatException('Invalid activity duration');
      }
      final difference = targetActiveMilliseconds - activeMilliseconds;
      if (difference > 0) {
        final last = segments.last;
        final endAt = DateTime.parse('${last['endAt']}');
        last['endAt'] = endAt
            .add(Duration(milliseconds: difference))
            .toIso8601String();
      } else if (difference < 0) {
        var remaining = -difference;
        while (remaining > 0 && segments.isNotEmpty) {
          final last = segments.last;
          final startAt = DateTime.parse('${last['startAt']}');
          final endAt = DateTime.parse('${last['endAt']}');
          final segmentMilliseconds = endAt.difference(startAt).inMilliseconds;
          if (remaining >= segmentMilliseconds) {
            remaining -= segmentMilliseconds;
            segments.removeLast();
          } else {
            last['endAt'] = endAt
                .subtract(Duration(milliseconds: remaining))
                .toIso8601String();
            remaining = 0;
          }
        }
        if (remaining > 0 || segments.isEmpty) {
          throw const FormatException('Unable to resize activity segments');
        }
      }
      activeMilliseconds = _activeMilliseconds(segments);
    }

    for (var index = 0; index < segments.length; index++) {
      segments[index]['index'] = index;
    }
    final lastEnd = DateTime.parse('${segments.last['endAt']}');
    final newEnd = targetActiveMilliseconds == null
        ? oldEndUtc.add(shift)
        : lastEnd.add(trailingGap);
    next['startedAt'] = adjustedStart.toIso8601String();
    next['endedAt'] = newEnd.toUtc().toIso8601String();
    next['durationMilliseconds'] = activeMilliseconds;
    next['segments'] = segments;

    final routes = next['routeSegments'];
    var removedRoutePoints = false;
    final activeWindows = [
      for (final segment in segments)
        (
          startAt: DateTime.parse('${segment['startAt']}'),
          endAt: DateTime.parse('${segment['endAt']}'),
        ),
    ];
    final rawHeartRateSamples = original['heartRateSamples'];
    if (rawHeartRateSamples is List) {
      final adjustedSamples = <Map<String, Object?>>[];
      for (final value in rawHeartRateSamples) {
        if (value is! Map) continue;
        final point = Map<String, Object?>.from(value);
        final measuredAt = DateTime.tryParse('${point['measuredAt'] ?? ''}');
        final bpm = point['bpm'];
        if (measuredAt == null ||
            bpm is! num ||
            !bpm.isFinite ||
            bpm < 20 ||
            bpm > 250) {
          continue;
        }
        final adjustedAt = measuredAt.toUtc().add(shift);
        if (!_containsTimestamp(adjustedAt, activeWindows)) continue;
        point['measuredAt'] = adjustedAt.toIso8601String();
        adjustedSamples.add(point);
      }
      next['heartRateSamples'] = adjustedSamples;
    }
    if (routes is! List) return;

    final adjustedRoutes = <List<Map<String, Object?>>>[];
    for (final part in routes) {
      if (part is! List) throw const FormatException('Invalid route segment');
      final adjustedPart = <Map<String, Object?>>[];
      for (final value in part) {
        if (value is! Map) throw const FormatException('Invalid route point');
        final point = Map<String, Object?>.from(value);
        final timestamp = DateTime.tryParse('${point['timestamp'] ?? ''}');
        if (timestamp == null) {
          throw const FormatException('Invalid route timestamp');
        }
        final adjustedTimestamp = timestamp.toUtc().add(shift);
        final belongsToActiveSegment = _containsTimestamp(
          adjustedTimestamp,
          activeWindows,
        );
        if (!belongsToActiveSegment) {
          removedRoutePoints = true;
          continue;
        }
        point['timestamp'] = adjustedTimestamp.toIso8601String();
        adjustedPart.add(point);
      }
      if (adjustedPart.isNotEmpty) adjustedRoutes.add(adjustedPart);
    }
    next['routeSegments'] = adjustedRoutes;
    if (removedRoutePoints) {
      next.remove('routeSplits');
      next.remove('elevationGainMeters');
      next['hasRoute'] = adjustedRoutes.isNotEmpty;
      if (original['distanceSource'] == 'manual') return;
      final splits = calculateActivityRouteSplits(adjustedRoutes);
      final meters = splits.fold<double>(
        0,
        (sum, split) => sum + split.distanceMeters,
      );
      next['distanceMeters'] = meters > 0 ? meters : null;
      if (meters == 0) next['distanceSource'] = null;
    }
  }

  int _activeMilliseconds(List<Map<String, Object?>> segments) =>
      segments.fold<int>(0, (total, segment) {
        final startAt = DateTime.parse('${segment['startAt']}');
        final endAt = DateTime.parse('${segment['endAt']}');
        return total + endAt.difference(startAt).inMilliseconds;
      });

  bool _containsTimestamp(
    DateTime timestamp,
    List<({DateTime startAt, DateTime endAt})> windows,
  ) {
    var low = 0;
    var high = windows.length - 1;
    while (low <= high) {
      final middle = low + ((high - low) >> 1);
      final window = windows[middle];
      if (timestamp.isBefore(window.startAt)) {
        high = middle - 1;
      } else if (!timestamp.isBefore(window.endAt)) {
        low = middle + 1;
      } else {
        return true;
      }
    }
    return false;
  }
}
