/// 活动目录使用的稳定分类，与界面上显示的本地化名称分离。
enum ActivityCategory {
  cardio,
  strength,
  sports,
  combat,
  aquatic,
  mindBody,
  recovery,
  other,
}

/// 选中活动后先进入的入口页。
///
/// 呼吸训练有独立的节奏与计时界面，和通用准备页不是同一套流程。把它做成
/// 服务端下发的字段，运营新增同类活动就不需要改前端、也不用等发版。
enum ActivityLaunchMode { preparation, breathing }

/// 实时页第三屏的内容家族；前两屏由活动流程统一提供。
enum ActivityLivePageFamily {
  map,
  eventStages,
  pool,
  match,
  cardio,
  calm,
  stress,
  daily,
  strength,
  overview,
}

/// 比赛类活动的计时结构。
///
/// 原型用两张表描述这件事：`LUTA_ROUNDS`（格斗，5 回合 × 3 分钟 + 1 分钟休息）
/// 和 `PARTES_JOGO`（球类，按项目分半场/节/局）。没有分节结构的项目走
/// [continuous]，页面只显示总时长，不会编造出不存在的半场数。
enum ActivityMatchFormat { rounds, periods, continuous }

/// 分节比赛的段名。数量与段名由活动目录提供，页面只负责本地化。
enum ActivityMatchSegmentUnit { half, quarter, period, chukker }

/// 一个比赛类活动的赛制描述。
///
/// [segmentCount] 为 0 表示连续计时，没有分段进度条。
class ActivityMatchStructure {
  const ActivityMatchStructure.rounds()
    : format = ActivityMatchFormat.rounds,
      segmentCount = 5,
      segmentUnit = null;

  const ActivityMatchStructure.periods({
    required this.segmentCount,
    required this.segmentUnit,
  }) : format = ActivityMatchFormat.periods,
       assert(segmentCount > 1, '分段比赛至少要有两段'),
       assert(segmentUnit != null, '分段比赛必须给出段名');

  const ActivityMatchStructure.continuous()
    : format = ActivityMatchFormat.continuous,
      segmentCount = 0,
      segmentUnit = null;

  final ActivityMatchFormat format;
  final int segmentCount;
  final ActivityMatchSegmentUnit? segmentUnit;
}

/// 一个可选活动及其页面能力。
///
/// [id] 是持久化和接口使用的稳定键，不能使用翻译后的名称代替。
/// [hasRouteToggle] 表示原型准备页会显示路线开关；它不代表设备已授权或
/// 已经采集到 GPS 数据。地图页的展示还受 [resolveLivePageFamily] 控制。
class ActivityType {
  const ActivityType({
    required this.id,
    required this.category,
    required this.livePageFamily,
    this.hasRouteToggle = false,
    this.usesStrengthSets = false,
    this.workoutPickerOverride,
    this.launchMode = ActivityLaunchMode.preparation,
    this.matchStructure = const ActivityMatchStructure.continuous(),
    this.displayName,
    this.description,
    this.iconKey,
    this.searchAliases = const [],
    this.gpsMode,
    this.primaryMetric,
    this.speedDisplay,
    this.supportedMetrics = const [],
    this.colorKey,
    this.defaultMet,
    this.isTrainingOverride,
  });

  // Older cached directories predate this flag. Set tracking alone never
  // implies that the user has to select a workout before preparation.
  final bool? workoutPickerOverride;
  bool get showWorkoutPicker =>
      launchMode == ActivityLaunchMode.preparation &&
      usesStrengthSets &&
      (workoutPickerOverride ?? id == 'musculacao');

  final String id;
  final ActivityCategory category;
  final ActivityLivePageFamily livePageFamily;
  final bool hasRouteToggle;
  final bool usesStrengthSets;
  final ActivityLaunchMode launchMode;

  /// 仅 [ActivityLivePageFamily.match] 有意义；其他家族保持连续计时默认值。
  final ActivityMatchStructure matchStructure;

  final String? displayName;
  final String? description;
  final String? iconKey;
  final List<String> searchAliases;
  final String? gpsMode;
  final String? primaryMetric;
  final String? speedDisplay;
  final List<String> supportedMetrics;
  final String? colorKey;
  final double? defaultMet;
  final bool? isTrainingOverride;

  /// Stable keys shared by live, restored and manually registered events.
  List<String> get eventStageKeys {
    if (livePageFamily != ActivityLivePageFamily.eventStages) return const [];
    return id == 'hyrox'
        ? const [
            'run_1',
            'ski_erg',
            'run_2',
            'sled_push',
            'run_3',
            'sled_pull',
            'run_4',
            'burpee_broad_jumps',
            'run_5',
            'row',
            'run_6',
            'farmers_carry',
            'run_7',
            'sandbag_lunges',
            'run_8',
            'wall_balls',
          ]
        : id == 'duatlo'
        ? const ['run_1', 'transition_1', 'bike', 'transition_2', 'run_2']
        : const ['swim', 'transition_1', 'bike', 'transition_2', 'run'];
  }

  bool get usesGuidedIntervals =>
      livePageFamily == ActivityLivePageFamily.cardio &&
      (id == 'hiit' || id == 'pular-corda');

  bool get usesMachineDistance =>
      livePageFamily == ActivityLivePageFamily.cardio &&
      supportedMetrics.contains('distance');

  /// 本地化资源键由稳定 ID 派生；ARB 文件需在接入本地化时补齐。
  String get localizationKey => 'activity_type_${id.replaceAll('-', '_')}';

  /// 原型把恢复、日常及压力会话与训练区分，结束时不要求主观 RPE。
  bool get isTraining =>
      isTrainingOverride ??
      (category != ActivityCategory.recovery &&
          category != ActivityCategory.other &&
          livePageFamily != ActivityLivePageFamily.stress);

  /// GPS 能力活动只有在路线记录打开时显示地图页；否则沿用原型概览页。
  /// 赛事页优先级高于 GPS 地图，保持 `hyrox`、两项/三项赛事的原型行为。
  ActivityLivePageFamily resolveLivePageFamily({
    required bool routeRecordingEnabled,
  }) {
    if (livePageFamily == ActivityLivePageFamily.map &&
        !routeRecordingEnabled) {
      return ActivityLivePageFamily.overview;
    }
    return livePageFamily;
  }
}
