import 'package:flutter/material.dart';

import '../../data/models/mapa.dart';

/// Mapa 页的纯 UI 数据层。
///
/// 当前默认使用设计原型（bynd-app.vercel.app · MapaNovo，Clara 演示场景）
/// 的演示数据，页面 1:1 还原原型运行效果。接真实后端时只需新增一个
/// `MapaContent.fromOverview(MapaOverview)` 构造函数并替换 `MapaPage.content`，
/// 页面与组件不需要改动。
///
/// 文案全部走 [MapaCopy] 的模板 key + 参数，服务端/数据层不下发整句，
/// 便于 pt-BR / en / zh 三语一致。

// ── 数据模型 ────────────────────────────────────────────────────────────────

class MapaContent {
  const MapaContent({
    required this.heroScore,
    required this.heroTime,
    required this.heroMatching,
    required this.heroTotal,
    required this.heroThreshold,
    required this.reminderTime,
    required this.confirmedCount,
    required this.patterns,
    required this.testing,
    required this.forecasts,
    required this.earlySignal,
    required this.previewPoints,
    this.focusRelationshipId,
    this.headlineText,
    this.evidenceText,
    this.diarySubText,
    this.explainQuestionText,
    this.explainAnswerText,
    this.explainFollowups = const <String>[],
    this.reminderSet = false,
    this.isPreliminary = false,
    this.mindBody = const <MapaMindBodyPoint>[],
    this.daysObserved = 0,
    this.discoveries = const <MapaDiscoveryCard>[],
    this.locked = false,
    this.lockedDiscoveryCount = 0,
    this.lockedPatternCount = 0,
    this.lockedSignalCount = 0,
  });

  /// 0-10 的当日主导模式评分（原型「7 em 10」）。
  final int heroScore;
  final String heroTime;
  final int heroMatching;
  final int heroTotal;
  final int heroThreshold;

  /// 「Lembrar às 22h30」的建议提醒时间。
  final String reminderTime;
  final int confirmedCount;

  final List<MapaPattern> patterns;
  final List<MapaTesting> testing;
  final List<MapaForecast> forecasts;
  final MapaEarlySignal? earlySignal;

  /// 健康面板摘要卡里的散点预览点（x=入睡时刻, y=恢复分）。
  final List<Offset> previewPoints;

  /// 接真实后端后由 [fromOverview] 填充：本地化整句与提醒所属关系。
  /// 演示数据这些字段为 null，页面回退到 [MapaCopy] 的模板。
  final String? focusRelationshipId;
  final String? headlineText;
  final String? evidenceText;
  final String? diarySubText;
  final String? explainQuestionText;
  final String? explainAnswerText;
  final List<String> explainFollowups;
  final bool reminderSet;

  /// 后端 `focus_pattern.state` 不是 confirmed（或整个对象缺失）时为 true：
  /// Hero / Hoje à noite 照常显示，但徽章、说明行与卡片都要标 PRELIMINAR。
  final bool isPreliminary;

  /// Free 用户：页面保留入口，但内容锁定，只能看到订阅提示与真实规模数字。
  final bool locked;
  final int lockedDiscoveryCount;
  final int lockedPatternCount;
  final int lockedSignalCount;

  /// 04/12 改版新增：14 天轨迹、观察天数与全部可展示发现。
  final List<MapaMindBodyPoint> mindBody;
  final int daysObserved;
  final List<MapaDiscoveryCard> discoveries;

  /// 是否有一个能算出真实比值的分数（有样本且有可信作息时刻）。
  /// 只决定数字位显示分数还是破折号，不再控制 Hero 是否显示。
  bool get hasFocusPattern => heroTime.isNotEmpty && heroTotal > 0;

  bool get isEmpty =>
      !hasFocusPattern &&
      patterns.isEmpty &&
      testing.isEmpty &&
      forecasts.isEmpty &&
      earlySignal == null &&
      discoveries.isEmpty &&
      mindBody.isEmpty;

  /// 把 `/mapa/overview` 的响应映射成页面数据。
  ///
  /// 后端已按 `Accept-Language` 下发本地化整句；[MapaCopy.t] 对未知 key
  /// 原样返回，所以这些句子可以直接放进 `titleKey` / `statusKey` 等字段，
  /// 不需要在前端再维护一套模板表。
  factory MapaContent.fromOverview(MapaOverview o) {
    final focus = o.focusPattern;
    final patterns = <MapaPattern>[];
    final testing = <MapaTesting>[];
    final discoveries = <MapaDiscoveryCard>[];
    for (final r in o.relationships) {
      if (r.state == 'insufficient' || r.title.isEmpty) continue;
      final effect = r.effect;
      final helpful = effect == null
          ? true
          : _metricFavorable(effect.metric, effect.value);
      final strength = r.occurrences == 0
          ? 0.0
          : (r.matches / r.occurrences).clamp(0.0, 1.0);
      String group;
      if (!r.isEstablished) {
        group = 'testing';
      } else if (effect == null) {
        // AI 关系没有逐条效应值：按方向归入 help，数值用吻合度 score，
        // 不能落到 neutral（旧逻辑会把左栏渲染成空白）。
        group = 'help';
      } else {
        group = helpful ? 'help' : 'weigh';
      }
      discoveries.add(
        MapaDiscoveryCard(
          id: r.id,
          title: r.title,
          icon: r.icon.isEmpty ? 'grafo' : r.icon,
          metricKey: _metricKey(effect?.metric),
          sourceKey: r.source.key,
          value: effect == null ? '' : _signed(effect.value),
          unit: effect == null || effect.unit == 'point' ? '' : effect.unit,
          matching: r.matches,
          total: r.occurrences,
          strength: strength,
          group: group,
          since: _shortDate(r.evidence.firstSeenAt),
          helpText: r.testing?.helpText ?? '',
          remaining: r.testing?.remainingOccurrences ?? 0,
        ),
      );
      if (r.isEstablished) {
        patterns.add(
          MapaPattern(
            titleKey: r.title,
            icon: r.icon.isEmpty ? 'grafo' : r.icon,
            metricKey: _metricKey(effect?.metric),
            value: effect == null ? '' : _signed(effect.value),
            unit: effect == null || effect.unit == 'point' ? '' : effect.unit,
            matching: r.matches,
            total: r.occurrences,
            since: _shortDate(r.evidence.firstSeenAt),
          ),
        );
      } else {
        testing.add(
          MapaTesting(
            titleKey: r.title,
            icon: r.icon.isEmpty ? 'raio' : r.icon,
            metricKey: _metricKey(effect?.metric),
            value: effect == null ? '' : _signed(effect.value),
            matching: r.matches,
            total: r.occurrences,
            statusKey: r.testing?.statusLabel ?? '',
            helpKey: r.testing?.helpText ?? '',
          ),
        );
      }
    }

    final forecasts = <MapaForecast>[
      for (final f in o.forecasts)
        MapaForecast(
          whenKey: f.whenText,
          titleKey: f.title,
          value: f.predictedValue == null ? '' : _signed(f.predictedValue!),
          unit: f.unit == 'point' ? '' : f.unit,
          conditionKey: f.condition,
          basisKey: f.basisText,
          icon: f.positive ? 'sol' : 'relo',
          positive: f.positive,
          preliminary: f.isPreliminary,
        ),
    ];

    MapaEarlySignal? early;
    final source = o.earlySignal;
    if (source != null && source.points.isNotEmpty) {
      final points = <MapaSignalPoint>[];
      var onset = 0;
      var symptom = source.points.length - 1;
      for (var i = 0; i < source.points.length; i++) {
        final p = source.points[i];
        final phase = p.phase == 'symptom'
            ? 'symptom'
            : (p.respiration > source.respirationRange.$2
                  ? 'before'
                  : 'normal');
        if (phase == 'before' && onset == 0) onset = i;
        if (phase == 'symptom' && symptom == source.points.length - 1) {
          symptom = i;
        }
        points.add(
          MapaSignalPoint(
            day: p.date.length >= 2
                ? p.date.substring(p.date.length - 2)
                : '${i + 1}',
            respiration: p.respiration,
            skinTemp: p.skinTemp,
            phase: phase,
          ),
        );
      }
      early = MapaEarlySignal(
        leadDays: source.leadDays,
        points: points,
        respirationRange: source.respirationRange,
        skinTempRange: source.skinTempRange,
        onsetIndex: onset,
        symptomIndex: symptom,
      );
    }

    // 散点预览用真实关系的强度/吻合度，不编造逐日点。
    final preview = <Offset>[
      for (var i = 0; i < o.relationships.length; i++)
        Offset(
          (i + 1) / (o.relationships.length + 1),
          o.relationships[i].occurrences == 0
              ? 0
              : o.relationships[i].matches / o.relationships[i].occurrences,
        ),
    ];

    return MapaContent(
      heroScore: focus?.score ?? 0,
      heroTime: focus?.heroTime ?? '',
      heroMatching: focus?.matching ?? 0,
      heroTotal: focus?.total ?? 0,
      heroThreshold: focus?.threshold.round() ?? 0,
      reminderTime: focus?.reminderTime ?? '',
      confirmedCount: o.maturity.establishedRelationshipCount,
      patterns: patterns,
      testing: testing,
      forecasts: forecasts,
      earlySignal: early,
      previewPoints: preview,
      focusRelationshipId: focus?.relationshipId,
      headlineText: focus?.headline,
      evidenceText: focus?.evidenceLine,
      diarySubText: focus?.journalHint,
      explainQuestionText: focus?.explainQuestion,
      explainAnswerText: focus?.explainAnswer,
      explainFollowups: focus?.explainFollowups ?? const <String>[],
      reminderSet: focus?.reminderSet ?? false,
      // 没有主导模式时也是「初步」，不能默认成 CONFIRMADO。
      isPreliminary: focus == null || focus.isPreliminary,
      mindBody: o.mindBody,
      daysObserved: o.maturity.daysWithBynd,
      discoveries: discoveries,
      locked: o.locked,
      lockedDiscoveryCount: o.lockedDiscoveryCount,
      lockedPatternCount: o.lockedRelationshipCount,
      lockedSignalCount: o.lockedSignalCount,
    );
  }

  static bool _metricFavorable(String metric, double value) => switch (metric) {
    'stress' || 'resting_heart_rate' || 'sleep_latency_minutes' => value < 0,
    _ => value > 0,
  };

  static String _metricKey(String? metric) => switch (metric) {
    'recovery' => 'metricRecovery',
    'sleep' || 'deep_sleep_minutes' => 'metricDeepSleep',
    'sleep_minutes' ||
    'sleep_latency_minutes' ||
    'sleep_debt_minutes' => 'metricSleep',
    'hrv' => 'metricHrv',
    'stress' => 'metricStress',
    'energy' => 'metricFocus',
    _ => '',
  };

  static String _signed(double value) {
    final rounded = value.round();
    if (rounded > 0) return '+$rounded';
    if (rounded < 0) return '−${rounded.abs()}';
    return '$rounded';
  }

  static String _shortDate(String? iso) {
    if (iso == null || iso.length < 10) return '';
    return iso.substring(0, 10);
  }
}

/// 04/12 改版「Suas descobertas」列表与双向条形图共用的数据项。
class MapaDiscoveryCard {
  const MapaDiscoveryCard({
    required this.id,
    required this.title,
    required this.icon,
    required this.metricKey,
    required this.sourceKey,
    required this.value,
    required this.unit,
    required this.matching,
    required this.total,
    required this.strength,
    required this.group,
    required this.since,
    required this.helpText,
    required this.remaining,
  });

  final String id;
  final String title;
  final String icon;
  final String metricKey;
  final String sourceKey;
  final String value;
  final String unit;
  final int matching;
  final int total;

  /// 0–1，真实「成立次数 / 观察次数」，决定条形长度。
  final double strength;

  /// help | weigh | testing | neutral
  final String group;
  final String since;
  final String helpText;
  final int remaining;

  int get score => total == 0 ? 0 : (matching / total * 10).round();
  bool get isTesting => group == 'testing';
  bool get isHelpful => group == 'help';
}

class MapaPattern {
  const MapaPattern({
    required this.titleKey,
    required this.icon,
    required this.metricKey,
    required this.value,
    required this.unit,
    required this.matching,
    required this.total,
    required this.since,
  });

  final String titleKey;
  final String icon;
  final String metricKey;
  final String value;
  final String unit;
  final int matching;
  final int total;
  final String since;
}

class MapaTesting {
  const MapaTesting({
    required this.titleKey,
    required this.icon,
    required this.metricKey,
    required this.value,
    required this.matching,
    required this.total,
    required this.statusKey,
    required this.helpKey,
  });

  final String titleKey;
  final String icon;
  final String metricKey;
  final String value;
  final int matching;
  final int total;
  final String statusKey;
  final String helpKey;
}

class MapaForecast {
  const MapaForecast({
    required this.whenKey,
    required this.titleKey,
    required this.value,
    required this.unit,
    required this.conditionKey,
    required this.basisKey,
    required this.icon,
    this.positive = false,
    this.preliminary = false,
  });

  final String whenKey;
  final String titleKey;
  final String value;
  final String unit;
  final String conditionKey;
  final String basisKey;
  final String icon;
  final bool positive;
  final bool preliminary;
}

class MapaSignalPoint {
  const MapaSignalPoint({
    required this.day,
    required this.respiration,
    required this.skinTemp,
    required this.phase,
  });

  final String day;
  final double respiration;
  final double skinTemp;

  /// normal | before | symptom
  final String phase;
}

class MapaEarlySignal {
  const MapaEarlySignal({
    required this.leadDays,
    required this.points,
    required this.respirationRange,
    required this.skinTempRange,
    required this.onsetIndex,
    required this.symptomIndex,
  });

  final int leadDays;
  final List<MapaSignalPoint> points;
  final (double, double) respirationRange;
  final (double, double) skinTempRange;
  final int onsetIndex;
  final int symptomIndex;
}

// ── 演示场景（Clara，取自原型 JS 的可见数字与文案） ──────────────────────────

abstract final class MapaDemoContent {
  static final MapaContent instance = MapaContent(
    heroScore: 7,
    heroTime: '23h15',
    heroMatching: 26,
    heroTotal: 37,
    heroThreshold: 70,
    reminderTime: '22h30',
    confirmedCount: 5,
    // 仅用于离线原型预览：取自 04/12 参考稿的 Clara 演示数字，
    // 真实用户永远走 fromOverview，不填充这些值。
    daysObserved: 37,
    mindBody: const [
      MapaMindBodyPoint(date: '2026-11-20', mind: 16, body: 84),
      MapaMindBodyPoint(date: '2026-11-21', mind: 22, body: 82),
      MapaMindBodyPoint(date: '2026-11-22', mind: 27, body: 80),
      MapaMindBodyPoint(date: '2026-11-23', mind: 33, body: 79),
      MapaMindBodyPoint(date: '2026-11-24', mind: 38, body: 76),
      MapaMindBodyPoint(date: '2026-11-25', mind: 42, body: 74),
      MapaMindBodyPoint(date: '2026-11-26', mind: 46, body: 71),
      MapaMindBodyPoint(date: '2026-11-27', mind: 49, body: 68),
      MapaMindBodyPoint(date: '2026-11-28', mind: 52, body: 64),
      MapaMindBodyPoint(date: '2026-11-29', mind: 55, body: 61),
      MapaMindBodyPoint(date: '2026-11-30', mind: 57, body: 56),
      MapaMindBodyPoint(date: '2026-12-01', mind: 59, body: 52),
      MapaMindBodyPoint(date: '2026-12-02', mind: 61, body: 48),
      MapaMindBodyPoint(date: '2026-12-03', mind: 63, body: 43),
    ],
    discoveries: const [
      MapaDiscoveryCard(
        id: 'demo_deitar',
        title: 'Deitar até 23h15',
        icon: 'lua',
        metricKey: 'metricRecovery',
        sourceKey: 'sleep_consistency',
        value: '',
        unit: '',
        matching: 7,
        total: 10,
        strength: 0.96,
        group: 'help',
        since: 'outubro',
        helpText: 'Um lembrete às 21h50',
        remaining: 0,
      ),
      MapaDiscoveryCard(
        id: 'demo_cafe',
        title: 'Café depois das 15h',
        icon: 'cafe',
        metricKey: 'metricDeepSleep',
        sourceKey: 'caffeine_timing',
        value: '−28',
        unit: 'min',
        matching: 3,
        total: 10,
        strength: 0.86,
        group: 'weigh',
        since: 'setembro',
        helpText: 'Último café até as 14h',
        remaining: 0,
      ),
      MapaDiscoveryCard(
        id: 'demo_vinho',
        title: 'Vinho no domingo',
        icon: 'taca',
        metricKey: 'metricRecovery',
        sourceKey: 'alcohol',
        value: '−21',
        unit: '',
        matching: 2,
        total: 10,
        strength: 0.6,
        group: 'weigh',
        since: 'outubro',
        helpText: 'Uma taça, e cedo',
        remaining: 0,
      ),
      MapaDiscoveryCard(
        id: 'demo_lutea',
        title: 'Fase lútea',
        icon: 'ciclo',
        metricKey: 'metricRecovery',
        sourceKey: 'cycle_phase',
        value: '−8',
        unit: '',
        matching: 5,
        total: 10,
        strength: 0.26,
        group: 'weigh',
        since: 'novembro',
        helpText: 'Pegue mais leve nesses dias',
        remaining: 0,
      ),
      MapaDiscoveryCard(
        id: 'demo_teste',
        title: 'Café à tarde tira o seu foco?',
        icon: 'cafe',
        metricKey: 'metricFocus',
        sourceKey: 'caffeine_timing',
        value: '',
        unit: '',
        matching: 8,
        total: 12,
        strength: 0.67,
        group: 'testing',
        since: 'novembro',
        helpText: 'Continue marcando no diário',
        remaining: 4,
      ),
      MapaDiscoveryCard(
        id: 'demo_treino',
        title: 'Treino à noite',
        icon: 'pes',
        metricKey: 'metricRecovery',
        sourceKey: 'training_load',
        value: '',
        unit: '',
        matching: 6,
        total: 12,
        strength: 0.5,
        group: 'neutral',
        since: '',
        helpText: 'Treine quando der',
        remaining: 0,
      ),
    ],
    previewPoints: const [
      Offset(0.08, 0.72),
      Offset(0.17, 0.56),
      Offset(0.26, 0.81),
      Offset(0.35, 0.42),
      Offset(0.44, 0.66),
      Offset(0.53, 0.3),
      Offset(0.62, 0.58),
      Offset(0.71, 0.24),
      Offset(0.8, 0.47),
      Offset(0.9, 0.18),
      Offset(0.96, 0.36),
    ],
    patterns: const [
      MapaPattern(
        titleKey: 'patternWine',
        icon: 'taca',
        metricKey: 'metricRecovery',
        value: '−21',
        unit: '',
        matching: 7,
        total: 9,
        since: '12 out',
      ),
      MapaPattern(
        titleKey: 'patternCaffeine',
        icon: 'cafe',
        metricKey: 'metricDeepSleep',
        value: '−28',
        unit: 'min',
        matching: 12,
        total: 15,
        since: '03 nov',
      ),
      MapaPattern(
        titleKey: 'patternFriday',
        icon: 'relo',
        metricKey: 'metricStress',
        value: '+18',
        unit: '',
        matching: 5,
        total: 7,
        since: '20 out',
      ),
      MapaPattern(
        titleKey: 'patternBedtime',
        icon: 'lua',
        metricKey: 'metricSleepScore',
        value: '+6',
        unit: '',
        matching: 26,
        total: 37,
        since: '08 set',
      ),
      MapaPattern(
        titleKey: 'patternLuteal',
        icon: 'ciclo',
        metricKey: 'metricRecovery',
        value: '−9',
        unit: '',
        matching: 3,
        total: 4,
        since: '16 set',
      ),
    ],
    testing: const [
      MapaTesting(
        titleKey: 'testFocus',
        icon: 'cafe',
        metricKey: 'metricFocus',
        value: '−10',
        matching: 8,
        total: 12,
        statusKey: 'testAlmost',
        helpKey: 'testHelpCaffeine',
      ),
      MapaTesting(
        titleKey: 'testWalk',
        icon: 'pes',
        metricKey: 'metricStressPeak',
        value: '−5',
        matching: 15,
        total: 18,
        statusKey: 'testGrowing',
        helpKey: 'testHelpWalk',
      ),
      MapaTesting(
        titleKey: 'testSteps',
        icon: 'corre',
        metricKey: 'metricStressPeak',
        value: '−13',
        matching: 21,
        total: 21,
        statusKey: 'testAlmost',
        helpKey: 'testHelpSteps',
      ),
    ],
    forecasts: const [
      MapaForecast(
        whenKey: 'forecastWhenTomorrow',
        titleKey: 'forecastRecoveryLikely',
        value: '74',
        unit: '',
        conditionKey: 'forecastCondBedtime',
        basisKey: 'forecastBasisNights',
        icon: 'sol',
        positive: true,
      ),
      MapaForecast(
        whenKey: 'forecastUntilDec',
        titleKey: 'forecastRecoveryLower',
        value: '−9',
        unit: '',
        conditionKey: 'forecastCondLuteal',
        basisKey: 'forecastBasisCycles',
        icon: 'ciclo',
      ),
      MapaForecast(
        whenKey: 'forecastFriday',
        titleKey: 'forecastStressPeak',
        value: '',
        unit: '',
        conditionKey: 'forecastCondFridays',
        basisKey: 'forecastBasisFridays',
        icon: 'relo',
      ),
      MapaForecast(
        whenKey: 'forecastMonday',
        titleKey: 'forecastRecoveryBelow',
        value: '',
        unit: '',
        conditionKey: 'forecastCondWine',
        basisKey: 'forecastBasisMondays',
        icon: 'taca',
      ),
    ],
    earlySignal: MapaEarlySignal(
      leadDays: 3,
      respirationRange: const (13.5, 16.0),
      skinTempRange: const (33.6, 34.6),
      onsetIndex: 7,
      symptomIndex: 10,
      points: const [
        MapaSignalPoint(
          day: '06',
          respiration: 14.6,
          skinTemp: 33.9,
          phase: 'normal',
        ),
        MapaSignalPoint(
          day: '07',
          respiration: 14.9,
          skinTemp: 34.0,
          phase: 'normal',
        ),
        MapaSignalPoint(
          day: '08',
          respiration: 14.7,
          skinTemp: 34.1,
          phase: 'normal',
        ),
        MapaSignalPoint(
          day: '09',
          respiration: 15.1,
          skinTemp: 34.0,
          phase: 'normal',
        ),
        MapaSignalPoint(
          day: '10',
          respiration: 14.8,
          skinTemp: 34.2,
          phase: 'normal',
        ),
        MapaSignalPoint(
          day: '11',
          respiration: 15.3,
          skinTemp: 34.3,
          phase: 'normal',
        ),
        MapaSignalPoint(
          day: '12',
          respiration: 16.2,
          skinTemp: 34.5,
          phase: 'before',
        ),
        MapaSignalPoint(
          day: '13',
          respiration: 17.2,
          skinTemp: 34.9,
          phase: 'before',
        ),
        MapaSignalPoint(
          day: '14',
          respiration: 17.6,
          skinTemp: 35.1,
          phase: 'before',
        ),
        MapaSignalPoint(
          day: '15',
          respiration: 17.1,
          skinTemp: 35.0,
          phase: 'before',
        ),
        MapaSignalPoint(
          day: '16',
          respiration: 16.9,
          skinTemp: 35.2,
          phase: 'symptom',
        ),
        MapaSignalPoint(
          day: '17',
          respiration: 16.4,
          skinTemp: 34.8,
          phase: 'symptom',
        ),
        MapaSignalPoint(
          day: '18',
          respiration: 15.6,
          skinTemp: 34.4,
          phase: 'normal',
        ),
        MapaSignalPoint(
          day: '19',
          respiration: 14.9,
          skinTemp: 34.1,
          phase: 'normal',
        ),
      ],
    ),
  );
}

// ── 文案（pt-BR / en / zh） ─────────────────────────────────────────────────

class MapaCopy {
  const MapaCopy._(this.lang);

  final String lang;

  static MapaCopy of(BuildContext context) {
    final code =
        Localizations.maybeLocaleOf(context)?.languageCode.toLowerCase() ??
        'pt';
    return MapaCopy._(switch (code) {
      'zh' => 'zh',
      'en' => 'en',
      _ => 'pt',
    });
  }

  String t(String key, [Map<String, String> params = const {}]) {
    final table = _strings[key];
    var text = table?[lang] ?? table?['pt'] ?? key;
    params.forEach((name, value) {
      text = text.replaceAll('{$name}', value);
    });
    return text;
  }

  /// "Uma quinta" / "One more" / "另有 1 项"，用于 Hero 说明行的计数短语。
  String ordinalPhrase(int confirmed, int testing) {
    if (testing <= 0) return '';
    final order = confirmed + 1;
    if (lang == 'zh') return '另有 $testing 项';
    if (lang == 'en') return testing == 1 ? 'One more' : '$testing more';
    const orders = [
      'primeira', 'segunda', 'terceira', 'quarta', 'quinta',
      'sexta', 'sétima', 'oitava', 'nona', 'décima',
    ];
    // 参考稿是「Uma quinta descoberta」：整句里的计数由 ordem 表达，
    // 不再重复一遍「Cinco quinta」。多项时用普通计数更自然。
    if (testing == 1 && order >= 1 && order <= orders.length) {
      return 'Uma ${orders[order - 1]}';
    }
    return 'Mais $testing';
  }
}

const Map<String, Map<String, String>> _strings = {
  'pageTitle': {'pt': 'Mapa', 'en': 'Mapa', 'zh': 'Mapa'},
  'heroBadge': {'pt': 'Confirmado', 'en': 'Confirmed', 'zh': '已确认'},
  // 样本不足时照常显示 Hero，但所有入口都必须显式写「初步」。
  'heroBadgePreliminary': {
    'pt': 'Preliminar',
    'en': 'Preliminary',
    'zh': '初步读数',
  },
  'discoveriesEmpty': {
    'pt': 'A BYND ainda está reunindo dias suficientes para mostrar descobertas confirmadas.',
    'en': 'BYND is still gathering enough days to show confirmed discoveries.',
    'zh': 'BYND 还在积累足够的天数，暂时没有已确认的发现。',
  },
  'preliminaryTag': {'pt': 'PRELIMINAR', 'en': 'PRELIMINARY', 'zh': '初步'},
  'preliminaryNoScore': {'pt': '—', 'en': '—', 'zh': '—'},
  'preliminaryHeadline': {
    'pt': 'Seu Mapa está começando a aparecer.',
    'en': 'Your Mapa is starting to take shape.',
    'zh': '你的 Mapa 正在成形。',
  },
  'preliminaryEvidence': {
    'pt':
        'Ainda há poucos registros para cravar um horário. Continue usando a pulseira e marcando no Diário.',
    'en':
        'There are not enough records yet to pin down a time. Keep wearing your band and logging in your Diary.',
    'zh': '目前记录还不足以确定作息时间。继续佩戴手环并记录日记，读数会逐步稳定。',
  },
  'preliminaryNote': {
    'pt': 'Leitura preliminar com {n} observações — pode mudar com mais dados.',
    'en':
        'Preliminary reading based on {n} observations — it may change as more data arrives.',
    'zh': '基于 {n} 次观察的初步读数，数据增多后可能变化。',
  },
  'preliminaryNoteNoData': {
    'pt': 'Leitura preliminar — ainda sem observações suficientes.',
    'en': 'Preliminary reading — not enough observations yet.',
    'zh': '初步读数——目前观察样本还不足。',
  },
  'preliminaryTonight': {
    'pt': 'Sugestão preliminar: o horário pode mudar com mais registros.',
    'en': 'Preliminary suggestion: the time may change as more records arrive.',
    'zh': '初步建议：随着记录增多，提醒时间可能调整。',
  },
  'preliminaryQuestion': {
    'pt': 'Por que essa leitura é preliminar?',
    'en': 'Why is this reading preliminary?',
    'zh': '为什么这是初步读数？',
  },
  'heroOutOf': {'pt': 'em 10 noites', 'en': 'out of 10 nights', 'zh': '/ 10 晚'},
  'heroKicker': {
    'pt': 'O QUE MAIS MEXE EM VOCÊ',
    'en': 'WHAT AFFECTS YOU MOST',
    'zh': '对你影响最大的因素',
  },
  'discoveries': {
    'pt': 'Outras descobertas',
    'en': 'Other discoveries',
    'zh': '其他发现',
  },
  'heroHeadline': {
    'pt': 'Deitar até {time} é o que mais recupera você.',
    'en': 'Going to bed by {time}, you wake up feeling better.',
    'zh': '在 {time} 前入睡，你醒来状态更好。',
  },
  'heroEvidence': {
    'pt':
        'Em {matching} das {total} noites em que você deitou até {time}, a recuperação do dia seguinte passou de {threshold}.',
    'en':
        'On {matching} of the {total} nights you went to bed by {time}, next-day recovery went above {threshold}.',
    'zh': '在 {total} 个于 {time} 前入睡的夜晚里，有 {matching} 晚次日恢复分超过 {threshold}。',
  },
  'tonight': {'pt': 'Hoje à noite', 'en': 'Tonight', 'zh': '今晚'},
  'remind': {
    'pt': 'Lembrar às {time}',
    'en': 'Remind me at {time}',
    'zh': '{time} 提醒我',
  },
  'reminderSet': {
    'pt': 'Lembrete às {time}',
    'en': 'Reminder set for {time}',
    'zh': '已设置 {time} 提醒',
  },
  'reminderSaved': {
    'pt': 'Combinado: hoje às {time} eu te aviso.',
    'en': 'Done: I will remind you today at {time}.',
    'zh': '好的，今天 {time} 我会提醒你。',
  },
  'why': {'pt': 'Por que {time}?', 'en': 'Why {time}?', 'zh': '为什么是 {time}？'},
  'diaryTitle': {'pt': 'Marcar no Diário', 'en': 'Log in Diary', 'zh': '记入日记'},
  'diarySub': {
    'pt': 'Quanto mais você marca, mais a BYND descobre',
    'en': 'Afternoon coffee and how your day went',
    'zh': '下午的咖啡，以及今天过得如何',
  },
  'patterns': {'pt': 'Seus padrões', 'en': 'Your patterns', 'zh': '你的模式'},
  'testing': {'pt': 'Em teste', 'en': 'In testing', 'zh': '验证中'},
  'forecasts': {'pt': 'O que vem aí', 'en': 'What is coming', 'zh': '接下来'},
  'earlyTitle': {
    'pt': 'Só a pulseira vê',
    'en': 'Only the band sees',
    'zh': '只有手环看得到',
  },
  'earlyHeadline': {
    'pt': 'Sua respiração subiu {n} dias antes da garganta arranhar.',
    'en': 'Your breathing rose {n} days before your throat got sore.',
    'zh': '你的呼吸率在喉咙不适前 {n} 天就升高了。',
  },
  'verTodos': {
    'pt': 'Ver todos ({n})',
    'en': 'See all ({n})',
    'zh': '查看全部（{n}）',
  },
  'verMenos': {'pt': 'Ver menos', 'en': 'See less', 'zh': '收起'},
  'confirmed': {'pt': 'confirmado', 'en': 'confirmed', 'zh': '已确认'},
  'testingState': {
    'pt': 'testando {a} de {b}',
    'en': 'testing {a} of {b}',
    'zh': '已验证 {a}/{b}',
  },
  'since': {'pt': 'desde {d}', 'en': 'since {d}', 'zh': '自 {d}'},
  'evidenceLine': {
    'pt': '{a} de {b} ocorrências apoiaram este padrão',
    'en': '{a} of {b} occurrences supported this pattern',
    'zh': '{b} 次中有 {a} 次支持该模式',
  },
  // 模式标题
  'patternWine': {
    'pt': 'Vinho no domingo',
    'en': 'Wine on Sunday',
    'zh': '周日喝酒',
  },
  'patternCaffeine': {
    'pt': 'Café depois das 15h',
    'en': 'Coffee after 3pm',
    'zh': '15 点后喝咖啡',
  },
  'patternFriday': {
    'pt': 'Sexta às 14h é o seu pico de estresse',
    'en': 'Friday 2pm is your stress peak',
    'zh': '周五 14 点是压力峰值',
  },
  'patternBedtime': {
    'pt': 'Deitar entre 22h45 e 23h15',
    'en': 'Bedtime between 22:45 and 23:15',
    'zh': '22:45–23:15 之间入睡',
  },
  'patternLuteal': {
    'pt': 'Na fase lútea, a recuperação cai',
    'en': 'Recovery dips in the luteal phase',
    'zh': '黄体期恢复分下降',
  },
  // 影响维度
  'metricRecovery': {'pt': 'na recuperação', 'en': 'in recovery', 'zh': '恢复分'},
  'metricDeepSleep': {
    'pt': 'no sono profundo',
    'en': 'in deep sleep',
    'zh': '深睡时长',
  },
  'metricSleep': {'pt': 'no sono', 'en': 'in sleep', 'zh': '睡眠时长'},
  'metricHrv': {'pt': 'na VFC', 'en': 'in HRV', 'zh': 'HRV'},
  'metricStress': {'pt': 'no estresse', 'en': 'in stress', 'zh': '压力'},
  'metricStressPeak': {
    'pt': 'no pico de estresse',
    'en': 'in peak stress',
    'zh': '压力峰值',
  },
  'metricSleepScore': {
    'pt': 'na nota do sono',
    'en': 'in sleep score',
    'zh': '睡眠评分',
  },
  'metricFocus': {'pt': 'no foco', 'en': 'in focus', 'zh': '专注度'},
  // 试验
  'testFocus': {
    'pt': 'Café à tarde tira o foco?',
    'en': 'Does afternoon coffee hurt focus?',
    'zh': '下午咖啡影响专注吗？',
  },
  'testWalk': {
    'pt': 'Caminhar após o almoço acalma?',
    'en': 'Does a post-lunch walk calm you down?',
    'zh': '午饭后散步能放松吗？',
  },
  'testSteps': {
    'pt': '8 mil passos baixam o estresse?',
    'en': 'Do 8k steps lower stress?',
    'zh': '8000 步能降压力吗？',
  },
  'testAlmost': {
    'pt': 'Quase confirmado',
    'en': 'Almost confirmed',
    'zh': '接近确认',
  },
  'testGrowing': {
    'pt': 'Ganhando força',
    'en': 'Gaining strength',
    'zh': '证据增强',
  },
  'testHelpCaffeine': {
    'pt': 'Quando tomar café depois das 15h, marque no Diário.',
    'en': 'Log it in your Diary whenever you have coffee after 3pm.',
    'zh': '15 点后喝咖啡时，记到日记里。',
  },
  'testHelpWalk': {
    'pt': 'Caminhe 10 minutos depois do almoço.',
    'en': 'Walk for 10 minutes after lunch.',
    'zh': '午饭后走 10 分钟。',
  },
  'testHelpSteps': {
    'pt': 'Nos dias de escritório, tente chegar a 8 mil passos.',
    'en': 'On office days, try to reach 8k steps.',
    'zh': '坐办公室的日子，试着走到 8000 步。',
  },
  // 预测
  'forecastWhenTomorrow': {
    'pt': 'Amanhã, terça',
    'en': 'Tomorrow, Tuesday',
    'zh': '明天，周二',
  },
  'forecastUntilDec': {
    'pt': 'Até 12 dez',
    'en': 'Until 12 Dec',
    'zh': '至 12 月 12 日',
  },
  'forecastFriday': {
    'pt': 'Sexta, 04/12 · 14h',
    'en': 'Friday, 04/12 · 2pm',
    'zh': '周五 04/12 · 14 点',
  },
  'forecastMonday': {
    'pt': 'Segunda, 07/12',
    'en': 'Monday, 07/12',
    'zh': '周一 07/12',
  },
  'forecastRecoveryLikely': {
    'pt': 'Recuperação provável',
    'en': 'Likely recovery',
    'zh': '预计恢复分',
  },
  'forecastRecoveryLower': {
    'pt': 'Recuperação mais baixa',
    'en': 'Lower recovery',
    'zh': '恢复分偏低',
  },
  'forecastStressPeak': {
    'pt': 'Pico de estresse provável',
    'en': 'Likely stress peak',
    'zh': '预计压力峰值',
  },
  'forecastRecoveryBelow': {
    'pt': 'Recuperação abaixo do normal',
    'en': 'Recovery below normal',
    'zh': '恢复分低于平常',
  },
  'forecastCondBedtime': {
    'pt': 'se você deitar até as 23h15 hoje',
    'en': 'if you go to bed by 23:15 tonight',
    'zh': '若今晚 23:15 前入睡',
  },
  'forecastCondLuteal': {'pt': 'fase lútea', 'en': 'luteal phase', 'zh': '黄体期'},
  'forecastCondFridays': {
    'pt': 'aconteceu em 4 de 6 sextas',
    'en': 'happened on 4 of 6 Fridays',
    'zh': '6 个周五中 4 次出现',
  },
  'forecastCondWine': {
    'pt': 'se houver vinho no domingo',
    'en': 'if there is wine on Sunday',
    'zh': '若周日喝酒',
  },
  'forecastBasisNights': {
    'pt': '26 de 37 noites',
    'en': '26 of 37 nights',
    'zh': '37 晚中 26 晚',
  },
  'forecastBasisCycles': {
    'pt': '3 de 4 ciclos',
    'en': '3 of 4 cycles',
    'zh': '4 个周期中 3 次',
  },
  'forecastBasisFridays': {
    'pt': '4 de 6 sextas',
    'en': '4 of 6 Fridays',
    'zh': '6 个周五中 4 次',
  },
  'forecastBasisMondays': {
    'pt': '5 de 7 segundas',
    'en': '5 of 7 Mondays',
    'zh': '7 个周一中 5 次',
  },
  // Atlas 解释对话（原型 u 对象）
  'explainTitle': {
    'pt': 'Por que 23h15?',
    'en': 'Why 23:15?',
    'zh': '为什么是 23:15？',
  },
  'explainAnswer': {
    'pt':
        'É a hora de largar as telas e baixar a luz, para deitar até {time}. Deitando nesse horário, a recuperação do dia seguinte passou de {threshold} em {matching} de {total} noites.',
    'en':
        'It is time to put screens away and dim the lights so you can be in bed by {time}. On {matching} of {total} nights with that bedtime, next-day recovery went above {threshold}.',
    'zh':
        '这是放下屏幕、调暗灯光的时间，好让你在 {time} 前躺下。在 {total} 晚按这个时间入睡的记录里，有 {matching} 晚次日恢复分超过 {threshold}。',
  },
  'explainFollowup1': {
    'pt': 'Como desacelerar antes de deitar?',
    'en': 'How do I wind down before bed?',
    'zh': '睡前怎么放松下来？',
  },
  'explainFollowup1Answer': {
    'pt':
        'Às 22h30, telas longe e luz baixa. Cinco minutos de respiração lenta (4 s para entrar, 6 para sair) ajudam o corpo a desacelerar.',
    'en':
        'At 22:30, put screens away and dim the lights. Five minutes of slow breathing (4s in, 6s out) helps your body wind down.',
    'zh': '22:30 放下屏幕、调暗灯光。5 分钟慢呼吸（吸气 4 秒、呼气 6 秒）能帮助身体放松。',
  },
  'explainFollowup2': {
    'pt': 'Me guia numa pausa de 2 min',
    'en': 'Guide me through a 2-minute pause',
    'zh': '带我做 2 分钟放松',
  },
  'openAtlas': {
    'pt': 'Perguntar ao Atlas',
    'en': 'Ask Atlas',
    'zh': '问问 Atlas',
  },
  // 健康面板入口卡
  'panelTitle': {
    'pt': 'O que se repete',
    'en': 'What keeps repeating',
    'zh': '反复出现的规律',
  },
  'panelSubtitle': {
    'pt': 'Corpo cansado · mente estável',
    'en': 'Tired body · steady mind',
    'zh': '身体疲惫 · 头脑稳定',
  },
  'panelCount': {
    'pt': '{n} padrões confirmados',
    'en': '{n} confirmed patterns',
    'zh': '{n} 条已确认模式',
  },
  'panelHint': {
    'pt': 'Toque para ver as provas',
    'en': 'Tap to see the evidence',
    'zh': '点击查看证据',
  },
  'earlyLegendResp': {'pt': 'respiração', 'en': 'breathing', 'zh': '呼吸率'},
  'earlyLegendTemp': {'pt': 'temp. da pele', 'en': 'skin temp', 'zh': '皮温'},
  'earlySymptom': {'pt': 'garganta', 'en': 'sore throat', 'zh': '喉咙不适'},
  // 接真实 /mapa/overview 后的状态文案
  'mapaEmptyTitle': {
    'pt': 'O Mapa ainda está aprendendo',
    'en': 'Mapa is still learning',
    'zh': 'Mapa 还在学习中',
  },
  'mapaEmptyBody': {
    'pt':
        'Continue usando a pulseira. Assim que houver dias suficientes, seus padrões aparecem aqui.',
    'en':
        'Keep wearing your band. Once there are enough days, your patterns will appear here.',
    'zh': '继续佩戴手环，积累足够天数后，你的模式会出现在这里。',
  },
  'mapaError': {
    'pt': 'Não foi possível carregar o Mapa.',
    'en': 'Could not load Mapa.',
    'zh': 'Mapa 加载失败。',
  },
  'mapaRetry': {'pt': 'Tentar novamente', 'en': 'Try again', 'zh': '重试'},
  // Free 用户的 Mapa 整页锁定提示。
  'mapaLockedTitle': {
    'pt': 'Seu Mapa está protegido',
    'en': 'Your Mapa is locked',
    'zh': '你的 Mapa 已锁定',
  },
  'mapaLockedBody': {
    'pt':
        'A BYND cruza seus dados de sono, corpo e diário para encontrar padrões. Assine o BYND ONE para ver suas descobertas.',
    'en':
        'BYND crosses your sleep, body and diary data to find patterns. Subscribe to BYND ONE to see your discoveries.',
    'zh': 'BYND 会交叉你的睡眠、身体和日记数据来发现模式。订阅 BYND ONE 后即可查看。',
  },
  'mapaLockedBadge': {
    'pt': 'BYND ONE',
    'en': 'BYND ONE',
    'zh': 'BYND ONE',
  },
  'mapaLockedCta': {
    'pt': 'Ver planos',
    'en': 'View plans',
    'zh': '查看套餐',
  },
  'mapaLockedLater': {
    'pt': 'Agora não',
    'en': 'Not now',
    'zh': '暂不开通',
  },
  'mapaLockedSummary': {
    'pt': 'A BYND já cruzou {signals} sinais e encontrou {discoveries} descobertas. Veja quantas, mas não quais.',
    'en': 'BYND has crossed {signals} signals and found {discoveries} discoveries. See how many, not which ones.',
    'zh': 'BYND 已交叉 {signals} 条信号，发现 {discoveries} 条结果。这里只显示数量，不显示内容。',
  },
  'mapaLockedDiscoveries': {
    'pt': 'descobertas',
    'en': 'discoveries',
    'zh': '条发现',
  },
  'mapaLockedPatterns': {
    'pt': 'padrões',
    'en': 'patterns',
    'zh': '个模式',
  },
  'mapaLockedSignals': {
    'pt': 'sinais observados',
    'en': 'signals seen',
    'zh': '条信号',
  },
  'mapaLockedHidden': {
    'pt': 'Detalhes bloqueados',
    'en': 'Locked details',
    'zh': '明细已锁定',
  },
  'whyGeneric': {
    'pt': 'Entenda esse padrão',
    'en': 'Understand this pattern',
    'zh': '了解这个模式',
  },
  'remindGeneric': {'pt': 'Lembrar', 'en': 'Remind me', 'zh': '提醒我'},
  'reminderSetGeneric': {
    'pt': 'Lembrete ativo',
    'en': 'Reminder on',
    'zh': '已开启提醒',
  },
  // ── 04/12 改版：主页面 ─────────────────────────────────────────────────
  'newHeroKicker': {
    'pt': 'Seu mapa · últimos {n} dias',
    'en': 'Your mapa · last {n} days',
    'zh': '你的 Mapa · 最近 {n} 天',
  },
  'newHeroHeadline': {
    'pt': 'A BYND achou {n} coisas que mexem na sua recuperação.',
    'en': 'BYND found {n} things that affect your recovery.',
    'zh': 'BYND 发现了 {n} 件影响你恢复的事。',
  },
  'newHeroBodyNoTesting': {
    'pt':
        'Ela cruzou seu sono, seus treinos e o que você marcou no diário. Novas descobertas aparecem quando há evidências suficientes.',
    'en':
        'It crossed your sleep, workouts and diary entries. New discoveries appear when there is enough evidence.',
    'zh': '它交叉了你的睡眠、训练和日记记录。证据足够时会出现新的发现。',
  },
  'newHeroBody': {
    'pt':
        'Ela cruzou seu sono, seus treinos e o que você marcou no diário. {ordinal} descoberta ainda está em teste.',
    'en':
        'It crossed your sleep, workouts and diary entries. {ordinal} discovery is still being tested.',
    'zh': '它交叉了你的睡眠、训练和日记记录。{ordinal} 项发现仍在验证中。',
  },
  'bodyMind': {'pt': 'Corpo e mente', 'en': 'Body and mind', 'zh': '身体与头脑'},
  'bodyMindOverload': {
    'pt': 'Você está saindo do equilíbrio e indo em direção à sobrecarga.',
    'en': 'You are moving away from balance and toward overload.',
    'zh': '你正在偏离平衡，走向超负荷。',
  },
  'bodyMindOverloadSub': {
    'pt':
        'Nas últimas duas semanas, sua mente ficou mais pressionada e o corpo foi perdendo recuperação. Hoje, o dia pede leveza.',
    'en':
        'Over the last two weeks your mind has been under more pressure and your body has been losing recovery. Today calls for lightness.',
    'zh': '过去两周你的头脑压力上升、身体恢复下降。今天适合放轻一点。',
  },
  'bodyMindBalance': {
    'pt': 'Corpo e mente estão perto do equilíbrio.',
    'en': 'Body and mind are close to balance.',
    'zh': '身体与头脑接近平衡。',
  },
  'bodyMindBalanceSub': {
    'pt':
        'Nos últimos dias, pressão e recuperação ficaram próximas do seu normal. Continue marcando no diário para ver o que faz diferença.',
    'en':
        'Recently, pressure and recovery stayed close to your normal. Keep logging in your diary to see what makes a difference.',
    'zh': '最近压力与恢复都接近你的平常水平。继续记录日记，看看什么会带来变化。',
  },
  'bodyMindReturn': {
    'pt': 'Você está voltando ao equilíbrio.',
    'en': 'You are coming back into balance.',
    'zh': '你正在回到平衡。',
  },
  'bodyMindReturnSub': {
    'pt':
        'A pressão na mente está diminuindo e o corpo está recuperando espaço. O caminho das últimas duas semanas mostra essa mudança.',
    'en':
        'Mental pressure is easing and your body is recovering ground. The last two weeks show that shift.',
    'zh': '头脑压力在下降，身体正在恢复。过去两周的轨迹显示了这一变化。',
  },
  'chartEquilibrium': {
    'pt': 'EQUILÍBRIO',
    'en': 'BALANCE',
    'zh': '平衡',
  },
  'chartOverload': {'pt': 'SOBRECARGA', 'en': 'OVERLOAD', 'zh': '超负荷'},
  'chartTop': {
    'pt': 'Corpo recuperado',
    'en': 'Body recovered',
    'zh': '身体已恢复',
  },
  'chartBottom': {'pt': 'Corpo cansado', 'en': 'Body tired', 'zh': '身体疲惫'},
  'chartLeft': {'pt': 'Mente leve', 'en': 'Light mind', 'zh': '头脑轻松'},
  'chartRight': {
    'pt': 'Mente sob pressão',
    'en': 'Mind under pressure',
    'zh': '头脑承压',
  },
  'chartDrag': {
    'pt': 'Arraste para ver cada dia',
    'en': 'Drag to see each day',
    'zh': '拖动查看每一天',
  },
  'chartDaysAgo': {'pt': 'há {n} dias', 'en': '{n} days ago', 'zh': '{n} 天前'},
  'mindLabel': {'pt': 'mente', 'en': 'mind', 'zh': '头脑'},
  'bodyLabel': {'pt': 'corpo', 'en': 'body', 'zh': '身体'},
  'discoveriesV2': {
    'pt': 'Suas descobertas',
    'en': 'Your discoveries',
    'zh': '你的发现',
  },
  'discoveriesSub': {
    'pt':
        'O que mais ajuda e o que mais pesa no seu corpo, do maior para o menor efeito.',
    'en':
        'What helps and what weighs on your body, from the strongest to the weakest effect.',
    'zh': '哪些最有帮助、哪些负担最大，按影响从大到小排列。',
  },
  'verTodas': {'pt': 'Ver todas', 'en': 'See all', 'zh': '查看全部'},
  'labelPesa': {'pt': 'PESA', 'en': 'WEIGHS', 'zh': '负担'},
  'labelAjuda': {'pt': 'AJUDA', 'en': 'HELPS', 'zh': '帮助'},
  'barOutOf': {'pt': 'em {n}', 'en': 'of {n}', 'zh': '共 {n}'},
  'statusHelpVery': {
    'pt': 'AJUDA MUITO',
    'en': 'HELPS A LOT',
    'zh': '帮助很大',
  },
  'statusWeighVery': {
    'pt': 'PESA MUITO',
    'en': 'WEIGHS A LOT',
    'zh': '负担很大',
  },
  'statusWeigh': {'pt': 'PESA', 'en': 'WEIGHS', 'zh': '有负担'},
  'statusWeighLittle': {
    'pt': 'PESA POUCO',
    'en': 'WEIGHS A LITTLE',
    'zh': '负担较小',
  },
  'statusTesting': {'pt': 'EM TESTE', 'en': 'IN TESTING', 'zh': '验证中'},
  'statusNeutral': {
    'pt': 'NÃO FEZ DIFERENÇA',
    'en': 'NO DIFFERENCE',
    'zh': '没有差异',
  },
  'biggestDiscovery': {
    'pt': 'Maior descoberta',
    'en': 'Biggest discovery',
    'zh': '最大发现',
  },
  'missingDays': {'pt': 'FALTAM {n} DIAS', 'en': '{n} DAYS LEFT', 'zh': '还差 {n} 天'},
  'byBedtime': {'pt': 'deitando até {time}', 'en': 'in bed by {time}', 'zh': '{time} 前入睡'},
  'comoFunciona': {
    'pt': 'Como funciona',
    'en': 'How it works',
    'zh': '如何运作',
  },
  'abrirDiario': {'pt': 'Abrir o diário', 'en': 'Open diary', 'zh': '打开日记'},
  'in3Steps': {'pt': 'EM 3 PASSOS', 'en': 'IN 3 STEPS', 'zh': '三个步骤'},
  'step1Title': {
    'pt': 'A pulseira mede',
    'en': 'The band measures',
    'zh': '手环测量',
  },
  'step1Body': {
    'pt':
        'Sono, batimentos, variação dos batimentos, estresse e temperatura, 24 horas por dia.',
    'en': 'Sleep, heart rate, HRV, stress and temperature, 24 hours a day.',
    'zh': '睡眠、心率、心率变异、压力和体温，全天 24 小时。',
  },
  'step2Title': {
    'pt': 'Você marca no diário',
    'en': 'You log in the diary',
    'zh': '你记入日记',
  },
  'step2Body': {
    'pt':
        'Café, álcool, treino, hora de dormir. Tudo que pode estar por trás de como você se sente.',
    'en': 'Coffee, alcohol, workouts, bedtime. Everything that may explain how you feel.',
    'zh': '咖啡、酒精、训练、入睡时间，以及所有可能影响你状态的事。',
  },
  'step3Title': {
    'pt': 'A BYND cruza tudo',
    'en': 'BYND connects everything',
    'zh': 'BYND 交叉分析',
  },
  'step3Body': {
    'pt':
        'Quando algo se repete e sempre muda seu corpo do mesmo jeito, vira uma descoberta.',
    'en': 'When something repeats and always changes your body the same way, it becomes a discovery.',
    'zh': '当某件事反复出现，并且总是以相同方式影响你的身体，就成为一项发现。',
  },
  'fromTestToCertainty': {
    'pt': 'DO TESTE À CERTEZA',
    'en': 'FROM TEST TO CERTAINTY',
    'zh': '从验证到确认',
  },
  'testingCard': {'pt': 'EM TESTE', 'en': 'IN TESTING', 'zh': '验证中'},
  'confirmedCard': {'pt': 'CONFIRMADA', 'en': 'CONFIRMED', 'zh': '已确认'},
  'testingCardBody': {
    'pt': 'A BYND ainda está observando. Precisa de mais dias.',
    'en': 'BYND is still observing. It needs more days.',
    'zh': 'BYND 仍在观察，还需要更多天数。',
  },
  'confirmedCardBody': {
    'pt': 'Se repetiu o bastante para ser confiável.',
    'en': 'It repeated enough times to be reliable.',
    'zh': '重复次数足够，结果可信。',
  },
  'howToReadBars': {
    'pt': 'COMO LER AS BARRAS',
    'en': 'HOW TO READ THE BARS',
    'zh': '如何阅读条形图',
  },
  'barRight': {
    'pt': 'Para a direita · ajuda o seu corpo',
    'en': 'To the right · helps your body',
    'zh': '向右 · 对身体有帮助',
  },
  'barLeft': {
    'pt': 'Para a esquerda · pesa no seu corpo',
    'en': 'To the left · weighs on your body',
    'zh': '向左 · 对身体是负担',
  },
  'barSize': {
    'pt': 'Quanto maior a barra · maior o efeito',
    'en': 'The longer the bar · the stronger the effect',
    'zh': '条形越长 · 影响越大',
  },
  'moreYouLog': {
    'pt': 'Quanto mais você marca, mais a BYND descobre.',
    'en': 'The more you log, the more BYND discovers.',
    'zh': '你记录得越多，BYND 发现得越多。',
  },
  'lessThanMinute': {
    'pt': 'Leva menos de um minuto por dia.',
    'en': 'It takes less than a minute a day.',
    'zh': '每天不到一分钟。',
  },
  // ── 04/12 改版：全部发现与详情 ─────────────────────────────────────────
  'allDiscoveriesTitle': {
    'pt': 'Tudo o que a BYND já descobriu sobre você.',
    'en': 'Everything BYND has discovered about you.',
    'zh': 'BYND 迄今对你的所有发现。',
  },
  'allDiscoveriesSub': {
    'pt': '{n} confirmadas e {m} em teste, a partir dos seus últimos {d} dias.',
    'en': '{n} confirmed and {m} in testing, based on your last {d} days.',
    'zh': '{n} 项已确认、{m} 项验证中，基于最近 {d} 天。',
  },
  'chipTodas': {'pt': 'Todas', 'en': 'All', 'zh': '全部'},
  'chipAjudam': {'pt': 'Ajudam', 'en': 'Help', 'zh': '有帮助'},
  'chipPesam': {'pt': 'Pesam', 'en': 'Weigh', 'zh': '有负担'},
  'chipEmTeste': {'pt': 'Em teste', 'en': 'In testing', 'zh': '验证中'},
  'groupHelp': {'pt': 'TE AJUDAM', 'en': 'THEY HELP YOU', 'zh': '对你有帮助'},
  'groupWeigh': {'pt': 'PESAM', 'en': 'THEY WEIGH ON YOU', 'zh': '对你有负担'},
  'groupTesting': {'pt': 'EM TESTE', 'en': 'IN TESTING', 'zh': '验证中'},
  'groupNeutral': {
    'pt': 'NÃO FEZ DIFERENÇA',
    'en': 'NO DIFFERENCE',
    'zh': '没有差异',
  },
  'scoreOut': {'pt': 'em 10', 'en': 'out of 10', 'zh': '/ 10'},
  'sinceShort': {'pt': 'desde {d}', 'en': 'since {d}', 'zh': '自 {d}'},
  'testingDay': {
    'pt': 'dia {a} de {b} · faltam {n} dias',
    'en': 'day {a} of {b} · {n} days left',
    'zh': '第 {a} 天 / 共 {b} 天 · 还差 {n} 天',
  },
  'neutralBody': {
    'pt': 'Testado por {n} dias. Seu sono não mudou.',
    'en': 'Tested for {n} days. Your sleep did not change.',
    'zh': '测试了 {n} 天，你的睡眠没有变化。',
  },
  'detailGoodBad': {
    'pt': 'Noites boas × ruins',
    'en': 'Good nights × bad nights',
    'zh': '好夜晚 × 差夜晚',
  },
  'detailGood': {'pt': 'boas', 'en': 'good', 'zh': '好'},
  'detailBad': {'pt': 'ruins', 'en': 'bad', 'zh': '差'},
  'detailWhatToDo': {'pt': 'O que fazer', 'en': 'What to do', 'zh': '可以怎么做'},
  'detailPartial': {
    'pt': 'Resultado parcial: {a} de {b} dias já medidos.',
    'en': 'Partial result: {a} of {b} days measured.',
    'zh': '阶段性结果：已测量 {a} / {b} 天。',
  },
  'detailMoreGood': {
    'pt': 'Com isso, você tem {n} noites boas a mais em cada 10.',
    'en': 'With this, you have {n} more good nights out of 10.',
    'zh': '这样每 10 晚会多 {n} 个好夜晚。',
  },
  'detailConfirmedSince': {
    'pt': 'Confirmada desde {d} · {n} noites medidas',
    'en': 'Confirmed since {d} · {n} nights measured',
    'zh': '自 {d} 起确认 · 已测量 {n} 晚',
  },
  'detailTestingSince': {
    'pt': 'Em teste desde {d}',
    'en': 'In testing since {d}',
    'zh': '自 {d} 起验证中',
  },
  'detailExplain': {
    'pt': 'Em {a} de {b} observações, esse padrão apareceu junto com uma mudança de {metric}.',
    'en': 'In {a} of {b} observations, this pattern appeared together with a change in {metric}.',
    'zh': '在 {b} 次观察中有 {a} 次，这一模式伴随 {metric} 的变化出现。',
  },
  'combinado': {'pt': 'Combinado: {label}', 'en': 'Done: {label}', 'zh': '好的：{label}'},
  'hoje': {'pt': 'Hoje', 'en': 'Today', 'zh': '今天'},
  'howHero': {
    'pt': 'Ele descobre o que mexe no seu corpo.',
    'en': 'It discovers what affects your body.',
    'zh': '它会发现是什么在影响你的身体。',
  },
  'howIntro': {
    'pt':
        'Não são regras gerais. São padrões que aparecem no seu dia a dia, medidos em você.',
    'en': 'These are not general rules. They are patterns measured in your own day-to-day life.',
    'zh': '这不是通用规则，而是在你的日常生活中测得的模式。',
  },
  'detailReminder': {
    'pt': 'Lembrar às {time}',
    'en': 'Remind me at {time}',
    'zh': '{time} 提醒我',
  },
  'detailNoDifferenceCompare': {
    'pt':
        'Em {a} de {b} observações, esse padrão apareceu junto com uma mudança no seu corpo.',
    'en': 'In {a} of {b} observations, this pattern appeared together with a change in your body.',
    'zh': '在 {b} 次观察中有 {a} 次，这一模式伴随你身体的变化出现。',
  },
};
