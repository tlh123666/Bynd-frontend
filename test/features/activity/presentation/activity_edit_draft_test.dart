import 'package:flutter_test/flutter_test.dart';
import '../fixtures/activity_type_catalog.dart';
import 'package:new_jcvital/features/activity/presentation/models/activity_edit_draft.dart';

void main() {
  test(
    'duration edits retain distance or recalculate only connected GPS points',
    () {
      Map<String, Object?> edit(int seconds, {String source = 'gps'}) {
        final start = DateTime.utc(2026);
        String at(int s) => start.add(Duration(seconds: s)).toIso8601String();
        Map<String, Object?> point(int s, double lat) => {
          'timestamp': at(s),
          'latitude': lat,
          'longitude': 1,
        };
        final draft =
            ActivityEditDraft({
                'startedAt': at(0),
                'endedAt': at(120),
                'durationMilliseconds': 120000,
                'distanceMeters': 200,
                'distanceSource': source,
                'routeSegments': [
                  [point(1, 1), point(10, 1.0003)],
                  [point(30, 2), point(40, 2.0003), point(90, 2.001)],
                ],
              })
              ..durationChanged = true
              ..durationMilliseconds = seconds * 1000;
        return draft.buildSession(null, DateTime.utc(2026, 2));
      }

      expect(edit(130)['distanceMeters'], 200);
      expect(edit(60)['distanceMeters'], closeTo(66.7, 1));
      expect(edit(60, source: 'manual')['distanceMeters'], 200);
    },
  );
  test('同时改为室内恢复和修改时间时不带回原轨迹与旧项目指标', () {
    final draft =
        ActivityEditDraft({
            'activityId': 'corrida',
            'startedAt': '2026-01-01T10:00:00Z',
            'durationMilliseconds': 60000,
            'isTraining': true,
            'routeSegments': [
              [
                {'timestamp': '2026-01-01T10:00:20Z'},
              ],
            ],
            'distanceMeters': 100,
            'avgSpeedMps': 1.67,
            'activityProgress': {'kind': 'stages'},
          })
          ..type = ActivityTypeCatalog.findById('sauna')
          ..typeChanged = true
          ..timeChanged = true
          ..minuteOfDay = 600;
    final next = draft.buildSession('Sauna', DateTime.utc(2026, 2));
    expect(next['isTraining'], false);
    for (final key in [
      'routeSegments',
      'distanceMeters',
      'avgSpeedMps',
      'activityProgress',
    ]) {
      expect(next[key], isNull);
    }
  });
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

  test('编辑时间会平移心率采样并裁掉暂停段与缩短后越界的采样', () {
    final oldStart = DateTime(2026, 1, 1, 10).toUtc();
    String at(int minutes, {int seconds = 0}) => oldStart
        .add(Duration(minutes: minutes, seconds: seconds))
        .toIso8601String();
    final draft = ActivityEditDraft({
      'startedAt': oldStart.toIso8601String(),
      'endedAt': at(40),
      'durationMilliseconds': 20 * 60000,
      'segments': [
        {
          'index': 0,
          'startAt': at(0),
          'endAt': at(10),
          'startReason': 'start',
          'endReason': 'pause',
        },
        {
          'index': 1,
          'startAt': at(30),
          'endAt': at(40),
          'startReason': 'manual_resume',
          'endReason': 'finish',
        },
      ],
      'heartRateSamples': [
        {'measuredAt': at(5), 'bpm': 120},
        {'measuredAt': at(20), 'bpm': 130}, // 原暂停期间
        {'measuredAt': at(30, seconds: 30), 'bpm': 140},
        {'measuredAt': at(35), 'bpm': 150}, // 缩短后的结束时间之外
      ],
    });
    draft.day = DateTime(2026, 1, 2);
    draft.dayChanged = true;
    draft.minuteOfDay = 10 * 60;
    draft.durationMilliseconds = 11 * 60000;
    draft.durationChanged = true;

    final next = draft.buildSession(null, DateTime(2026, 1, 5));
    final shift = DateTime(2026, 1, 2, 10).toUtc().difference(oldStart);
    final samples = next['heartRateSamples'] as List;

    expect(samples, hasLength(2));
    expect(
      (samples[0] as Map)['measuredAt'],
      oldStart.add(shift).add(const Duration(minutes: 5)).toIso8601String(),
    );
    expect(
      (samples[1] as Map)['measuredAt'],
      oldStart
          .add(shift)
          .add(const Duration(minutes: 30, seconds: 30))
          .toIso8601String(),
    );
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
