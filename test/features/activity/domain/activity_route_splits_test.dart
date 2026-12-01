import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/domain/services/activity_route_splits.dart';

void main() {
  Map<String, Object> point(double longitude, String timestamp) => {
    'latitude': 0.0,
    'longitude': longitude,
    'timestamp': timestamp,
  };

  test('公里边界插值并排除暂停间隔，保留不足一公里的尾段', () {
    final splits = calculateActivityRouteSplits([
      [point(0, '2026-01-01T00:00:00Z'), point(.005, '2026-01-01T00:03:20Z')],
      [point(.005, '2026-01-01T00:13:20Z'), point(.01, '2026-01-01T00:16:40Z')],
    ]);
    expect(splits.length, 2);
    expect(splits.first.distanceMeters, closeTo(1000, .01));
    expect(splits.last.distanceMeters, inInclusiveRange(100, 120));
    expect(
      splits.fold<double>(0, (sum, value) => sum + value.seconds),
      closeTo(400, .001),
    );
  });

  test('无效坐标、时间和不合理跳点不会生成配速', () {
    expect(
      calculateActivityRouteSplits([
        [point(0, '2026-01-01T00:00:00Z'), point(1, '2026-01-01T00:00:01Z')],
        [point(0, 'invalid'), point(.001, '2026-01-01T00:00:10Z')],
      ]),
      isEmpty,
    );
  });
}
