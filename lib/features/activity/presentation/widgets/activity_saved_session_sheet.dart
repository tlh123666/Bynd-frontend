import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../design_system/design_system.dart';
import '../../../../core/auth/auth_scope.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/local_workout_store.dart';
import '../../data/activity_workout_upload_service.dart';
import '../../data/activity_type_directory_service.dart';
import '../../domain/services/activity_route_splits.dart';
import '../../domain/services/activity_training_scope.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../models/exercise_catalog_item.dart';
import '../models/workout_draft_exercise.dart';
import 'activity_frosted_sheet_header.dart';
import 'activity_compact_confirmation_sheet.dart';
import 'activity_edit_sheet.dart';
import 'activity_map_tiles.dart';
import 'activity_share_sheet.dart';
import 'activity_session_metrics.dart';
import 'activity_heart_rate_chart.dart';
import '../../domain/models/activity_workout_heart_rate_sample.dart';
import 'activity_detail_options.dart';
import 'exercise_selection_sheet.dart';

part 'activity_saved_session_actions.dart';

/// 真实本地会话的总结；未采集的健康数据保持不可用状态。
class ActivitySavedSessionSheet extends StatefulWidget {
  const ActivitySavedSessionSheet({
    required this.session,
    this.readOnly = false,
    this.routeLoader,
    super.key,
  });
  final Map<String, dynamic> session;
  final bool readOnly;

  /// 拉取原始（未抽稀）轨迹，按 route part 分好组。
  ///
  /// 详情页首屏为了少发几十个请求，用的是服务端抽稀过的副本；一旦用户要编辑，
  /// 必须换成这份全量，否则保存时会把几千个原始点覆盖成几百个。
  final Future<List<List<Map<String, dynamic>>>?> Function()? routeLoader;

  static Future<void> show(
    BuildContext context,
    Map<String, dynamic> session, {
    bool readOnly = false,
    Future<List<List<Map<String, dynamic>>>?> Function()? routeLoader,
  }) => AppFrostedModalSheet.show<void>(
    context,
    topInset: math.max(MediaQuery.viewPaddingOf(context).top, 20) + 34,
    showHandle: false,
    constrainContentHeight: true,
    barrierColor: AppColors.contentSheetVeil,
    builder: (_) => ActivitySavedSessionSheet(
      session: session,
      readOnly: readOnly,
      routeLoader: routeLoader,
    ),
  );

  @override
  State<ActivitySavedSessionSheet> createState() =>
      _ActivitySavedSessionSheetState();
}

class _ActivitySavedSessionSheetState extends State<ActivitySavedSessionSheet>
    with _ActivitySavedSessionActions {
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final isTraining = ActivityTrainingScope.isTrainingSession(session);
    final milliseconds = session['durationMilliseconds'];
    final seconds =
        milliseconds is num && milliseconds.isFinite && milliseconds >= 0
        ? milliseconds.toInt() ~/ 1000
        : null;
    final effort = session['effort'];
    final load = session['load'];
    // Manual saves open before the upload response. Match history's sRPE.
    final loadText = load is num && load.isFinite
        ? load.round().toString()
        : session['source'] == 'manual' &&
              seconds != null &&
              seconds > 0 &&
              effort is int &&
              effort >= 1 &&
              effort <= 10
        ? (effort * seconds / 60).round().toString()
        : '—';
    final time = seconds == null
        ? '—'
        : '${(seconds ~/ 3600).toString().padLeft(2, '0')}:${(seconds ~/ 60 % 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final height = math.max(
      0.0,
      MediaQuery.sizeOf(context).height -
          math.max(MediaQuery.viewPaddingOf(context).top, 20) -
          34 -
          MediaQuery.paddingOf(context).bottom -
          MediaQuery.viewInsetsOf(context).bottom,
    );
    final rawWorkout = session['workout'];
    final rawExercises = rawWorkout is Map ? rawWorkout['exercises'] : null;
    final exercises = rawExercises is List
        ? rawExercises.whereType<Map>().toList()
        : <Map>[];
    final total = exercises.fold<int>(
      0,
      (sum, exercise) =>
          sum +
          (exercise['sets'] is List ? (exercise['sets'] as List).length : 0),
    );
    final completed = session['completedSets'];
    final count = completed is int && completed >= 0 ? completed : null;
    final rawRoute = session['routeSegments'];
    final route = rawRoute is List ? rawRoute : const [];
    final hasRoute =
        session['hasRoute'] == true ||
        (session['remoteOnly'] != true && route.isNotEmpty);
    // "Séries" 只属于力量类训练：跑步记录里偶尔也带 completedSets，但它不是
    // 组数，拿它判断会把跑步的详情渲染成一块"0/0 组"。
    final usesStrengthSets =
        resolveActivityType('${session['activityId']}')?.usesStrengthSets ==
            true ||
        session['workout'] is Map;
    final hasStrengthBlock =
        usesStrengthSets && (count != null || exercises.isNotEmpty);
    // A sampled polyline cuts corners. Never infer kilometer times from it.
    final splitData = session['routeSampled'] == true
        ? readActivityRouteSplits(session['routeSplits'])
        : calculateActivityRouteSplits(route);
    final id = session['activityId'];
    final erg = id == 'ski-erg' || id == 'remo-ergometro';
    final showSpeed =
        useRouteSpeed(id, resolveActivityType('$id')?.speedDisplay) ||
        const {'esteira', 'eliptico', 'spinning', 'assault-bike'}.contains(id);
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final distanceValue = session['distanceMeters'];
    final distance =
        distanceValue is num && distanceValue.isFinite && distanceValue >= 0
        ? distanceValue.toDouble()
        : null;
    final formatter = NumberFormat.decimalPatternDigits(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 2,
    );
    final rawStrengthVolume = session['strengthVolumeKgReps'];
    final strengthVolumeText =
        rawStrengthVolume is num && rawStrengthVolume.isFinite
        ? '${NumberFormat.decimalPattern(Localizations.localeOf(context).toString()).format(rawStrengthVolume)} kg·rep'
        : '—';
    final distanceText = distance == null
        ? '—'
        : erg
        ? '${distance.round()} m'
        : '${formatter.format(distance / 1000)} km';
    final rawElevation = session['elevationGainMeters'];
    final elevationText =
        rawElevation is num && rawElevation.isFinite && rawElevation >= 0
        ? '${formatter.format(rawElevation)} m'
        : null;
    final hasDistance = distance != null || hasRoute;
    final rawPace = session['avgPaceSecondsPerKm'];
    final paceSeconds = erg
        ? (distance != null && distance > 0 && seconds != null
              ? (seconds * 500 / distance).round()
              : 0)
        : rawPace is num && rawPace.isFinite && rawPace > 0
        ? rawPace.round()
        : distance != null && distance > 50 && seconds != null
        ? (seconds / (distance / 1000)).round()
        : 0;
    final speed = session['avgSpeedMps'];
    final pace = showSpeed
        ? speed is num && speed.isFinite && speed > 0
              ? '${formatter.format(speed * 3.6)} km/h'
              : (distance != null &&
                        distance > 0 &&
                        seconds != null &&
                        seconds > 0
                    ? '${formatter.format(distance * 3.6 / seconds)} km/h'
                    : '—')
        : paceSeconds > 0
        ? '${paceSeconds ~/ 60}:${(paceSeconds % 60).toString().padLeft(2, '0')} /${erg ? '500 m' : 'km'}'
        : '—';
    final summaryTime = seconds == null
        ? '—'
        : seconds >= 3600
        ? s.activityDurationHours('${seconds ~/ 3600}', '${seconds ~/ 60 % 60}')
        : seconds >= 60
        ? s.activityDurationMinutes('${seconds ~/ 60}')
        : s.activityDurationSeconds('$seconds');
    final calories = session['calories'] is num
        ? '${session['calories']} kcal'
        : '—';
    final raw = session['heartRateSamples'];
    final preview = raw is! List || raw.isEmpty;
    final rawSamples = preview ? session['heartRatePreview'] : raw;
    final samples = rawSamples is List
        ? rawSamples
              .map(ActivityWorkoutHeartRateSample.fromJson)
              .whereType<ActivityWorkoutHeartRateSample>()
              .toList()
        : <ActivityWorkoutHeartRateSample>[];
    final pulse = SessionPulse(samples);
    final avg = session['avgHeartRate'] is num
        ? session['avgHeartRate']
        : preview
        ? null
        : pulse.average;
    final peak = session['maxHeartRate'] is num
        ? session['maxHeartRate']
        : preview
        ? null
        : pulse.maximum;
    final averageHeartRate = avg == null ? '—' : '$avg bpm';
    final maximumHeartRate = peak == null ? '—' : '$peak bpm';
    final points = [
      for (final sample in samples)
        ActivityHeartRateSample(sample.measuredAt, sample.bpm.toDouble()),
    ];
    final first = points.isEmpty
        ? null
        : points.map((p) => p.time).reduce((a, b) => a.isBefore(b) ? a : b);
    final rawZones = session['zones'];
    final activityProgress = session['activityProgress'] is Map
        ? Map<String, dynamic>.from(session['activityProgress'] as Map)
        : const <String, dynamic>{};
    final zones = rawZones is List
        ? rawZones.whereType<Map>().toList(growable: false)
        : const <Map>[];
    final coveredZoneSeconds = zones.fold<int>(
      0,
      (sum, zone) =>
          sum + (zone['seconds'] is num ? (zone['seconds'] as num).toInt() : 0),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.hasBoundedHeight
            ? math.min(height, constraints.maxHeight)
            : height;
        return SizedBox(
          height: availableHeight,
          child: Stack(
            children: [
              const Positioned.fill(child: _SummaryAmbientBackground()),
              Column(
                children: [
                  ActivityFrostedSheetHeader(
                    title: '',
                    height: math.min(62, availableHeight),
                    trailing: widget.readOnly
                        ? null
                        : ActivityDetailOptions(
                            actions: {
                              ActivityDetailAction.share,
                              ActivityDetailAction.edit,
                              if (resolveActivityType(
                                        '${session['activityId']}',
                                      )?.usesStrengthSets ==
                                      true ||
                                  session['workout'] is Map)
                                ActivityDetailAction.editExercises,
                              if (exercises.isNotEmpty)
                                ActivityDetailAction.saveWorkout,
                              ActivityDetailAction.delete,
                            },
                            hasExercises: exercises.isNotEmpty,
                            onSelected: _perform,
                          ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      key: const ValueKey('saved-session-scroll'),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.check,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  widget.readOnly ||
                                          !isTraining ||
                                          session['remoteOnly'] == true ||
                                          session['syncStatus'] == 'uploaded'
                                      ? s.homeEntrySaved
                                      : s.activitySavedLocal,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 30),
                          Text(
                            session['activityName'] is String
                                ? session['activityName'] as String
                                : '',
                            style: AppTypography.page.copyWith(
                              fontSize: 26,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (isTraining)
                            _SavedTrainingComparison(
                              session: session,
                              userId: _ownerId,
                            ),
                          const SizedBox(height: 30),
                          _SavedMetricRow(
                            leftLabel: s.activityDetailDuration,
                            leftValue: hasRoute ? summaryTime : time,
                            rightLabel: hasDistance
                                ? s.activityDistance
                                : s.activityDetailCalories,
                            rightValue: hasDistance ? distanceText : calories,
                          ),
                          // 设计稿把这次训练的负荷放在核心指标里：它就是这一天
                          // 趋势图上那根柱子的一部分，所以和时长、距离同一层。
                          // 力量记录在上面那块已经有 "Séries | Carga"，这里不再
                          // 重复一行 Esforço；两个值都没有时不占位，整行"—"只会
                          // 让人以为数据坏了。
                          if (!hasStrengthBlock &&
                              (session['load'] != null ||
                                  session['effort'] != null)) ...[
                            const SizedBox(height: 24),
                            _SavedMetricRow(
                              leftLabel: s.activityDetailLoad,
                              leftValue: loadText,
                              rightLabel: s.activityDetailEffortShort,
                              rightValue: session['effort'] is int
                                  ? '${session['effort']} / 10'
                                  : '—',
                            ),
                          ],
                          const SizedBox(height: 24),
                          _SavedMetricRow(
                            leftLabel: hasDistance
                                ? (showSpeed
                                      ? speedLabel(context, average: true)
                                      : s.activitySavedAveragePace)
                                : s.activityDetailAverageHeartRate,
                            leftValue: hasDistance ? pace : averageHeartRate,
                            rightLabel: hasDistance
                                ? s.activityDetailAverageHeartRate
                                : s.activityDetailMaximumHeartRate,
                            rightValue: hasDistance
                                ? averageHeartRate
                                : maximumHeartRate,
                          ),
                          const SizedBox(height: 24),
                          _SavedMetricRow(
                            leftLabel: hasDistance
                                ? s.activityDetailCalories
                                : s.activityDetailHighIntensity,
                            leftValue: hasDistance ? calories : '—',
                            rightLabel: hasDistance
                                ? s.activityDetailMaximumHeartRate
                                : s.activityDetailEffortPeaks,
                            rightValue: hasDistance ? maximumHeartRate : '—',
                          ),
                          const SizedBox(height: 30),
                          if (first != null)
                            RepaintBoundary(
                              child: ActivityHeartRateChart(
                                samples: points,
                                now: pulse.latest!.measuredAt,
                                historyStart: first,
                              ),
                            )
                          else
                            SizedBox(
                              height: 60,
                              child: Center(
                                child: Text(
                                  s.liveNoChart,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Icon(
                                Icons.favorite_border,
                                color: AppColors.textSecondary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.activityDetailHeartZones,
                                  style: AppTypography.section,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (zones.isEmpty)
                            Text(
                              s.activitySavedZonesUnavailable,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          const SizedBox(height: 8),
                          for (final zone in zones)
                            _SavedZoneRow(
                              index: zone['index'] is num
                                  ? (zone['index'] as num).toInt()
                                  : 0,
                              minBpm: zone['minBpm'] is num
                                  ? (zone['minBpm'] as num).toInt()
                                  : null,
                              maxBpm: zone['maxBpm'] is num
                                  ? (zone['maxBpm'] as num).toInt()
                                  : null,
                              seconds: zone['seconds'] is num
                                  ? (zone['seconds'] as num).toInt()
                                  : 0,
                              fraction:
                                  coveredZoneSeconds > 0 &&
                                      zone['seconds'] is num
                                  ? ((zone['seconds'] as num).toDouble() /
                                            coveredZoneSeconds)
                                        .clamp(0.0, 1.0)
                                  : 0,
                            ),
                          const SizedBox(height: 32),
                          if (hasRoute) ...[
                            _SavedRouteSection(
                              rawSegments: route,
                              distance: distanceText,
                            ),
                            const SizedBox(height: 32),
                            _SavedSplits(
                              splits: splitData,
                              showSpeed: showSpeed,
                            ),
                            const SizedBox(height: 32),
                            _SavedUnavailableSection(
                              icon: Icons.landscape_outlined,
                              title: s.activitySavedElevation,
                              rows: [
                                (
                                  elevationText == null
                                      ? s.activitySavedElevationUnavailable
                                      : s.activitySavedElevationGain,
                                  elevationText ?? '',
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                          ] else ...[
                            if (activityProgress['kind'] == 'pool') ...[
                              _SavedUnavailableSection(
                                icon: Icons.pool_outlined,
                                title:
                                    Localizations.localeOf(
                                          context,
                                        ).languageCode ==
                                        'zh'
                                    ? '泳池训练'
                                    : 'Treino de piscina',
                                rows: [
                                  (
                                    Localizations.localeOf(
                                              context,
                                            ).languageCode ==
                                            'zh'
                                        ? '已记录趟数'
                                        : 'Voltas registradas',
                                    '${activityProgress['laps'] ?? 0}',
                                  ),
                                  (
                                    Localizations.localeOf(
                                              context,
                                            ).languageCode ==
                                            'zh'
                                        ? '泳池长度'
                                        : 'Comprimento',
                                    '${activityProgress['poolLengthMeters'] ?? 25} m',
                                  ),
                                  (
                                    Localizations.localeOf(
                                              context,
                                            ).languageCode ==
                                            'zh'
                                        ? '总距离'
                                        : 'Distância total',
                                    '${activityProgress['distanceMeters'] ?? ((activityProgress['laps'] as num? ?? 0) * (activityProgress['poolLengthMeters'] as num? ?? 25))} m',
                                  ),
                                  ..._poolLapRows(
                                    activityProgress,
                                    Localizations.localeOf(
                                          context,
                                        ).languageCode ==
                                        'zh',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 28),
                            ] else if (activityProgress['kind'] == 'stages' ||
                                activityProgress['kind'] == 'match' ||
                                activityProgress['kind'] ==
                                    'cardioIntervals') ...[
                              _SavedUnavailableSection(
                                icon: Icons.flag_outlined,
                                title: activityProgress['kind'] == 'match'
                                    ? (Localizations.localeOf(
                                                context,
                                              ).languageCode ==
                                              'zh'
                                          ? '比赛分段'
                                          : 'Segmentos do jogo')
                                    : activityProgress['kind'] ==
                                          'cardioIntervals'
                                    ? (Localizations.localeOf(
                                                context,
                                              ).languageCode ==
                                              'zh'
                                          ? '有氧训练阶段'
                                          : 'Intervalos de cardio')
                                    : (Localizations.localeOf(
                                                context,
                                              ).languageCode ==
                                              'zh'
                                          ? '赛事阶段'
                                          : 'Etapas da prova'),
                                rows: _activityStageRows(
                                  activityProgress,
                                  seconds ?? 0,
                                  Localizations.localeOf(
                                        context,
                                      ).languageCode ==
                                      'zh',
                                  segments:
                                      activityProgress['kind'] != 'stages',
                                ),
                              ),
                              const SizedBox(height: 28),
                            ] else if (activityProgress['machineUnit'] ==
                                    'floors' &&
                                activityProgress['machineValue'] is num) ...[
                              _SavedUnavailableSection(
                                icon: Icons.stairs_outlined,
                                title: zh ? '登阶训练' : 'Escadas',
                                rows: [
                                  (
                                    zh ? '楼层数' : 'Andares',
                                    '${activityProgress['machineValue']}',
                                  ),
                                  if (seconds != null && seconds > 0)
                                    (
                                      zh ? '层/分钟' : 'Andares/min',
                                      formatter.format(
                                        (activityProgress['machineValue']
                                                as num) *
                                            60 /
                                            seconds,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 28),
                            ],
                            // 区分已完成组的力量训练量与 effort × active minutes
                            // 计算出的通用活动负荷，避免把两种"负荷"混成同一个指标。
                            if (isTraining && hasStrengthBlock) ...[
                              Text(
                                s.activitySavedTraining,
                                style: AppTypography.section,
                              ),
                              const SizedBox(height: 18),
                              _SavedMetricRow(
                                leftLabel: s.liveStrengthSets,
                                leftValue: count == null
                                    ? '—'
                                    : (total > 0 ? '$count/$total' : '$count'),
                                rightLabel: s.activityDetailStrengthVolume,
                                rightValue: strengthVolumeText,
                              ),
                              const SizedBox(height: 12),
                              _SavedMetricRow(
                                leftLabel: s.activityDetailLoad,
                                leftValue: loadText,
                                rightLabel: s.activityDetailEffortShort,
                                rightValue: session['effort'] is num
                                    ? '${session['effort']} / 10'
                                    : '—',
                              ),
                              if (exercises.isNotEmpty &&
                                  count != null &&
                                  count > 0) ...[
                                const SizedBox(height: 20),
                                _CompletedExerciseList(
                                  exercises: exercises,
                                  completed: count,
                                ),
                              ],
                              const SizedBox(height: 32),
                            ],
                          ],
                          _SavedUnavailableSection(
                            icon: Icons.timer_outlined,
                            title: s.activitySavedRecovery,
                            rows: [(s.activitySavedRecoveryUnavailable, '')],
                          ),
                          const SizedBox(height: 32),
                          _SavedRecentSessions(session: session),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // 编辑前把抽稀轨迹换回全量要按页拉几十次，没有反馈会让人以为没点中。
              if (_loadingRoute)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0xe0100e0d),
                    child: Center(child: AppLoadingIndicator()),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

List<(String, String)> _activityStageRows(
  Map<String, dynamic> progress,
  int totalSeconds,
  bool zh, {
  bool segments = false,
}) {
  final raw = progress['intervals'] ?? progress['stageSplits'];
  final splits = raw is List ? raw.whereType<Map>().toList() : <Map>[];
  if (splits.isEmpty) {
    return [
      (
        zh
            ? (segments ? '已记录分段' : '已完成阶段')
            : (segments ? 'Segmentos registrados' : 'Etapas concluídas'),
        '0',
      ),
    ];
  }
  var previous = 0;
  return [
    for (final split in splits)
      (() {
        final stage = split['stage'] is num
            ? (split['stage'] as num).toInt()
            : split['index'] is num
            ? (split['index'] as num).toInt()
            : 0;
        final at = split['elapsedSeconds'] is num
            ? (split['elapsedSeconds'] as num).toInt()
            : previous;
        final duration = split['durationSeconds'] is num
            ? (split['durationSeconds'] as num).toInt().clamp(0, totalSeconds)
            : (at - previous).clamp(0, totalSeconds);
        previous = at;
        final stableKey = split['stageKey'] ?? split['segmentKey'];
        final detail = stableKey is String
            ? _activitySplitLabel(stableKey, stage, zh)
            : null;
        return (
          '${zh ? (segments ? '分段' : '阶段') : (segments ? 'Segmento' : 'Etapa')} $stage${detail == null ? '' : ' · $detail'}',
          '${duration ~/ 60}:${(duration % 60).toString().padLeft(2, '0')}',
        );
      })(),
  ];
}

String? _activitySplitLabel(String key, int stage, bool zh) {
  final stageNames = <String, (String, String)>{
    'swim': ('游泳', 'Natação'),
    'transition_1': ('转换区 1', 'Transição 1'),
    'bike': ('骑行', 'Ciclismo'),
    'transition_2': ('转换区 2', 'Transição 2'),
    'run': ('跑步', 'Corrida'),
    'ski_erg': ('滑雪机', 'SkiErg'),
    'sled_push': ('雪橇推', 'Sled push'),
    'sled_pull': ('雪橇拉', 'Sled pull'),
    'burpee_broad_jumps': ('波比跳远', 'Burpee broad jumps'),
    'row': ('划船机', 'Remo'),
    'farmers_carry': ('农夫行走', 'Farmer carry'),
    'sandbag_lunges': ('沙袋弓步', 'Sandbag lunges'),
    'wall_balls': ('墙球', 'Wall balls'),
  };
  final stageName = stageNames[key];
  if (stageName != null) return zh ? stageName.$1 : stageName.$2;
  final run = RegExp(r'^run_(\d+)$').firstMatch(key);
  if (run != null) {
    return zh ? '跑步 ${run.group(1)}' : 'Corrida ${run.group(1)}';
  }
  final match = RegExp(
    r'^(round|half|quarter|period|chukker)_(\d+)$',
  ).firstMatch(key);
  if (match == null) return key.startsWith('segment_') ? null : key;
  final number = int.tryParse(match.group(2)!) ?? stage;
  final type = match.group(1)!;
  if (zh) {
    final labels = {
      'round': '回合',
      'half': '半场',
      'quarter': '节',
      'period': '节',
      'chukker': '局',
    };
    return '第$number${labels[type]}';
  }
  final labels = {
    'round': 'Round',
    'half': 'Half',
    'quarter': 'Quarter',
    'period': 'Period',
    'chukker': 'Chukker',
  };
  return '${labels[type]} $number';
}

List<(String, String)> _poolLapRows(Map<String, dynamic> progress, bool zh) {
  final raw = progress['lapSplits'];
  if (raw is! List) return const [];
  return [
    for (final item in raw.whereType<Map>())
      (() {
        final lap = item['lap'] is num ? (item['lap'] as num).toInt() : 0;
        final distance = item['distanceMeters'] is num
            ? (item['distanceMeters'] as num).toInt()
            : (progress['poolLengthMeters'] as num? ?? 25).toInt();
        final seconds = item['durationSeconds'] is num
            ? (item['durationSeconds'] as num).toInt().clamp(0, 24 * 60 * 60)
            : 0;
        return (
          '${zh ? '第' : 'Volta '}$lap${zh ? '趟' : ''} · $distance m',
          '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
        );
      })(),
  ];
}

/// Compares a strength workout only with a previous session using the same
/// ordered exercise list. Missing server metrics stay unavailable.
class _SavedTrainingComparison extends StatelessWidget {
  const _SavedTrainingComparison({required this.session, required this.userId});

  final Map<String, dynamic> session;
  final String? userId;

  String? _routineKey(Map<String, dynamic> row) {
    final workout = row['workout'];
    final exercises = workout is Map ? workout['exercises'] : null;
    if (exercises is! List || exercises.isEmpty) return null;
    final ids = <String>[];
    for (final exercise in exercises) {
      if (exercise is! Map || exercise['id'] is! String) return null;
      ids.add(exercise['id'] as String);
    }
    return ids.join('|');
  }

  int? _intValue(Object? value) =>
      value is num && value.isFinite ? value.round() : null;

  double? _volume(Map<String, dynamic> row) {
    final value = row['strengthVolumeKgReps'];
    return value is num && value.isFinite && value >= 0
        ? value.toDouble()
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final currentKey = _routineKey(session);
    final currentVolume = _volume(session);
    final currentSets = _intValue(session['completedSets']);
    final currentStart = DateTime.tryParse('${session['startedAt'] ?? ''}');
    if (currentKey == null || currentVolume == null || currentStart == null) {
      return Text(
        strings.activitySavedAnalysisUnavailable,
        style: AppTypography.body.copyWith(color: AppColors.textMuted),
      );
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: LocalActivitySessionStore(userId).load(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            strings.activitySavedAnalysisUnavailable,
            style: AppTypography.body.copyWith(color: AppColors.textMuted),
          );
        }
        if (!snapshot.hasData) return const SizedBox(height: 20);
        final currentId = session['sessionId'] ?? session['clientRequestId'];
        final previous =
            snapshot.data!.where((row) {
              final id = row['sessionId'] ?? row['clientRequestId'];
              final activityMatches =
                  row['activityId'] == session['activityId'];
              final endedAt = DateTime.tryParse('${row['endedAt'] ?? ''}');
              return id != currentId &&
                  activityMatches &&
                  endedAt != null &&
                  endedAt.isBefore(currentStart) &&
                  _routineKey(row) == currentKey &&
                  _volume(row) != null;
            }).toList()..sort((a, b) {
              final aDate = DateTime.tryParse('${a['endedAt'] ?? ''}')!;
              final bDate = DateTime.tryParse('${b['endedAt'] ?? ''}')!;
              return bDate.compareTo(aDate);
            });
        if (previous.isEmpty) {
          return Text(
            strings.activitySavedAnalysisUnavailable,
            style: AppTypography.body.copyWith(color: AppColors.textMuted),
          );
        }

        final prior = previous.first;
        final priorVolume = _volume(prior)!;
        final priorSets = _intValue(prior['completedSets']);
        final formatter = NumberFormat.decimalPattern(
          Localizations.localeOf(context).toString(),
        );
        String volumeText(double value) => '${formatter.format(value)} kg·rep';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.activitySavedComparisonTitle,
              style: AppTypography.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 10),
            _SavedComparisonRow(
              label: strings.activitySavedThisWorkout,
              value: volumeText(currentVolume),
              detail: currentSets == null ? null : '$currentSets',
            ),
            _SavedComparisonRow(
              label: strings.activitySavedPreviousWorkout,
              value: volumeText(priorVolume),
              detail: priorSets == null ? null : '$priorSets',
              showDivider: false,
            ),
          ],
        );
      },
    );
  }
}

class _SavedComparisonRow extends StatelessWidget {
  const _SavedComparisonRow({
    required this.label,
    required this.value,
    this.detail,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final String? detail;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(
      border: showDivider
          ? const Border(bottom: BorderSide(color: Colors.white12))
          : null,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
        ),
        if (detail != null) ...[
          Text(
            '$detail ${context.l10n.liveStrengthSets}',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(width: 12),
        ],
        Text(value, style: AppTypography.caption),
      ],
    ),
  );
}

/// 环境光固定于内容后方，避免滚动时重复模糊前景。
class _SummaryAmbientBackground extends StatelessWidget {
  const _SummaryAmbientBackground();
  @override
  Widget build(BuildContext context) => const RepaintBoundary(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff24181b), Color(0xff192835), Color(0xff11151c)],
          stops: [0, .38, .8],
        ),
      ),
    ),
  );
}

/// 根据真实轨迹的采样时间计算分公里配速，不把缺失数据当作零。
class _SavedSplits extends StatelessWidget {
  const _SavedSplits({required this.splits, required this.showSpeed});
  final bool showSpeed;
  final List<ActivityRouteSplit> splits;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final formatter = NumberFormat.decimalPatternDigits(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 2,
    );
    final complete = splits
        .where((value) => value.distanceMeters >= 999.99)
        .toList();
    final best = complete.isEmpty
        ? null
        : complete.map((value) => value.paceSecondsPerKm).reduce(math.min);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.timer_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.activitySavedSplits, style: AppTypography.section),
            ),
            Text(
              showSpeed ? s.activitySplitSpeed : s.activitySplitPace,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (splits.isEmpty)
          Text(
            s.activitySavedSplitsUnavailable,
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
        for (var index = 0; index < splits.length; index++)
          Builder(
            builder: (context) {
              final split = splits[index];
              final cumulative = splits
                  .take(index + 1)
                  .fold<double>(0, (sum, item) => sum + item.distanceMeters);
              final whole = split.distanceMeters >= 999.99;
              final pace = split.paceSecondsPerKm.round();
              final fastest =
                  whole &&
                  best != null &&
                  (split.paceSecondsPerKm - best).abs() < .001;
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.white12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              whole
                                  ? s.activitySplitKm('${index + 1}')
                                  : s.activitySplitUntil(
                                      formatter.format(cumulative / 1000),
                                    ),
                              style: AppTypography.body,
                            ),
                          ),
                          if (fastest)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Text(
                                s.activitySplitBest,
                                style: AppTypography.caption.copyWith(
                                  color: const Color(0xffdbbe7c),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: FractionallySizedBox(
                        widthFactor: best == null
                            ? .5
                            : (best / split.paceSecondsPerKm).clamp(.1, 1),
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white38,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      showSpeed
                          ? '${formatter.format(3600 / split.paceSecondsPerKm)} km/h'
                          : '${pace ~/ 60}:${(pace % 60).toString().padLeft(2, '0')} /km',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

/// 路线按原始分段绘制，暂停期间不连接两段轨迹。
class _SavedRouteSection extends StatelessWidget {
  const _SavedRouteSection({required this.rawSegments, required this.distance});
  final List rawSegments;
  final String distance;

  @override
  Widget build(BuildContext context) {
    final segments = <List<LatLng>>[];
    for (final raw in rawSegments) {
      if (raw is! List) continue;
      var segment = <LatLng>[];
      for (final item in raw) {
        if (item is Map) {
          final quality = item['qualityFlag'];
          final lat = item['latitude'];
          final lon = item['longitude'];
          if ((quality == null || quality == 'accepted') &&
              lat is num &&
              lon is num &&
              lat.isFinite &&
              lon.isFinite &&
              lat.abs() <= 90 &&
              lon.abs() <= 180) {
            if (segment.isEmpty) segments.add(segment);
            segment.add(LatLng(lat.toDouble(), lon.toDouble()));
            continue;
          }
        }
        segment = <LatLng>[];
      }
    }
    final points = segments.expand((segment) => segment).toList();
    final distinct = points.any((point) => point != points.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.l10n.activitySavedRoute,
                style: AppTypography.section,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (points.isEmpty)
          Text(
            context.l10n.activitySavedRouteUnavailable,
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 1.45,
              child: Stack(
                children: [
                  FlutterMap(
                    key: const ValueKey('saved-route-map'),
                    options: MapOptions(
                      backgroundColor: activityMapBackground,
                      initialCenter: points.first,
                      initialZoom: 15,
                      initialCameraFit: distinct
                          ? CameraFit.coordinates(
                              coordinates: points,
                              padding: const EdgeInsets.all(32),
                              maxZoom: 16,
                            )
                          : null,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      const ActivityMapTiles(),
                      PolylineLayer(
                        polylines: [
                          for (final segment in segments)
                            if (segment.length > 1)
                              Polyline(
                                points: segment,
                                color: const Color(0xffff8d49),
                                strokeWidth: 4,
                              ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          if (distinct)
                            Marker(
                              point: points.first,
                              width: 10,
                              height: 10,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Color(0xffa8aeb6),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          Marker(
                            point: points.last,
                            width: 16,
                            height: 16,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xffff8d49),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xdd14191f),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(distance, style: AppTypography.caption),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 6,
                    right: 6,
                    bottom: 4,
                    child: Text(
                      'Powered by Esri',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 10, color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SavedMetricRow extends StatelessWidget {
  const _SavedMetricRow({
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
  });
  final String leftLabel, leftValue, rightLabel, rightValue;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _SavedMetric(label: leftLabel, value: leftValue),
      ),
      Expanded(
        child: _SavedMetric(label: rightLabel, value: rightValue),
      ),
    ],
  );
}

class _SavedMetric extends StatelessWidget {
  const _SavedMetric({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        textAlign: TextAlign.center,
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      ),
      const SizedBox(height: 5),
      Text(
        value,
        textAlign: TextAlign.center,
        style: AppTypography.page.copyWith(
          fontSize: 21,
          fontWeight: FontWeight.w300,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _SavedZoneRow extends StatelessWidget {
  const _SavedZoneRow({
    required this.index,
    required this.minBpm,
    required this.maxBpm,
    required this.seconds,
    required this.fraction,
  });
  final int index;
  final int? minBpm;
  final int? maxBpm;
  final int seconds;
  final double fraction;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Colors.white12)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${context.l10n.activityDetailZone} $index',
                style: AppTypography.body,
              ),
              Text(
                minBpm == null
                    ? context.l10n.activityDetailZone
                    : '$minBpm–${maxBpm ?? '+'} bpm',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 4,
              backgroundColor: Colors.white12,
              color: const Color(0xffff8d49),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Text(
          '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
          style: AppTypography.caption,
        ),
      ],
    ),
  );
}

/// 已完成组按实际会话记录的顺序展示，不把计划中未完成的组当成完成。
class _CompletedExerciseList extends StatelessWidget {
  const _CompletedExerciseList({
    required this.exercises,
    required this.completed,
  });
  final List<Map> exercises;
  final int completed;
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<ExerciseCatalogItem>>(
        future: ExerciseCatalogItem.load(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          final catalog = {for (final item in snapshot.data!) item.id: item};
          final number = NumberFormat.decimalPattern(
            Localizations.localeOf(context).toString(),
          );
          var remaining = completed;
          final rows = <Widget>[];
          final hasExplicitCompletion = exercises.any((exercise) {
            final sets = exercise['sets'];
            return sets is List &&
                sets.any((set) => set is Map && set['completed'] == true);
          });
          for (final exercise in exercises) {
            final sets = exercise['sets'];
            final id = exercise['id'];
            if (sets is! List || id is! String) continue;
            final completedIndexes = hasExplicitCompletion
                ? [
                    for (var index = 0; index < sets.length; index++)
                      if (sets[index] is Map &&
                          (sets[index] as Map)['completed'] == true)
                        index,
                  ]
                : [
                    for (
                      var index = 0;
                      index < math.min(remaining, sets.length);
                      index++
                    )
                      index,
                  ];
            if (completedIndexes.isEmpty) continue;
            if (!hasExplicitCompletion) remaining -= completedIndexes.length;
            final item = catalog[id];
            rows.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(item?.name ?? id, style: AppTypography.body),
              ),
            );
            for (final index in completedIndexes) {
              final set = sets[index];
              if (set is! Map) continue;
              final amount = set['amount'];
              final weight = set['weight'];
              final suffix = item?.unit == 'seg'
                  ? ' s'
                  : item?.unit == 'min'
                  ? ' min'
                  : '';
              final value = amount is num
                  ? '${number.format(amount)}$suffix'
                  : '—';
              final withWeight =
                  item != null &&
                      item.unit == 'reps' &&
                      !item.bodyweight &&
                      weight is num
                  ? '$value × ${number.format(weight)} kg'
                  : value;
              rows.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${context.l10n.workoutSet} ${index + 1}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Text(withWeight, style: AppTypography.caption),
                    ],
                  ),
                ),
              );
            }
            rows.add(const SizedBox(height: 8));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          );
        },
      );
}

/// 设备数据尚不可用时保留版块结构，不推断训练效果。
class _SavedUnavailableSection extends StatelessWidget {
  const _SavedUnavailableSection({
    required this.icon,
    required this.title,
    required this.rows,
  });
  final IconData icon;
  final String title;
  final List<(String, String)> rows;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: AppTypography.section)),
        ],
      ),
      const SizedBox(height: 12),
      for (final row in rows)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white12)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.$1, style: AppTypography.body),
                    if (row.$2.isNotEmpty)
                      Text(
                        row.$2,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              if (row.$2.isNotEmpty) Text('—', style: AppTypography.body),
            ],
          ),
        ),
    ],
  );
}

/// 只展示同账号、同运动类型且真实保存的最近记录。
class _SavedRecentSessions extends StatefulWidget {
  const _SavedRecentSessions({required this.session});
  final Map<String, dynamic> session;
  @override
  State<_SavedRecentSessions> createState() => _SavedRecentSessionsState();
}

class _SavedRecentSessionsState extends State<_SavedRecentSessions> {
  String? _userId;
  bool _loaded = false;
  late Future<List<Map<String, dynamic>>> _sessions;

  @override
  void didUpdateWidget(covariant _SavedRecentSessions oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 编辑成功后重新读取，避免近期训练仍展示修改前的数据。
    if (oldWidget.session != widget.session && _loaded) {
      _sessions = LocalActivitySessionStore(_userId).load();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = AuthScope.maybeOf(context)?.userId;
    if (!_loaded || userId != _userId) {
      _loaded = true;
      _userId = userId;
      _sessions = LocalActivitySessionStore(userId).load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final currentId = widget.session['activityId'];
    final currentName = widget.session['activityName'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.activitySavedRecent, style: AppTypography.section),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _sessions,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                s.activitySavedRecentError,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              );
            }
            if (!snapshot.hasData) {
              return const SizedBox(height: 24);
            }
            final recent = snapshot.data!
                .where(
                  (row) => currentId is String && currentId.isNotEmpty
                      ? row['activityId'] == currentId
                      : currentName is String &&
                            row['activityName'] == currentName,
                )
                .take(7)
                .toList();
            if (recent.isEmpty) {
              return Text(
                s.activitySavedRecentEmpty,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              );
            }
            final dateFormat = DateFormat.yMMMd(
              Localizations.localeOf(context).toString(),
            ).add_Hm();
            return Column(
              children: [
                for (final row in recent)
                  Builder(
                    builder: (context) {
                      final dateValue = row['endedAt'];
                      final date = dateValue is String
                          ? DateTime.tryParse(dateValue)?.toLocal()
                          : null;
                      final durationValue = row['durationMilliseconds'];
                      final duration =
                          durationValue is num &&
                              durationValue.isFinite &&
                              durationValue >= 0
                          ? durationValue.toInt() ~/ 1000
                          : null;
                      final formatted = duration == null
                          ? '—'
                          : '${(duration ~/ 3600).toString().padLeft(2, '0')}:${(duration ~/ 60 % 60).toString().padLeft(2, '0')}:${(duration % 60).toString().padLeft(2, '0')}';
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.white12),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                date == null ? '—' : dateFormat.format(date),
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${s.activityDetailDuration}: $formatted',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
