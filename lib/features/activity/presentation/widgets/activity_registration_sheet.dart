import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../core/auth/auth_session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/widgets/day_calendar.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/activity_workout_history_service.dart';
import '../../data/activity_workout_upload_service.dart';
import '../../data/local_workout_store.dart';
import '../../domain/models/activity_type.dart';
import '../../data/activity_type_directory_service.dart';
import '../localization/activity_type_localizations.dart';
import '../models/workout_draft_exercise.dart';
import 'activity_edit_wheel_picker.dart';
import 'activity_frosted_sheet_header.dart';
import 'activity_selection_sheet.dart';
import 'activity_saved_session_sheet.dart';
import 'activity_type_icon.dart';
import 'activity_effort_scale.dart';
import 'exercise_selection_sheet.dart';
import 'workout_exercise_row.dart';
import 'workout_plan_row.dart';

class ActivityRegistrationSheet extends StatefulWidget {
  const ActivityRegistrationSheet({
    required this.initialDay,
    required this.initialType,
    this.historyService,
    super.key,
  });
  final int initialDay;
  final ActivityType initialType;

  /// 「最近使用」的数据来源。默认走配置好的网络客户端；测试注入假实现。
  final ActivityWorkoutHistoryService? historyService;

  static Future<void> show(
    BuildContext context, {
    int initialDay = 0,
    VoidCallback? onSaved,
    ActivityWorkoutHistoryService? historyService,
  }) async {
    final directory = await ActivityDirectoryStore.instance.ensureLoaded(
      locale: context.l10n.localeName,
    );
    if (!context.mounted) return;
    if (directory == null || directory.types.isEmpty) {
      AppNotice.error(context, context.l10n.authNetworkError);
      return;
    }
    final ownerId = AuthScope.maybeOf(context)?.userId;
    final session = await AppFrostedModalSheet.show<Map<String, Object?>>(
      context,
      topInset: math.max(MediaQuery.viewPaddingOf(context).top, 20) + 34,
      showHandle: false,
      constrainContentHeight: true,
      enableDrag: false,
      barrierDismissible: true,
      waitForExit: true,
      barrierColor: AppColors.contentSheetVeil,
      builder: (_) => ActivityRegistrationSheet(
        initialDay: initialDay,
        initialType: directory.types.first,
        historyService: historyService,
      ),
    );
    if (context.mounted &&
        session != null &&
        AuthScope.maybeOf(context)?.userId == ownerId) {
      onSaved?.call();
      await ActivitySavedSessionSheet.show(context, session);
    }
  }

  @override
  State<ActivityRegistrationSheet> createState() =>
      _ActivityRegistrationSheetState();
}

class _ActivityRegistrationSheetState extends State<ActivityRegistrationSheet> {
  late int day = widget.initialDay.clamp(0, 29);
  late ActivityType type = widget.initialType;
  int duration = 45;
  int effort = 6;
  int? startOverride;
  double? distanceMeters;
  int _poolLengthMeters = 25;
  int _poolLaps = 0;
  int _customMatchSegmentCount = 0;
  final Map<String, int> _manualSegmentDurations = {};
  final Set<String> _manualSegmentDurationEntered = {};
  bool _typeChosen = false;
  bool _saving = false;
  List<String> _recentIds = [];
  List<LocalWorkoutPlan> _templates = [];
  bool _templatesRequested = false;
  List<WorkoutDraftExercise> _exercises = [];
  WorkoutDraftExercise? _expandedExercise;
  String? _ownerId;
  bool _initialized = false;

  // 服务端返回的权威估算；尚未返回或接口不可用时退回本地同公式。
  int? _remoteLoad;
  String? _remoteBand;
  Timer? _loadEstimateDebounce;
  int _loadEstimateSeq = 0;

  bool _durationConfirmed = false;
  bool _effortConfirmed = false;
  bool _remoteOverlap = false;
  List<(DateTime, DateTime)> _pendingTimes = const [];
  final _openedAt = DateTime.now();

  bool get _confirmed => _durationConfirmed && _effortConfirmed;
  bool get _canSave =>
      !_saving && _confirmed && !invalid && !_manualProgressInvalid;
  DateTime get _startedAt => DateTime(
    _openedAt.year,
    _openedAt.month,
    _openedAt.day - day,
    start ~/ 60,
    start % 60,
  );
  bool get _overlaps {
    final begin = _startedAt;
    final end = begin.add(Duration(minutes: duration));
    return _remoteOverlap ||
        _pendingTimes.any(
          (row) => row.$1.isBefore(end) && row.$2.isAfter(begin),
        );
  }

  bool get _hasDistance =>
      type.supportedMetrics.contains('distance') ||
      (type.supportedMetrics.isEmpty &&
          type.hasRouteToggle &&
          type.livePageFamily == ActivityLivePageFamily.map);
  bool get _isPool => type.livePageFamily == ActivityLivePageFamily.pool;
  bool get _isEventStages =>
      type.livePageFamily == ActivityLivePageFamily.eventStages;
  bool get _isMatch => type.livePageFamily == ActivityLivePageFamily.match;

  List<String> get _manualStageKeys {
    if (_isEventStages) return type.eventStageKeys;
    if (!_isMatch) return const [];
    final structure = type.matchStructure;
    if (structure.format == ActivityMatchFormat.rounds) {
      return [for (var i = 1; i <= structure.segmentCount; i++) 'round_$i'];
    }
    if (structure.format == ActivityMatchFormat.periods) {
      final unit = structure.segmentUnit!.name;
      return [for (var i = 1; i <= structure.segmentCount; i++) '${unit}_$i'];
    }
    return [for (var i = 1; i <= _customMatchSegmentCount; i++) 'segment_$i'];
  }

  bool get _manualProgressHasAny => _manualSegmentDurationEntered.isNotEmpty;

  bool get _manualProgressInvalid {
    if (!_manualProgressHasAny) return false;
    final keys = _manualStageKeys;
    if (keys.isEmpty || !keys.every(_manualSegmentDurationEntered.contains)) {
      return true;
    }
    final totalMinutes = keys.fold<int>(
      0,
      (sum, key) => sum + (_manualSegmentDurations[key] ?? 0),
    );
    return totalMinutes > duration;
  }

  Map<String, Object?>? get _manualActivityProgress {
    if (_isPool) {
      if (_poolLaps == 0) return null;
      return {
        'kind': 'pool',
        'schemaVersion': 1,
        'poolLengthMeters': _poolLengthMeters,
        'laps': _poolLaps,
        'distanceMeters': _poolLengthMeters * _poolLaps,
      };
    }
    if ((!_isEventStages && !_isMatch) || !_manualProgressHasAny) return null;
    final keys = _manualStageKeys;
    if (_manualProgressInvalid) return null;
    var elapsed = 0;
    final splits = <Map<String, Object?>>[];
    for (var index = 0; index < keys.length; index++) {
      final seconds = (_manualSegmentDurations[keys[index]] ?? 0) * 60;
      elapsed += seconds;
      splits.add({
        'stage': index + 1,
        if (_isEventStages) 'stageKey': keys[index],
        if (_isMatch) ...{'segmentIndex': index, 'segmentKey': keys[index]},
        'elapsedSeconds': elapsed,
        'durationSeconds': seconds,
      });
    }
    return {
      'kind': _isEventStages ? 'stages' : 'match',
      'schemaVersion': 1,
      if (_isEventStages) 'stageIndex': keys.length,
      if (_isMatch) 'format': type.matchStructure.format.name,
      'stageSplits': splits,
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ownerId = AuthScope.maybeOf(context)?.userId;
    if (_initialized && ownerId == _ownerId) return;
    _initialized = true;
    _ownerId = ownerId;
    _pendingTimes = const [];
    _recentIds = [];
    _templates = [];
    _templatesRequested = false;
    unawaited(_loadRecent(ownerId));
    // 面板打开时先用本地估算占位，再补一次服务端权威值。
    _scheduleLoadEstimate();
  }

  /// 「最近使用」最多列出的条数。
  ///
  /// 传 4 是因为选择页把它排成一行快捷入口，再多会挤成两行、把目录推下去。
  static const _recentLimit = 4;

  late final _history =
      widget.historyService ?? ActivityWorkoutHistoryService();

  /// 加载「最近使用」的运动类型 id。
  ///
  /// 两条来源都要，缺一条就会有明显的空档：
  /// - **服务端**（`GET /me/workouts/recent-activities`）按该类型最近一次训练的
  ///   开始时间倒序，覆盖换设备、重装后本地空库的情况；
  /// - **本地**覆盖刚保存但还没同步成功的那几条，它们此刻在服务端还不存在。
  ///
  /// 所以顺序是「先本地立刻出结果 → 服务端回来再合并覆盖」，而不是等网络：
  /// 断网时这个区块不该整块消失。
  Future<void> _loadRecent(String? ownerId) async {
    final locale = context.l10n.localeName;
    final localIds = await _localRecentIds(ownerId);
    if (!mounted || ownerId != _ownerId) return;
    if (localIds.isNotEmpty) {
      setState(() => _recentIds = localIds.take(_recentLimit).toList());
    }

    var ids = localIds;
    try {
      final remote = await _history.fetchRecentActivities(
        limit: _recentLimit,
        locale: locale,
      );
      final remoteIds = remote.map((item) => item.activityId).toList();
      ids = <String>[
        ...remoteIds,
        ...localIds.where((id) => !remoteIds.contains(id)),
      ].take(_recentLimit).toList(growable: false);
    } catch (_) {
      // 接口不可用时保留本地结果，不清空最近区块、也不弹错。
    }
    if (!mounted || ownerId != _ownerId) return;
    setState(() {
      _recentIds = ids.take(_recentLimit).toList(growable: false);
      // 用户已经自己选过类型就不再改，避免网络回来时把选择顶掉。
      if (!_typeChosen && _recentIds.isNotEmpty) {
        type = resolveActivityType(_recentIds.first) ?? type;
      }
    });
    if (type.usesStrengthSets) unawaited(_loadTemplates());
  }

  /// 本地记录里的类型，按最近一次训练时间倒序去重。
  ///
  /// 不能直接用存储顺序：补录一条昨天的手动活动会 insert 到列表头部（存储按
  /// 写入时间），但它的开始时间更早，不该顶掉今天真正练过的类型。
  Future<List<String>> _localRecentIds(String? ownerId) async {
    try {
      final rows = await LocalActivitySessionStore(ownerId).load();
      if (mounted && ownerId == _ownerId) {
        final intervals = <(DateTime, DateTime)>[];
        for (final row in rows) {
          if (row['syncStatus'] == 'uploaded') continue;
          final begin = DateTime.tryParse("${row['startedAt']}");
          final end = DateTime.tryParse("${row['endedAt']}");
          if (begin != null && end != null && end.isAfter(begin)) {
            intervals.add((begin, end));
          }
        }
        setState(() => _pendingTimes = intervals);
      }
      final sorted = [...rows]
        ..sort((a, b) {
          final left = DateTime.tryParse('${a['startedAt'] ?? ''}');
          final right = DateTime.tryParse('${b['startedAt'] ?? ''}');
          if (left == null || right == null) return 0;
          return right.compareTo(left);
        });
      return sorted
          .map((row) => row['activityId'])
          .whereType<String>()
          .toSet()
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _loadTemplates() async {
    if (_templatesRequested) return;
    _templatesRequested = true;
    final ownerId = _ownerId;
    try {
      final templates = await LocalWorkoutStore(ownerId).load();
      if (!mounted || ownerId != _ownerId) return;
      setState(
        () => _templates = templates
            .where((plan) => plan.origin != WorkoutPlanOrigin.catalog)
            .toList(),
      );
    } catch (_) {
      // Individual exercises can still be entered without a saved template.
    }
  }

  /// 本地兜底：与后端 sRPE 同一个公式（RPE × 分钟）。
  ///
  /// 「断网也能登记」是这个面板的设计前提，所以服务端值缺失时必须仍有数字可
  /// 显示；服务端一旦返回就以它为权威——公式将来要接心率/体重，客户端只是近似。
  int get _localLoad => effort * duration;

  /// 本地档位，档界与后端 `workoutLoadBand` 一致。
  ///
  /// 档位只看 effort、不看负荷值：6 分钟和 90 分钟都该显示「MODERADA」。
  String get _localBand {
    if (effort <= 2) return 'very_light';
    if (effort <= 4) return 'light';
    if (effort <= 6) return 'moderate';
    if (effort <= 8) return 'strong';
    return 'maximum';
  }

  /// 服务端权威值优先，缺失时退回本地估算。
  String get _displayedLoad => '${_remoteLoad ?? _localLoad}';

  /// 负荷带：同样优先服务端下发的枚举，保证与其它端同一档位。
  ///
  /// 档位只下枚举不下载文案——文案要跟客户端语言走，服务端不该维护一份翻译表。
  String _bandLabel(String band) {
    final s = context.l10n;
    switch (band) {
      case 'very_light':
        return s.registrationVeryLight;
      case 'light':
        return s.registrationLight;
      case 'strong':
        return s.registrationStrong;
      case 'maximum':
        return s.registrationMaximum;
      default:
        return s.registrationModerate;
    }
  }

  /// 入参变化后清除旧估算，并在停顿 320ms 后请求服务端，避免拖动时频繁请求。
  void _scheduleLoadEstimate() {
    // Invalidate an in-flight response immediately; the next debounced request
    // may not start for another 320 ms.
    _loadEstimateSeq++;
    _loadEstimateDebounce?.cancel();
    if (_remoteLoad != null || _remoteBand != null || _remoteOverlap) {
      setState(() {
        _remoteOverlap = false;
        _remoteLoad = null;
        _remoteBand = null;
      });
    }
    _loadEstimateDebounce = Timer(
      const Duration(milliseconds: 320),
      _refreshLoadEstimate,
    );
  }

  Future<void> _refreshLoadEstimate() async {
    final token = AuthSession.instance.accessToken;
    if (token == null || token.isEmpty) return;
    final sequence = ++_loadEstimateSeq;
    final effortValue = effort;
    final durationValue = duration;
    try {
      final data = await ApiClient.configured().request(
        'GET',
        ApiEndpoints.workoutLoadEstimate,
        queryParameters: {
          'effort': '$effortValue',
          'startAt': _startedAt.toUtc().toIso8601String(),
          'durationMinutes': '$durationValue',
        },
        expectedAccessToken: token,
      );
      if (!mounted ||
          sequence != _loadEstimateSeq ||
          effort != effortValue ||
          duration != durationValue) {
        return;
      }
      // 服务端会回显参与计算的入参；对不上说明这是更早选择的结果，
      // 即使它是后到达的也不能画上去。
      if (data['effort'] != effortValue ||
          data['durationMinutes'] != durationValue) {
        return;
      }
      final remoteLoad = data['load'];
      final remoteBand = data['band'];
      if (remoteLoad is! int && remoteBand is! String) return;
      setState(() {
        _remoteOverlap = data['hasOverlap'] == true;
        if (remoteLoad is int) _remoteLoad = remoteLoad;
        if (remoteBand is String) _remoteBand = remoteBand;
      });
    } catch (_) {
      // 估算只是辅助信息：接口不可用时保留本地兜底值，不阻断保存。
    }
  }

  @override
  void dispose() {
    _loadEstimateDebounce?.cancel();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final startedAt = _startedAt;
    final elapsed = Duration(minutes: duration);
    final ownerUserId = AuthScope.maybeOf(context)?.userId;
    final activityName = activityTypeLocalizedName(type, context.l10n);
    final activityProgress = _manualActivityProgress;
    final workout = type.usesStrengthSets && _exercises.isNotEmpty
        ? LocalWorkoutPlan(name: activityName, exercises: _exercises)
        : null;
    final session = <String, Object?>{
      'activityId': type.id,
      'activityName': activityName,
      'source': 'manual',
      'startedAt': startedAt.toUtc().toIso8601String(),
      'endedAt': startedAt.add(elapsed).toUtc().toIso8601String(),
      'durationMilliseconds': elapsed.inMilliseconds,
      'effort': effort,
      if (_isPool && _poolLaps > 0) ...{
        'distanceMeters': _poolLengthMeters * _poolLaps,
        'distanceSource': 'manual',
      } else if (_hasDistance && distanceMeters != null) ...{
        'distanceMeters': distanceMeters,
        'distanceSource': 'manual',
      },
      'activityProgress': ?activityProgress,
      if (workout != null) ...{
        'workout': workout.toJson(
          includeCompletion: true,
          completeAllSets: true,
        ),
        'completedSets': workout.setCount,
      },
    };
    setState(() => _saving = true);
    final registrationRoute = ModalRoute.of(context);
    try {
      final saved = await LocalActivitySessionStore(ownerUserId).save(session);
      if (mounted &&
          ownerUserId != null &&
          AuthScope.maybeOf(context)?.userId == ownerUserId) {
        unawaited(
          ActivityWorkoutUploadService().syncOne(ownerUserId, saved).catchError(
            (Object _) {
              // The record stays in the outbox for a later retry.
            },
          ),
        );
      }
      // 保存期间若用户已通过遮罩关闭面板，不能误关闭下层页面。
      if (mounted &&
          registrationRoute?.isCurrent == true &&
          AuthScope.maybeOf(context)?.userId == ownerUserId) {
        Navigator.of(context).pop(saved);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppNotice.error(context, context.l10n.activitySaveError);
    }
  }

  int get start {
    if (startOverride case final value?) return value;
    if (day != 0) return 7 * 60 + 15;
    return math.max(0, _openedAt.hour * 60 + _openedAt.minute - duration);
  }

  bool get invalid =>
      start + duration > 1440 ||
      _startedAt.add(Duration(minutes: duration)).isAfter(DateTime.now());

  void _changeDay(int value) {
    setState(() => day = value);
    _scheduleLoadEstimate();
  }

  String get startText =>
      '${(start ~/ 60).toString().padLeft(2, '0')}:${(start % 60).toString().padLeft(2, '0')}';

  Future<void> chooseType() async {
    final selected = await ActivitySelectionSheet.show(
      context,
      title: context.l10n.registrationModality,
      help: context.l10n.activityEditTypeHelp,
      selectedId: type.id,
      recentIds: _recentIds,
    );
    if (mounted && selected != null) {
      setState(() {
        _typeChosen = true;
        if (selected.id != type.id) {
          distanceMeters = null;
          _poolLengthMeters = 25;
          _poolLaps = 0;
          _customMatchSegmentCount = 0;
          _manualSegmentDurations.clear();
          _manualSegmentDurationEntered.clear();
        }
        type = selected;
      });
      if (selected.usesStrengthSets) unawaited(_loadTemplates());
    }
  }

  Future<void> chooseDay() async {
    final selected = await showDayCalendar(
      context: context,
      selectedDay: day,
      daysCount: 30,
      tone: DayStripTone.ember,
      // 与登记面板使用同一个 Navigator，避免日历被面板遮住。
      useRootNavigator: false,
    );
    if (mounted && selected != null) _changeDay(selected);
  }

  Future<void> chooseStart() async {
    final result = await ActivityEditWheels.time(context, start);
    if (!mounted || result == null) return;
    setState(() => startOverride = result);
    _scheduleLoadEstimate();
  }

  Future<void> chooseDuration() async {
    final result = await ActivityEditWheelPicker.show(
      context,
      title: context.l10n.registrationDuration,
      columns: [
        ActivityWheelColumn(initial: duration ~/ 60, count: 6, unit: 'h'),
        ActivityWheelColumn(
          initial: duration % 60,
          count: 12,
          step: 5,
          unit: 'min',
        ),
      ],
    );
    if (!mounted || result == null) return;
    setState(() {
      _durationConfirmed = true;
      duration = math.max(5, result[0] * 60 + result[1]);
    });
    _scheduleLoadEstimate();
  }

  Future<void> chooseDistance() async {
    final formatter = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final result = await ActivityEditWheelPicker.show(
      context,
      title: context.l10n.activityDistance,
      columns: [
        ActivityWheelColumn(
          initial: (distanceMeters ?? 500) ~/ 500,
          minValue: 1,
          count: 120,
          unit: 'km',
          format: (value) => formatter.format(value / 2),
        ),
      ],
    );
    if (mounted && result != null) {
      setState(() => distanceMeters = result.single * 500.0);
    }
  }

  Future<void> _addExercises() async {
    final selected = await ExerciseSelectionSheet.show(context);
    if (!mounted || selected == null || selected.isEmpty) return;
    setState(() {
      for (final item in selected) {
        final draft = _exercises
            .where((row) => row.exercise.id == item.id)
            .firstOrNull;
        if (draft != null) {
          _expandedExercise = draft;
          continue;
        }
        _expandedExercise = WorkoutDraftExercise.withSets(item, [
          WorkoutDraftSet(amount: item.unit == 'seg' ? 30 : 1, weight: 0),
        ]);
        _exercises.add(_expandedExercise!);
      }
    });
  }

  String dayLabel(int offset) {
    final s = context.l10n;
    if (offset == 0) return s.today;
    if (offset == 1) return s.yesterday;
    final date = DateTime(
      _openedAt.year,
      _openedAt.month,
      _openedAt.day - offset,
    );
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.MMMEd(locale).format(date);
  }

  Widget _manualActivityDetails() {
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    if (_isPool) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(zh ? '泳池数据（选填）' : 'Dados da piscina (opcional)'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final meters in [25, 50])
                ChoiceChip(
                  label: Text('$meters m'),
                  selected: _poolLengthMeters == meters,
                  onSelected: (_) => setState(() => _poolLengthMeters = meters),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(zh ? '完成趟数' : 'Voltas concluídas')),
              IconButton(
                onPressed: _poolLaps == 0
                    ? null
                    : () => setState(() => _poolLaps--),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$_poolLaps'),
              IconButton(
                onPressed: () => setState(() => _poolLaps++),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          Text(
            '${zh ? '总距离' : 'Distância total'}: ${_poolLengthMeters * _poolLaps} m',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      );
    }

    final keys = _manualStageKeys;
    final isContinuousMatch =
        _isMatch &&
        type.matchStructure.format == ActivityMatchFormat.continuous;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(
          zh
              ? (_isEventStages ? '赛事阶段用时（选填）' : '比赛分段用时（选填）')
              : (_isEventStages
                    ? 'Duração das etapas (opcional)'
                    : 'Duração dos segmentos (opcional)'),
        ),
        const SizedBox(height: 4),
        Text(
          zh
              ? '全部留空也可以。填写时请补全每段用时。'
              : 'Opcional. Se preencher, informe todos os segmentos.',
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
        if (isContinuousMatch && keys.isEmpty)
          TextButton.icon(
            onPressed: () => setState(() => _customMatchSegmentCount++),
            icon: const Icon(Icons.add),
            label: Text(zh ? '添加比赛分段' : 'Adicionar segmento'),
          ),
        for (var index = 0; index < keys.length; index++)
          _manualSegmentDurationRow(keys[index], index, zh),
        if (isContinuousMatch && keys.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() {
                final removed = keys.last;
                _manualSegmentDurations.remove(removed);
                _manualSegmentDurationEntered.remove(removed);
                _customMatchSegmentCount--;
              }),
              icon: const Icon(Icons.remove),
              label: Text(zh ? '移除最后一段' : 'Remover último segmento'),
            ),
          ),
        if (_manualProgressHasAny)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _manualSegmentDurations.clear();
                _manualSegmentDurationEntered.clear();
              }),
              icon: const Icon(Icons.clear),
              label: Text(zh ? '清空所有分段用时' : 'Limpar todos os tempos'),
            ),
          ),
        if (_manualProgressInvalid)
          Text(
            _manualSegmentDurationEntered.length < keys.length
                ? (zh
                      ? '请填写所有分段用时，或清空后只保存总时长。'
                      : 'Informe todos os segmentos ou deixe todos vazios.')
                : (zh
                      ? '分段用时总和不能超过训练总时长。'
                      : 'A soma dos segmentos não pode superar a duração total.'),
            style: AppTypography.caption.copyWith(color: AppColors.error),
          ),
      ],
    );
  }

  Widget _manualSegmentDurationRow(String key, int index, bool zh) {
    final value = _manualSegmentDurations[key] ?? 0;
    final label = _manualSegmentLabel(key, index + 1, zh);
    return Row(
      children: [
        Expanded(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        IconButton(
          onPressed: () => setState(() {
            _manualSegmentDurationEntered.add(key);
            _manualSegmentDurations[key] = math.max(0, value - 1);
          }),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text('$value min'),
        IconButton(
          onPressed: () => setState(() {
            _manualSegmentDurationEntered.add(key);
            _manualSegmentDurations[key] = value + 1;
          }),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }

  String _manualSegmentLabel(String key, int index, bool zh) {
    const labels = {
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
    final label = labels[key];
    if (label != null) return zh ? label.$1 : label.$2;
    final match = RegExp(
      r'^(round|half|quarter|period|chukker)_(\d+)$',
    ).firstMatch(key);
    if (match != null) {
      final number = int.tryParse(match.group(2)!) ?? index;
      final type = match.group(1)!;
      if (zh) {
        const names = {
          'round': '回合',
          'half': '半场',
          'quarter': '节',
          'period': '节',
          'chukker': '局',
        };
        return '第$number${names[type]}';
      }
      const names = {
        'round': 'Round',
        'half': 'Half',
        'quarter': 'Quarter',
        'period': 'Period',
        'chukker': 'Chukker',
      };
      return '${names[type]} $number';
    }
    final run = RegExp(r'^run_(\d+)$').firstMatch(key);
    if (run != null) {
      return zh ? '跑步 ${run.group(1)}' : 'Corrida ${run.group(1)}';
    }
    return zh ? '分段 $index' : 'Segmento $index';
  }

  Widget _strengthExercises() {
    final s = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_exercises.isEmpty && _templates.isNotEmpty) ...[
          Row(
            children: [
              Expanded(child: _label(s.registrationUseSavedWorkout)),
              _label('${_templates.length}'),
            ],
          ),
          for (final plan in _templates)
            WorkoutPlanRow(
              icon: const WorkoutRowIcon.plan(),
              title: plan.name,
              subtitle: s.strengthExerciseCount(
                plan.exercises.length,
                plan.setCount,
              ),
              onTap: () => setState(() {
                _exercises = plan.copy().exercises;
                _expandedExercise = null;
              }),
            ),
          const SizedBox(height: AppSpacing.lg),
        ],
        _label(s.workoutExercisesLabel),
        for (var i = 0; i < _exercises.length; i++)
          _exerciseRow(i, _exercises[i]),
        TextButton.icon(
          onPressed: _addExercises,
          icon: const Icon(Icons.add, size: AppSizes.iconSmall),
          label: Text(s.workoutBuilderAdd),
        ),
        if (_exercises.isNotEmpty)
          Text(
            '${s.registrationSets(_exercises.fold<int>(0, (sum, e) => sum + e.sets.length))} · ${NumberFormat.decimalPattern(s.localeName).format(_exercises.fold<double>(0, (sum, e) => sum + e.liftedWeight))} ${s.registrationVolume}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
      ],
    );
  }

  Widget _exerciseRow(int index, WorkoutDraftExercise exercise) {
    return WorkoutExerciseRow(
      key: ObjectKey(exercise),
      item: exercise,
      summary: context.l10n.registrationSets(exercise.sets.length),
      onChanged: () => setState(() {}),
      onRemove: () => setState(() {
        _exercises.remove(exercise);
        if (_expandedExercise == exercise) _expandedExercise = null;
      }),
      onDuplicate: () => setState(() {
        exercise.sets.addAll(exercise.copy().sets);
        _expandedExercise = exercise;
      }),
      onReplace: (next) => setState(() {
        final replacement = exercise.replaceWith(next);
        final existing = _exercises
            .where((row) => row != exercise && row.exercise.id == next.id)
            .firstOrNull;
        if (existing != null) {
          existing.sets.addAll(replacement.sets);
          _exercises.removeAt(index);
          _expandedExercise = existing;
          return;
        }
        _exercises[index] = replacement;
        _expandedExercise = replacement;
      }),
      expanded: _expandedExercise == exercise,
      onToggleExpanded: () => setState(() {
        _expandedExercise = _expandedExercise == exercise ? null : exercise;
      }),
      onPickerVisibilityChanged: (_) {},
      reorderMode: false,
      dragIndex: index,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final content = SizedBox.expand(
      child: Column(
        children: [
          ActivityFrostedSheetHeader(title: s.registrationTitle),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _displayedLoad,
                      style: AppTypography.title.copyWith(
                        fontSize: 48,
                        height: 1,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    Text(
                      s.registrationEstimated.toUpperCase(),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 1.4,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 44),
                _label(s.registrationModality),
                InkWell(
                  key: const Key('registration-modality'),
                  onTap: chooseType,
                  child: Container(
                    height: 72,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0x14ffffff)),
                      ),
                    ),
                    child: Row(
                      children: [
                        ActivityTypeIcon(
                          type: type,
                          fallback: Icons.directions_run,
                          size: 20,
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activityTypeLocalizedName(type, s),
                                style: AppTypography.body.copyWith(
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                s.registrationChange,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textHalf,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: AppColors.textHalf,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _label(s.registrationWhen),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final offset in [0, 1, 2, if (day > 2) day])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _dayChip(
                            dayLabel(offset),
                            day == offset,
                            () => _changeDay(offset),
                          ),
                        ),
                      _dayChip(
                        s.registrationOtherDay,
                        false,
                        chooseDay,
                        icon: Icons.calendar_today_outlined,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _field(
                  s.registrationStart,
                  startText,
                  chooseStart,
                  topBorder: true,
                ),
                _field(
                  s.registrationDuration,
                  duration < 60
                      ? s.activityDurationMinutes('$duration')
                      : s.activityDurationHours(
                          '${duration ~/ 60}',
                          '${duration % 60}',
                        ),
                  chooseDuration,
                ),
                if (_hasDistance)
                  _field(
                    s.activityDistance,
                    distanceMeters == null
                        ? '—'
                        : '${NumberFormat.decimalPattern(Localizations.localeOf(context).toString()).format(distanceMeters! / 1000)} km',
                    chooseDistance,
                  ),
                if (invalid || _overlaps)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      invalid ? s.registrationInvalid : s.registrationOverlap,
                      style: AppTypography.caption.copyWith(
                        fontSize: 13,
                        height: 1.45,
                        color: invalid
                            ? const Color(0xfff1d98c)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                if (_isPool || _isEventStages || _isMatch) ...[
                  const SizedBox(height: 25),
                  _manualActivityDetails(),
                ],
                const SizedBox(height: 25),
                _label(s.registrationEffort),
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '$effort',
                      style: AppTypography.title.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    Text(
                      _bandLabel(_remoteBand ?? _localBand).toUpperCase(),
                      style: AppTypography.caption.copyWith(
                        color: ActivityEffortScale.colors[effort - 1],
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _effortScale(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [s.registrationVeryLight, s.registrationMaximum]
                      .map(
                        (e) => Text(
                          e,
                          style: AppTypography.caption.copyWith(
                            fontSize: 11,
                            color: AppColors.textHalf,
                          ),
                        ),
                      )
                      .toList(),
                ),
                if (type.usesStrengthSets) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _strengthExercises(),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 20,
            child: !_confirmed
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      s.registrationConfirm,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: 200,
              height: 48,
              child: AppButton(
                label: s.registrationSave,
                loading: _saving,
                disabledBackgroundColor: const Color(0xfff4f5f7),
                disabledForegroundColor: const Color(0xff121418),
                onPressed: _canSave ? _save : null,
              ),
            ),
          ),
        ],
      ),
    );
    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(absorbing: _saving, child: content),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: AppTypography.caption.copyWith(
      fontSize: 11,
      letterSpacing: 1.5,
      color: AppColors.textHalf,
    ),
  );
  Widget _dayChip(
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
  }) => Material(
    color: selected ? const Color(0xfff4f5f7) : const Color(0x12ffffff),
    borderRadius: BorderRadius.circular(30),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.black : Colors.white,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: selected ? const Color(0xff121418) : Colors.white,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _field(
    String label,
    String value,
    VoidCallback onTap, {
    bool topBorder = false,
  }) => InkWell(
    onTap: onTap,
    child: Container(
      height: 60,
      decoration: BoxDecoration(
        border: Border(
          top: topBorder
              ? const BorderSide(color: Color(0x14ffffff))
              : BorderSide.none,
          bottom: const BorderSide(color: Color(0x14ffffff)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.body.copyWith(fontSize: 15),
            ),
          ),
          Text(
            value,
            style: AppTypography.title.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    ),
  );
  Widget _effortScale() => ActivityEffortScale(
    key: const Key('registration-effort'),
    value: effort,
    uniformColor: true,
    scaleHeight: 72,
    onChanged: (value) {
      setState(() {
        _effortConfirmed = true;
        effort = value;
      });
      _scheduleLoadEstimate();
    },
  );
}
