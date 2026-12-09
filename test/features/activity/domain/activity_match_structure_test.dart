import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type_catalog.dart';

/// 原型 `treinos.js` 的 `LUTA_ROUNDS`：按回合计时的格斗项目。
const _roundIds = {
  'muay-thai',
  'mma',
  'karate',
  'taekwondo',
  'judo',
  'boxe',
  'kickboxing',
  'jiu-jitsu',
  'luta-olimpica',
  'artes-marciais',
  'box-fitness',
};

/// 原型 `PARTES_JOGO`：有明确分节的球类项目（段数、段名）。
const _periodIds = <String, (int, ActivityMatchSegmentUnit)>{
  'futsal': (2, ActivityMatchSegmentUnit.half),
  'futebol-society': (2, ActivityMatchSegmentUnit.half),
  'futebol': (2, ActivityMatchSegmentUnit.half),
  'basquete': (4, ActivityMatchSegmentUnit.quarter),
  'handebol': (2, ActivityMatchSegmentUnit.half),
  'rugby': (2, ActivityMatchSegmentUnit.half),
  'futebol-americano': (4, ActivityMatchSegmentUnit.quarter),
  'futebol-australiano': (4, ActivityMatchSegmentUnit.quarter),
  'futebol-gaelico': (2, ActivityMatchSegmentUnit.half),
  'hurling': (2, ActivityMatchSegmentUnit.half),
  'hoquei-grama': (4, ActivityMatchSegmentUnit.quarter),
  'hoquei-gelo': (3, ActivityMatchSegmentUnit.period),
  'lacrosse': (4, ActivityMatchSegmentUnit.quarter),
  'netball': (4, ActivityMatchSegmentUnit.quarter),
  'ultimate': (2, ActivityMatchSegmentUnit.half),
  'polo': (4, ActivityMatchSegmentUnit.chukker),
};

void main() {
  final matchTypes = ActivityTypeCatalog.all
      .where((type) => type.livePageFamily == ActivityLivePageFamily.match)
      .toList();

  test('比赛活动的赛制与原型两张表一一对应', () {
    for (final type in matchTypes) {
      final structure = type.matchStructure;
      final expected = _periodIds[type.id];
      if (_roundIds.contains(type.id)) {
        expect(
          structure.format,
          ActivityMatchFormat.rounds,
          reason: '${type.id} 应按回合计时',
        );
        expect(structure.segmentCount, 5, reason: type.id);
        expect(structure.segmentUnit, isNull, reason: type.id);
      } else if (expected != null) {
        expect(
          structure.format,
          ActivityMatchFormat.periods,
          reason: '${type.id} 应按分段计时',
        );
        expect(structure.segmentCount, expected.$1, reason: type.id);
        expect(structure.segmentUnit, expected.$2, reason: type.id);
      } else {
        expect(
          structure.format,
          ActivityMatchFormat.continuous,
          reason: '${type.id} 没有分节结构，不能编造段数',
        );
      }
    }
  });

  test('原型表里的每个项目都在目录中，且没有多出来的分段配置', () {
    final ids = matchTypes.map((type) => type.id).toSet();
    expect(ids, containsAll(_roundIds));
    expect(ids, containsAll(_periodIds.keys));

    final configured = matchTypes
        .where((type) => type.matchStructure.format != ActivityMatchFormat.continuous)
        .map((type) => type.id)
        .toSet();
    expect(configured, {..._roundIds, ..._periodIds.keys});
  });

  test('卡波耶拉是连续 roda，不属于回合制', () {
    final capoeira = ActivityTypeCatalog.findById('capoeira');
    expect(capoeira, isNotNull);
    expect(capoeira!.livePageFamily, ActivityLivePageFamily.match);
    expect(capoeira.matchStructure.format, ActivityMatchFormat.continuous);
  });

  test('非比赛家族保持连续计时默认值', () {
    for (final type in ActivityTypeCatalog.all) {
      if (type.livePageFamily == ActivityLivePageFamily.match) continue;
      expect(
        type.matchStructure.format,
        ActivityMatchFormat.continuous,
        reason: type.id,
      );
      expect(type.matchStructure.segmentCount, 0, reason: type.id);
    }
  });
}
