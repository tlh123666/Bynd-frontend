import '../../../../core/network/json_read.dart';

/// `/mapa/overview` 与 `/mapa/relationships` 的响应体
/// （backend `internal/module/mapa/provider.go` 的 `response`）。
///
/// Mapa 是「跨指标、沿时间」的层：关系（谁影响谁）、发现（引擎确认了什么）、
/// 成熟度（数据够不够）。原型里的演示数字（Clara 场景）在这里一律没有——
/// 后端只给证据算出来的东西，缺数据时就是空列表加 forming 阶段，
/// 界面据此展示空态而不是编一个数。

class MapaOverview {
  const MapaOverview({
    required this.generatedAt,
    required this.currentState,
    required this.relationships,
    required this.displayRelationships,
    required this.latestDiscovery,
    required this.maturity,
    required this.dailySummaries,
    this.focusPattern,
    this.forecasts = const <MapaForecastItem>[],
    this.earlySignal,
    this.mindBody = const <MapaMindBodyPoint>[],
    this.locked = false,
    this.lockedDiscoveryCount = 0,
    this.lockedRelationshipCount = 0,
    this.lockedSignalCount = 0,
  });

  final String generatedAt;

  /// Free 用户的整页门控标记（后端 overview.ai.locked）。
  /// 页面仍可进入，但所有发现与轨迹保持锁定，并显示订阅提示。
  final bool locked;

  /// Free 态可公开的真实规模：来自后端确定性引擎，不含 AI 文案或明细。
  final int lockedDiscoveryCount;
  final int lockedRelationshipCount;
  final int lockedSignalCount;

  /// 四个维度的当天状态标签（sleep/recovery/energy/stress）。
  /// 后端给的是状态词（如 "good" / "attention"），不是 0–100 分。
  final Map<String, String> currentState;

  /// 全量关系（含 insufficient），页面自己按状态过滤。
  final List<MapaRelationship> relationships;

  /// 服务端挑好的前 7 条可展示关系。
  final List<MapaRelationship> displayRelationships;

  final MapaDiscovery? latestDiscovery;
  final MapaMaturity maturity;

  /// Premium 档的每日 AI 摘要；Free 请求没有这个字段。
  final List<String> dailySummaries;

  /// 设计原型 MapaNovo 新增的 3 个对象（后端 prototype.go 派生）。
  /// forming / free / 无主导模式时分别为 null / [] / null。
  final MapaFocusPattern? focusPattern;
  final List<MapaForecastItem> forecasts;
  final MapaEarlySignalData? earlySignal;

  /// 04/12 改版：最近 14 天的压力 / 恢复真实日级读数。
  final List<MapaMindBodyPoint> mindBody;

  factory MapaOverview.fromJson(Map<String, dynamic> json) {
    final state = json['current_state'];
    final discovery = json['latest_discovery'];
    final maturity = json['maturity'];
    final summaries = json['daily_summaries'];
    final focus = json['focus_pattern'];
    final signal = json['early_signal'];
    final ai = json['ai'] is Map ? (json['ai'] as Map).cast<String, dynamic>() : null;
    return MapaOverview(
      generatedAt: readString(json, 'generated_at'),
      currentState: state is Map
          ? state.cast<String, dynamic>().map(
              (key, value) => MapEntry(key, value?.toString() ?? ''),
            )
          : const <String, String>{},
      relationships: readObjectList(
        json,
        'relationships',
        MapaRelationship.fromJson,
      ),
      displayRelationships: readObjectList(
        json,
        'display_relationships',
        MapaRelationship.fromJson,
      ),
      latestDiscovery: discovery is Map
          ? MapaDiscovery.fromJson(discovery.cast<String, dynamic>())
          : null,
      maturity: maturity is Map
          ? MapaMaturity.fromJson(maturity.cast<String, dynamic>())
          : MapaMaturity.empty,
      dailySummaries: summaries is List
          ? summaries.map((item) => item?.toString() ?? '').toList()
          : const <String>[],
      focusPattern: focus is Map
          ? MapaFocusPattern.fromJson(focus.cast<String, dynamic>())
          : null,
      forecasts: readObjectList(json, 'forecasts', MapaForecastItem.fromJson),
      earlySignal: signal is Map
          ? MapaEarlySignalData.fromJson(signal.cast<String, dynamic>())
          : null,
      mindBody: readObjectList(json, 'mind_body', MapaMindBodyPoint.fromJson),
      locked: ai?['locked'] == true,
      lockedDiscoveryCount: readInt(ai ?? const <String, dynamic>{}, 'discovery_count'),
      lockedRelationshipCount: readInt(ai ?? const <String, dynamic>{}, 'relationship_count'),
      lockedSignalCount: readInt(ai ?? const <String, dynamic>{}, 'observed_signal_count'),
    );
  }
}

/// 一天的「Corpo e mente」读数。缺一天指标时对应值为 null，页面不补点。
class MapaMindBodyPoint {
  const MapaMindBodyPoint({
    required this.date,
    required this.mind,
    required this.body,
  });

  final String date;
  final double? mind;
  final double? body;

  factory MapaMindBodyPoint.fromJson(Map<String, dynamic> json) =>
      MapaMindBodyPoint(
        date: readString(json, 'date'),
        mind: readNullableDouble(json, 'mind'),
        body: readNullableDouble(json, 'body'),
      );
}

/// 关系条目（backend `RelationshipItem`）。
class MapaRelationship {
  const MapaRelationship({
    required this.id,
    required this.source,
    required this.target,
    required this.direction,
    required this.strength,
    required this.state,
    required this.confidence,
    required this.evidence,
    this.title = '',
    this.icon = '',
    this.effect,
    this.testing,
    this.aiGenerated = false,
  });

  final String id;
  final MapaNode source;
  final MapaNode target;

  /// `positive` / `negative`：正向是「伴随升高」，负向是「伴随降低」，
  /// 都不是因果——文案层必须保持「关联」语气。
  final String direction;

  /// 0–1。界面不展示裸数字，只画强度条。
  final double strength;

  /// insufficient / emerging / established / intensifying。
  final String state;
  final String confidence;
  final MapaEvidence evidence;

  /// 后端按 Accept-Language 生成的可读标题（不是模板 key，直接展示）。
  final String title;
  final String icon;
  final MapaEffect? effect;
  final MapaTestingBlock? testing;
  final bool aiGenerated;

  /// 「n de m vezes」的 n。不足门槛的条目两个数都很小，界面据此弱化。
  int get matches => evidence.matchingOccurrences;
  int get occurrences => evidence.occurrences;

  bool get isEstablished => state == 'established' || state == 'intensifying';

  factory MapaRelationship.fromJson(Map<String, dynamic> json) {
    final source = json['source'];
    final target = json['target'];
    final evidence = json['evidence'];
    final effect = json['effect'];
    final testing = json['testing'];
    return MapaRelationship(
      id: readString(json, 'id'),
      source: source is Map
          ? MapaNode.fromJson(source.cast<String, dynamic>())
          : const MapaNode(key: '', name: '', category: ''),
      target: target is Map
          ? MapaNode.fromJson(target.cast<String, dynamic>())
          : const MapaNode(key: '', name: '', category: ''),
      direction: readString(json, 'direction'),
      strength: readNullableDouble(json, 'strength') ?? 0,
      state: readString(json, 'state'),
      confidence: readString(json, 'confidence'),
      evidence: evidence is Map
          ? MapaEvidence.fromJson(evidence.cast<String, dynamic>())
          : MapaEvidence.empty,
      title: readString(json, 'title'),
      icon: readString(json, 'icon'),
      effect: effect is Map
          ? MapaEffect.fromJson(effect.cast<String, dynamic>())
          : null,
      testing: testing is Map
          ? MapaTestingBlock.fromJson(testing.cast<String, dynamic>())
          : null,
      aiGenerated: readBool(json, 'ai_generated'),
    );
  }
}

class MapaNode {
  const MapaNode({
    required this.key,
    required this.name,
    required this.category,
  });

  final String key;

  /// 后端已把下划线换成空格；界面只做首字母大写。
  final String name;
  final String category;

  factory MapaNode.fromJson(Map<String, dynamic> json) {
    return MapaNode(
      key: readString(json, 'key'),
      name: readString(json, 'name'),
      category: readString(json, 'category'),
    );
  }

  /// 展示名：`short sleep` → `Short sleep`。
  String get label {
    if (name.isEmpty) return key;
    return name[0].toUpperCase() + name.substring(1);
  }
}

class MapaEvidence {
  const MapaEvidence({
    required this.occurrences,
    required this.matchingOccurrences,
    required this.periodDays,
    required this.firstSeenAt,
    required this.lastSeenAt,
    this.targetOccurrences = 0,
  });

  final int occurrences;
  final int matchingOccurrences;
  final int periodDays;
  final String? firstSeenAt;
  final String? lastSeenAt;

  /// 真正达到 confirmed 所需的观测次数（后端 mapaConfirmTarget）。
  final int targetOccurrences;

  static const MapaEvidence empty = MapaEvidence(
    occurrences: 0,
    matchingOccurrences: 0,
    periodDays: 0,
    firstSeenAt: null,
    lastSeenAt: null,
  );

  factory MapaEvidence.fromJson(Map<String, dynamic> json) {
    return MapaEvidence(
      occurrences: readInt(json, 'occurrences'),
      matchingOccurrences: readInt(json, 'matching_occurrences'),
      periodDays: readInt(json, 'period_days'),
      firstSeenAt: readNullableString(json, 'first_seen_at'),
      lastSeenAt: readNullableString(json, 'last_seen_at'),
      targetOccurrences: readInt(json, 'target_occurrences'),
    );
  }
}

class MapaDiscovery {
  const MapaDiscovery({required this.id, required this.title});

  final String id;
  final String title;

  factory MapaDiscovery.fromJson(Map<String, dynamic> json) {
    return MapaDiscovery(
      id: readString(json, 'id'),
      title: readString(json, 'title'),
    );
  }
}

/// `/mapa/relationships` 列表响应：`{items, next_cursor}`。
class MapaRelationshipPage {
  const MapaRelationshipPage({required this.items, required this.nextCursor});

  final List<MapaRelationship> items;
  final String? nextCursor;

  factory MapaRelationshipPage.fromJson(Map<String, dynamic> json) {
    return MapaRelationshipPage(
      items: readObjectList(json, 'items', MapaRelationship.fromJson),
      nextCursor: readNullableString(json, 'next_cursor'),
    );
  }
}

class MapaMaturity {
  const MapaMaturity({
    required this.stage,
    required this.daysWithBynd,
    required this.observedSignalCount,
    required this.activeRelationshipCount,
    required this.establishedRelationshipCount,
  });

  /// `forming`（数据还不够）/ `mature`（可以给出可靠读数）。
  /// 原型里「O Mapa precisa de mais 4 semanas」的判断依据就是它。
  final String stage;
  final int daysWithBynd;
  final int observedSignalCount;
  final int activeRelationshipCount;
  final int establishedRelationshipCount;

  bool get isForming => stage != 'mature';

  static const MapaMaturity empty = MapaMaturity(
    stage: 'forming',
    daysWithBynd: 0,
    observedSignalCount: 0,
    activeRelationshipCount: 0,
    establishedRelationshipCount: 0,
  );

  factory MapaMaturity.fromJson(Map<String, dynamic> json) {
    return MapaMaturity(
      stage: readString(json, 'stage', fallback: 'forming'),
      daysWithBynd: readInt(json, 'days_with_bynd'),
      observedSignalCount: readInt(json, 'observed_signal_count'),
      activeRelationshipCount: readInt(json, 'active_relationship_count'),
      establishedRelationshipCount: readInt(
        json,
        'established_relationship_count',
      ),
    );
  }
}

// ── 设计原型 MapaNovo 的新对象（backend internal/module/mapa/prototype.go） ──

/// 关系的效果量，来自 evidence.TargetDelta 的真实观测均值。
class MapaEffect {
  const MapaEffect({
    required this.value,
    required this.unit,
    required this.metric,
    required this.quality,
    required this.threshold,
  });

  final double value;
  final String unit;
  final String metric;
  final String quality;
  final double threshold;

  factory MapaEffect.fromJson(Map<String, dynamic> json) => MapaEffect(
    value: readDouble(json, 'value'),
    unit: readString(json, 'unit'),
    metric: readString(json, 'metric'),
    quality: readString(json, 'quality'),
    threshold: readDouble(json, 'threshold'),
  );
}

class MapaTestingBlock {
  const MapaTestingBlock({
    required this.statusLabel,
    required this.remainingOccurrences,
    required this.helpText,
  });

  final String statusLabel;
  final int remainingOccurrences;
  final String helpText;

  factory MapaTestingBlock.fromJson(Map<String, dynamic> json) =>
      MapaTestingBlock(
        statusLabel: readString(json, 'status_label'),
        remainingOccurrences: readInt(json, 'remaining_occurrences'),
        helpText: readString(json, 'help_text'),
      );
}

class MapaFocusPattern {
  const MapaFocusPattern({
    required this.relationshipId,
    required this.score,
    required this.state,
    required this.headline,
    required this.matching,
    required this.total,
    required this.threshold,
    required this.evidenceLine,
    required this.reminderTime,
    required this.heroTime,
    required this.reminderSet,
    required this.explainQuestion,
    required this.explainAnswer,
    required this.explainFollowups,
    required this.journalHint,
    required this.journalFactors,
  });

  final String relationshipId;
  final int score;
  final String state;
  final String headline;
  final int matching;
  final int total;
  final double threshold;
  final String evidenceLine;
  final String reminderTime;
  final String heroTime;
  final bool reminderSet;
  final String explainQuestion;
  final String explainAnswer;
  final List<String> explainFollowups;
  final String journalHint;
  final List<String> journalFactors;

  /// `preliminary` = 样本不足 / 关系未确认 / 还没有可信作息时刻。
  /// 页面必须显示 PRELIMINAR 徽标，不能套用「CONFIRMADO」。
  bool get isPreliminary => state != 'confirmed';

  factory MapaFocusPattern.fromJson(Map<String, dynamic> json) {
    final evidence = readMap(json, 'evidence');
    final action = readMap(json, 'action');
    final prompt = action == null ? null : readMap(action, 'explain_prompt');
    final hint = readMap(json, 'journal_hint');
    return MapaFocusPattern(
      relationshipId: readString(json, 'relationship_id'),
      score: readInt(json, 'score'),
      state: readString(json, 'state'),
      headline: readString(json, 'headline'),
      matching: evidence == null ? 0 : readInt(evidence, 'matching'),
      total: evidence == null ? 0 : readInt(evidence, 'total'),
      threshold: evidence == null ? 0 : readDouble(evidence, 'threshold'),
      evidenceLine: evidence == null ? '' : readString(evidence, 'line'),
      reminderTime: action == null
          ? ''
          : readString(action, 'suggested_reminder_time'),
      heroTime: action == null ? '' : readString(action, 'hero_time'),
      reminderSet: action != null && readBool(action, 'reminder_set'),
      explainQuestion: prompt == null ? '' : readString(prompt, 'question'),
      explainAnswer: prompt == null ? '' : readString(prompt, 'answer'),
      explainFollowups: prompt == null
          ? const <String>[]
          : (prompt['followups'] as List? ?? const [])
                .map((item) => item?.toString() ?? '')
                .where((item) => item.isNotEmpty)
                .toList(),
      journalHint: hint == null ? '' : readString(hint, 'text'),
      journalFactors: hint == null
          ? const <String>[]
          : (hint['factors'] as List? ?? const [])
                .map((item) => item?.toString() ?? '')
                .where((item) => item.isNotEmpty)
                .toList(),
    );
  }
}

class MapaForecastItem {
  const MapaForecastItem({
    required this.id,
    required this.whenText,
    required this.title,
    required this.predictedValue,
    required this.unit,
    required this.condition,
    required this.basisText,
    required this.relationshipId,
    required this.positive,
    this.state = 'confirmed',
  });

  final String id;
  final String whenText;
  final String title;
  final double? predictedValue;
  final String unit;
  final String condition;
  final String basisText;
  final String relationshipId;
  final bool positive;

  /// `preliminary` = 只有少量匹配证据；卡片状态行要显式标注。
  final String state;
  bool get isPreliminary => state != 'confirmed';

  factory MapaForecastItem.fromJson(Map<String, dynamic> json) {
    final basis = readMap(json, 'basis');
    final matching = basis == null ? 0 : readInt(basis, 'matching');
    final total = basis == null ? 0 : readInt(basis, 'total');
    final text = basis == null ? '' : readString(basis, 'text');
    return MapaForecastItem(
      id: readString(json, 'id'),
      whenText: readString(json, 'when'),
      title: readString(json, 'title'),
      predictedValue: readNullableDouble(json, 'predicted_value'),
      unit: readString(json, 'unit'),
      condition: readString(json, 'condition'),
      basisText: text.isNotEmpty ? text : (total > 0 ? '$matching/$total' : ''),
      relationshipId: readString(json, 'relationship_id'),
      positive: readBool(json, 'positive'),
      // 老后端没有 state 字段，且只输出达到确认门槛的条目。
      state: readString(json, 'state', fallback: 'confirmed'),
    );
  }
}

class MapaSignalPointData {
  const MapaSignalPointData({
    required this.date,
    required this.respiration,
    required this.skinTemp,
    required this.phase,
  });

  final String date;
  final double respiration;
  final double skinTemp;
  final String phase;

  factory MapaSignalPointData.fromJson(Map<String, dynamic> json) =>
      MapaSignalPointData(
        date: readString(json, 'date'),
        respiration: readDouble(json, 'respiration'),
        skinTemp: readDouble(json, 'skin_temp'),
        phase: readString(json, 'phase'),
      );
}

class MapaEarlySignalData {
  const MapaEarlySignalData({
    required this.headline,
    required this.leadDays,
    required this.points,
    required this.respirationRange,
    required this.skinTempRange,
  });

  final String headline;
  final int leadDays;
  final List<MapaSignalPointData> points;
  final (double, double) respirationRange;
  final (double, double) skinTempRange;

  factory MapaEarlySignalData.fromJson(Map<String, dynamic> json) {
    final ranges = readMap(json, 'normal_ranges');
    (double, double) range(String key, double low, double high) {
      final value = ranges?[key];
      if (value is List && value.length >= 2) {
        return (
          (value[0] as num?)?.toDouble() ?? low,
          (value[1] as num?)?.toDouble() ?? high,
        );
      }
      return (low, high);
    }

    return MapaEarlySignalData(
      headline: readString(json, 'headline'),
      leadDays: readInt(json, 'lead_days'),
      points: readObjectList(json, 'series', MapaSignalPointData.fromJson),
      respirationRange: range('respiration', 13.5, 16.0),
      skinTempRange: range('skin_temp', 33.6, 34.6),
    );
  }
}
