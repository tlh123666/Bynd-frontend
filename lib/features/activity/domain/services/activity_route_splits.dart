import 'package:geolocator/geolocator.dart';

/// 一段实际轨迹的距离与运动时间；暂停间隔不会计入。
class ActivityRouteSplit {
  const ActivityRouteSplit({
    required this.distanceMeters,
    required this.seconds,
  });
  final double distanceMeters;
  final double seconds;
  double get paceSecondsPerKm => seconds * 1000 / distanceMeters;
}

/// 按轨迹时间插值公里边界；不同 GPS 分段之间不计算距离或时间。
List<ActivityRouteSplit> calculateActivityRouteSplits(
  List<dynamic> rawSegments,
) {
  final result = <ActivityRouteSplit>[];
  var distance = 0.0;
  var seconds = 0.0;
  for (final rawSegment in rawSegments) {
    if (rawSegment is! List) continue;
    Map? previous;
    for (final raw in rawSegment) {
      if (raw is! Map) {
        previous = null;
        continue;
      }
      final quality = raw['qualityFlag'];
      if (quality is String && quality != 'accepted') {
        previous = null;
        continue;
      }
      final lat = raw['latitude'];
      final lon = raw['longitude'];
      final timestamp = raw['timestamp'];
      final time = timestamp is String ? DateTime.tryParse(timestamp) : null;
      if (lat is! num ||
          lon is! num ||
          !lat.isFinite ||
          !lon.isFinite ||
          lat.abs() > 90 ||
          lon.abs() > 180 ||
          time == null) {
        previous = null;
        continue;
      }
      if (previous != null) {
        final before = DateTime.parse(previous['timestamp'] as String);
        final elapsed = time.difference(before).inMilliseconds / 1000;
        final meters = Geolocator.distanceBetween(
          (previous['latitude'] as num).toDouble(),
          (previous['longitude'] as num).toDouble(),
          lat.toDouble(),
          lon.toDouble(),
        );
        if (elapsed > 0 &&
            meters.isFinite &&
            meters > 0 &&
            meters / elapsed <= 60) {
          var remaining = meters;
          while (remaining > 0) {
            final portion = remaining < 1000 - distance
                ? remaining
                : 1000 - distance;
            distance += portion;
            seconds += elapsed * portion / meters;
            remaining -= portion;
            if (distance >= 1000 - 0.000001) {
              result.add(
                ActivityRouteSplit(distanceMeters: distance, seconds: seconds),
              );
              distance = 0;
              seconds = 0;
            }
          }
        }
      }
      previous = raw;
    }
  }
  if (distance > 0 && seconds > 0) {
    result.add(ActivityRouteSplit(distanceMeters: distance, seconds: seconds));
  }
  return result;
}

List<ActivityRouteSplit> readActivityRouteSplits(Object? raw) {
  if (raw is! List) return const [];
  final result = <ActivityRouteSplit>[];
  for (final item in raw) {
    if (item is! Map) return const [];
    final distance = item['distanceMeters'];
    final seconds = item['seconds'];
    if (distance is! num ||
        !distance.isFinite ||
        distance <= 0 ||
        distance > 1000.001 ||
        seconds is! num ||
        !seconds.isFinite ||
        seconds <= 0) {
      return const [];
    }
    result.add(
      ActivityRouteSplit(
        distanceMeters: distance.toDouble(),
        seconds: seconds.toDouble(),
      ),
    );
  }
  return result;
}
