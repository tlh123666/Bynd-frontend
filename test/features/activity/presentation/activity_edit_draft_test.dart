import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/models/activity_edit_draft.dart';

void main() {
  test('未改时间和时长时保留原字段与真实数据', () {
    final original = <String, dynamic>{
      'startedAt': '2026-01-01T10:00:23.123Z',
      'endedAt': '2026-01-01T10:01:07.690Z',
      'durationMilliseconds': 44567,
      'heartRateSamples': [123, 125],
      'distanceMeters': 1523.45,
    };
    final draft = ActivityEditDraft(original);
    final next = draft.buildSession(null, DateTime.utc(2026, 2));
    expect(next, original);
    expect(draft.changed, isFalse);
  });

  test('改日期和开始时间时重新计算跨日结束时间', () {
    final draft = ActivityEditDraft({
      'startedAt': '2026-01-01T10:00:23.123Z',
      'durationMilliseconds': 60000,
    });
    draft.day = DateTime(2026, 1, 2);
    draft.dayChanged = true;
    draft.minuteOfDay = 23 * 60 + 30;
    draft.timeChanged = true;
    draft.durationMilliseconds = 90 * 60000;
    draft.durationChanged = true;
    final next = draft.buildSession(null, DateTime(2026, 1, 5));
    final start = DateTime.parse(next['startedAt']! as String).toLocal();
    final end = DateTime.parse(next['endedAt']! as String).toLocal();
    expect(start.hour, 23);
    expect(start.minute, 30);
    expect(start.second, 0);
    expect(end.day, 3);
    expect(end.hour, 1);
    expect(next['durationMilliseconds'], 90 * 60000);
  });

  test('缺失日期、零时长与未来结束时间明确拒绝', () {
    final empty = ActivityEditDraft({});
    empty.minuteOfDay = 600;
    empty.timeChanged = true;
    expect(
      () => empty.buildSession(null, DateTime.now()),
      throwsFormatException,
    );

    final zero = ActivityEditDraft({
      'startedAt': '2026-01-01T10:00:00Z',
      'durationMilliseconds': 0,
    });
    expect(
      zero.buildSession(null, DateTime(2026, 2))['durationMilliseconds'],
      0,
    );
    zero.durationChanged = true;
    expect(
      () => zero.buildSession(null, DateTime(2026, 2)),
      throwsFormatException,
    );

    final future = ActivityEditDraft({
      'startedAt': '2026-01-01T10:00:00Z',
      'durationMilliseconds': 60000,
    });
    future.day = DateTime(2030);
    future.dayChanged = true;
    expect(
      () => future.buildSession(null, DateTime(2026, 2)),
      throwsFormatException,
    );
  });

  test('类型、距离和强度修改只覆盖相应字段', () {
    final draft = ActivityEditDraft({
      'activityId': 'corrida',
      'activityName': 'Corrida',
      'distanceMeters': 1250.5,
      'routeSegments': [
        [1, 2],
      ],
      'effort': 3,
    });
    draft.type = ActivityTypeCatalog.findById('caminhada');
    draft.typeChanged = true;
    draft.distanceMeters = 2100;
    draft.distanceChanged = true;
    draft.effort = 7;
    draft.effortChanged = true;
    final next = draft.buildSession('Caminhada', DateTime.now());
    expect(next['activityId'], 'caminhada');
    expect(next['activityName'], 'Caminhada');
    expect(next['distanceMeters'], 2100);
    expect(next['effort'], 7);
    expect(next['routeSegments'], [
      [1, 2],
    ]);
  });
}
