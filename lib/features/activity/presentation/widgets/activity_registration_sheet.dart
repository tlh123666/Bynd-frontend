import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/widgets/day_calendar.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/activity_workout_upload_service.dart';
import '../../data/local_workout_store.dart';
import '../../domain/models/activity_type.dart';
import '../../domain/models/activity_type_catalog.dart';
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

class ActivityRegistrationSheet extends StatefulWidget {
  const ActivityRegistrationSheet({required this.initialDay, super.key});
  final int initialDay;

  static Future<void> show(
    BuildContext context, {
    int initialDay = 0,
    VoidCallback? onSaved,
  }) async {
    final ownerId = AuthScope.maybeOf(context)?.userId;
    final session = await AppFrostedModalSheet.show<Map<String, Object?>>(
      context,
      topInset: math.max(MediaQuery.viewPaddingOf(context).top, 20) + 34,
      showHandle: false,
      enableDrag: false,
      barrierDismissible: true,
      waitForExit: true,
      barrierColor: AppColors.contentSheetVeil,
      builder: (_) => ActivityRegistrationSheet(initialDay: initialDay),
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
  late ActivityType type =
      resolveActivityType('corrida') ?? ActivityTypeCatalog.all.first;
  int duration = 45;
  int effort = 6;
  int? startOverride;
  double? distanceMeters;
  bool _durationConfirmed = false;
  bool _effortConfirmed = false;
  bool _typeChosen = false;
  bool _saving = false;
  List<String> _recentIds = [];
  List<LocalWorkoutPlan> _templates = [];
  bool _templatesRequested = false;
  List<WorkoutDraftExercise> _exercises = [];
  WorkoutDraftExercise? _expandedExercise;
  String? _ownerId;
  bool _initialized = false;

  bool get _canSave =>
      !invalid && !_saving && _durationConfirmed && _effortConfirmed;
  bool get _hasDistance => type.hasRouteToggle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ownerId = AuthScope.maybeOf(context)?.userId;
    if (_initialized && ownerId == _ownerId) return;
    _initialized = true;
    _ownerId = ownerId;
    _templates = [];
    _templatesRequested = false;
    unawaited(_loadRecent(ownerId));
  }

  Future<void> _loadRecent(String? ownerId) async {
    try {
      final rows = await LocalActivitySessionStore(ownerId).load();
      if (!mounted || ownerId != _ownerId) return;
      final ids = rows
          .map((row) => row['activityId'])
          .whereType<String>()
          .toSet();
      setState(() {
        _recentIds = ids.take(4).toList();
        if (!_typeChosen && ids.isNotEmpty) {
          type = resolveActivityType(ids.first) ?? type;
        }
      });
    } catch (_) {
      // History is optional when starting a new record.
    }
    if (mounted && ownerId == _ownerId && type.usesStrengthSets) {
      unawaited(_loadTemplates());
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
            .where((plan) => !plan.id.startsWith('demo:'))
            .toList(),
      );
    } catch (_) {
      // Individual exercises can still be entered without a saved template.
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final now = DateTime.now();
    final startedAt = DateTime(
      now.year,
      now.month,
      now.day - day,
      start ~/ 60,
      start % 60,
    );
    final elapsed = Duration(minutes: duration);
    final ownerUserId = AuthScope.maybeOf(context)?.userId;
    final activityName = activityTypeLocalizedName(type, context.l10n);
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
      if (_hasDistance && distanceMeters != null) ...{
        'distanceMeters': distanceMeters,
        'distanceSource': 'manual',
      },
      if (workout != null) ...{
        'workout': workout.toJson(),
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

  // 原型公式仅用于演示，不表示已接入设备数据或经过验证的健康算法。
  int get load => (100 * (1 - math.exp(-effort * duration / 360))).round();
  int get start {
    if (startOverride case final value?) return value;
    if (day != 0) return 7 * 60 + 15;
    final now = DateTime.now();
    return math.max(0, now.hour * 60 + now.minute - duration);
  }

  bool get invalid {
    final now = DateTime.now();
    return start + duration > 24 * 60 ||
        (day == 0 && start + duration > now.hour * 60 + now.minute);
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
        if (selected.id != type.id) distanceMeters = null;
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
    if (mounted && selected != null) setState(() => day = selected);
  }

  Future<void> chooseStart() async {
    final result = await ActivityEditWheels.time(context, start);
    if (mounted && result != null) setState(() => startOverride = result);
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
      duration = math.max(5, result[0] * 60 + result[1]);
      _durationConfirmed = true;
    });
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
    final now = DateTime.now();
    final date = DateTime(now.year, now.month, now.day - offset);
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.MMMEd(locale).format(date);
  }

  Widget _strengthExercises() {
    final s = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_exercises.isEmpty && _templates.isNotEmpty) ...[
          _label(s.registrationUseSavedWorkout),
          for (final plan in _templates)
            _field(
              plan.name,
              '${plan.setCount}',
              () => setState(() {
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
    final screen = MediaQuery.sizeOf(context);
    final top = math.max(MediaQuery.viewPaddingOf(context).top, 20) + 34;
    final height = math.max(
      0.0,
      screen.height - top - MediaQuery.viewPaddingOf(context).bottom,
    );
    final content = SizedBox(
      height: height,
      child: Column(
        children: [
          ActivityFrostedSheetHeader(
            title: s.registrationTitle,
            height: math.min(62, height),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$load',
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
                            () => setState(() => day = offset),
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
                if (invalid)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      s.registrationInvalid,
                      style: const TextStyle(
                        color: Color(0xffffa69c),
                        fontSize: 12,
                      ),
                    ),
                  ),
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
                      (effort <= 2
                              ? s.registrationVeryLight
                              : effort <= 4
                              ? s.registrationLight
                              : effort <= 6
                              ? s.registrationModerate
                              : effort <= 8
                              ? s.registrationStrong
                              : s.registrationMaximum)
                          .toUpperCase(),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: 200,
              height: 48,
              child: AppButton(
                label: s.registrationSave,
                loading: _saving,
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
    onChanged: (value) => setState(() {
      effort = value;
      _effortConfirmed = true;
    }),
  );
}
