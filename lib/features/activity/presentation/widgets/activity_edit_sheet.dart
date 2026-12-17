import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/widgets/day_calendar.dart';
import '../../data/local_activity_session_store.dart';
import '../../domain/models/activity_type.dart';
import '../localization/activity_type_localizations.dart';
import '../models/activity_edit_draft.dart';
import 'activity_edit_effort_selector.dart';
import 'activity_edit_wheel_picker.dart';
import 'activity_frosted_sheet_header.dart';
import 'activity_selection_sheet.dart';
import 'activity_type_icon.dart';
import '../../data/local_workout_store.dart';
import 'workout_builder_sheet.dart';
import 'workout_plan_row.dart';

/// 编辑真实本地运动记录；所有控件只写草稿，保存成功后才返回新快照。
class ActivityEditSheet extends StatefulWidget {
  const ActivityEditSheet({
    required this.session,
    required this.onSave,
    super.key,
  });

  final Map<String, dynamic> session;
  final Future<void> Function(Map<String, Object?> next) onSave;

  static Future<Map<String, Object?>?> show(
    BuildContext context, {
    required Map<String, dynamic> session,
    required Future<void> Function(Map<String, Object?> next) onSave,
  }) => AppFrostedModalSheet.show<Map<String, Object?>>(
    context,
    topInset: math.max(MediaQuery.viewPaddingOf(context).top, 20) + 64,
    showHandle: false,
    maxWidth: 520,
    constrainContentHeight: true,
    enableDrag: false,
    barrierDismissible: false,
    barrierColor: AppColors.contentSheetVeil,
    builder: (_) => ActivityEditSheet(session: session, onSave: onSave),
  );

  @override
  State<ActivityEditSheet> createState() => _ActivityEditSheetState();
}

class _ActivityEditSheetState extends State<ActivityEditSheet> {
  late final ActivityEditDraft draft = ActivityEditDraft(widget.session);
  bool _saving = false;
  Map<String, Object?>? _exerciseChanges;
  Future<List<LocalWorkoutPlan>>? _templates;
  String? _templateOwner;

  Future<void> _editExercises() async {
    final owner = AuthScope.maybeOf(context)?.userId;
    try {
      await WorkoutBuilderSheet.editActivity(
        context,
        {...widget.session, ...?_exerciseChanges},
        (updated) async {
          if (!mounted || AuthScope.maybeOf(context)?.userId != owner) {
            throw StateError('Activity owner changed');
          }
          setState(
            () => _exerciseChanges = {
              'workout': updated['workout'],
              'completedSets': updated['completedSets'],
            },
          );
        },
      );
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.activitySaveError);
    }
  }

  Widget _exerciseFields() {
    final s = context.l10n;
    final raw = (_exerciseChanges ?? widget.session)['workout'];
    final rows = raw is Map ? raw['exercises'] : null;
    final filled = rows is List && rows.isNotEmpty;
    final owner = AuthScope.maybeOf(context)?.userId;
    if (_templateOwner != owner) {
      _templates = null;
      _templateOwner = owner;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!filled)
          FutureBuilder<List<LocalWorkoutPlan>>(
            key: ValueKey(owner),
            future: _templates ??= LocalWorkoutStore(owner).load(),
            builder: (context, snapshot) {
              final plans = snapshot.data?.where(
                (plan) => plan.origin != WorkoutPlanOrigin.catalog,
              );
              if (plans == null || plans.isEmpty) {
                return const SizedBox.shrink();
              }
              return Column(
                children: [
                  _label(s.registrationUseSavedWorkout),
                  for (final plan in plans)
                    WorkoutPlanRow(
                      icon: const WorkoutRowIcon.plan(),
                      title: plan.name,
                      subtitle: s.strengthExerciseCount(
                        plan.exercises.length,
                        plan.setCount,
                      ),
                      onTap: () => setState(
                        () => _exerciseChanges = {
                          'workout': plan.toJson(),
                          'completedSets': 0,
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        if (filled)
          Text(
            s.strengthExerciseCount(
              rows.length,
              rows.whereType<Map>().fold<int>(
                0,
                (n, row) =>
                    n +
                    (row['sets'] is List ? (row['sets'] as List).length : 0),
              ),
            ),
            style: AppTypography.caption,
          ),
        TextButton(
          onPressed: _editExercises,
          child: Text(
            filled ? s.activityDetailEditExercises : s.workoutBuilderAdd,
          ),
        ),
      ],
    );
  }

  String? _error;

  int? get _dayOffset {
    final day = draft.day;
    if (day == null) return null;
    final today = DateTime.now();
    return DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  }

  bool get _supportsDistance {
    final type = draft.type;
    if (type == null) return draft.distanceMeters != null;
    return type.hasRouteToggle ||
        type.usesMachineDistance ||
        type.livePageFamily == ActivityLivePageFamily.pool ||
        (draft.distanceMeters != null && !draft.typeChanged);
  }

  Future<void> _chooseType() async {
    List<String> recentIds = [];
    try {
      final rows = await LocalActivitySessionStore(
        AuthScope.maybeOf(context)?.userId,
      ).load();
      recentIds = rows
          .map((row) => row['activityId'])
          .whereType<String>()
          .toSet()
          .take(4)
          .toList();
    } catch (_) {
      // 历史读取失败不阻止打开完整运动字典。
    }
    if (!mounted) return;
    final selected = await ActivitySelectionSheet.show(
      context,
      title: context.l10n.registrationModality,
      help: context.l10n.activityEditTypeHelp,
      selectedId: draft.type?.id,
      recentIds: recentIds,
    );
    if (!mounted || selected == null) return;
    setState(() {
      draft.typeChanged = selected.id != widget.session['activityId'];
      draft.type = selected;
      _error = null;
    });
  }

  Future<void> _chooseDay() async {
    final offset = _dayOffset;
    final selected = await showDayCalendar(
      context: context,
      selectedDay: math.max(0, offset ?? 0),
      daysCount: math.max(366, (offset ?? 0) + 1),
      tone: DayStripTone.ember,
      // 编辑面板挂在当前 Navigator；日历必须压在该面板上方。
      useRootNavigator: false,
    );
    if (!mounted || selected == null) return;
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day - selected);
    setState(() {
      draft.day = day;
      draft.dayChanged = !DateUtils.isSameDay(day, draft.originalStart);
      _error = null;
    });
  }

  Future<void> _chooseTime() async {
    final value = await ActivityEditWheels.time(
      context,
      draft.minuteOfDay ?? 0,
    );
    if (!mounted || value == null) return;
    setState(() {
      draft.minuteOfDay = value;
      final original = draft.originalStart;
      draft.timeChanged =
          original == null || value != original.hour * 60 + original.minute;
      _error = null;
    });
  }

  Future<void> _chooseDuration() async {
    final value = await ActivityEditWheels.duration(
      context,
      draft.durationMilliseconds ?? 0,
    );
    if (!mounted || value == null) return;
    setState(() {
      draft.durationMilliseconds = value;
      draft.durationChanged =
          draft.durationMilliseconds !=
          ActivityEditDraft(widget.session).durationMilliseconds;
      _error = null;
    });
  }

  Future<void> _chooseDistance() async {
    final value = await ActivityEditWheels.distance(
      context,
      draft.distanceMeters ?? 0,
    );
    if (!mounted || value == null) return;
    setState(() {
      draft.distanceMeters = value;
      final original = widget.session['distanceMeters'];
      draft.distanceChanged = original is! num || value != original.toDouble();
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    Map<String, Object?> next;
    try {
      next = draft.buildSession(
        draft.type == null
            ? null
            : activityTypeLocalizedName(draft.type!, context.l10n),
        DateTime.now(),
      );
    } on FormatException {
      setState(() => _error = context.l10n.activityEditInvalid);
      return;
    }
    final includeExercises =
        draft.type?.usesStrengthSets == true && _exerciseChanges != null;
    if (includeExercises) next.addAll(_exerciseChanges!);
    if (!draft.changed && !includeExercises) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(next);
      if (mounted) Navigator.pop(context, next);
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.activitySaveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final topInset = math.max(MediaQuery.viewPaddingOf(context).top, 20) + 64;
    final height = math.max(
      0.0,
      size.height - topInset - MediaQuery.paddingOf(context).bottom,
    );
    final load = widget.session['load'] ?? widget.session['trainingLoad'];
    final loadText = load is num && load.isFinite && load >= 0
        ? NumberFormat.decimalPattern(
            Localizations.localeOf(context).toString(),
          ).format(load)
        : '—';
    final loadStatus = widget.session['trainingLoadStatus'];
    final locale = Localizations.localeOf(context).toString();
    final dateFormat = DateFormat.yMMMd(locale);
    final duration = draft.durationMilliseconds;
    final durationMinutes = duration == null ? null : (duration / 60000).ceil();
    final distance = draft.distanceMeters;
    final distanceText = distance == null
        ? '—'
        : '${NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: distance % 100 == 0 ? 1 : 2).format(distance / 1000)} km';
    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: SizedBox(
          height: height,
          child: Column(
            children: [
              ActivityFrostedSheetHeader(title: s.activityEditTitle),
              Expanded(
                child: ListView(
                  key: const ValueKey('activity-edit-scroll'),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          loadText,
                          style: AppTypography.page.copyWith(fontSize: 42),
                        ),
                        if (loadStatus is String &&
                            loadStatus.trim().isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              loadStatus.toUpperCase(),
                              style: AppTypography.kicker.copyWith(
                                color: const Color(0xfff1d98c),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 42),
                    _label(s.registrationModality),
                    _typeRow(),
                    const SizedBox(height: 24),
                    _label(s.registrationWhen),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final offset in [
                            0,
                            1,
                            2,
                            if ((_dayOffset ?? -1) > 2) _dayOffset!,
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _dayChip(
                                offset == 0
                                    ? s.today
                                    : offset == 1
                                    ? s.yesterday
                                    : dateFormat.format(
                                        DateTime(
                                          DateTime.now().year,
                                          DateTime.now().month,
                                          DateTime.now().day - offset,
                                        ),
                                      ),
                                _dayOffset == offset,
                                () => setState(() {
                                  final now = DateTime.now();
                                  draft.day = DateTime(
                                    now.year,
                                    now.month,
                                    now.day - offset,
                                  );
                                  draft.dayChanged = !DateUtils.isSameDay(
                                    draft.day,
                                    draft.originalStart,
                                  );
                                  _error = null;
                                }),
                              ),
                            ),
                          _dayChip(
                            s.registrationOtherDay,
                            false,
                            _chooseDay,
                            icon: Icons.calendar_today_outlined,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    _field(
                      s.registrationStart,
                      draft.minuteOfDay == null
                          ? '—'
                          : '${(draft.minuteOfDay! ~/ 60).toString().padLeft(2, '0')}:${(draft.minuteOfDay! % 60).toString().padLeft(2, '0')}',
                      _chooseTime,
                    ),
                    _field(
                      s.registrationDuration,
                      durationMinutes == null ? '—' : '$durationMinutes min',
                      _chooseDuration,
                    ),
                    if (_supportsDistance)
                      _field(s.activityDistance, distanceText, _chooseDistance),
                    const SizedBox(height: 24),
                    ActivityEditEffortSelector(
                      value: draft.effort,
                      onChanged: (value) => setState(() {
                        draft.effort = value;
                        draft.effortChanged = value != widget.session['effort'];
                        _error = null;
                      }),
                    ),
                    if (draft.type?.usesStrengthSets == true) _exerciseFields(),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color: const Color(0xffffa69c),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: 272,
                  height: 48,
                  child: AppButton(
                    label: s.registrationSave,
                    loading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String label) => Text(
    label,
    style: AppTypography.kicker.copyWith(
      color: AppColors.textHalf,
      fontSize: 11,
      letterSpacing: 1.5,
    ),
  );

  Widget _typeRow() {
    final type = draft.type;
    return InkWell(
      onTap: _chooseType,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0x14ffffff))),
        ),
        child: Row(
          children: [
            if (type != null)
              ActivityTypeIcon(type: type, fallback: Icons.directions_run)
            else
              const Icon(Icons.sports, size: 20, color: AppColors.textHalf),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type == null
                        ? switch (widget.session['activityName']) {
                            final String name when name.trim().isNotEmpty =>
                              name,
                            _ => '—',
                          }
                        : activityTypeLocalizedName(type, context.l10n),
                    style: AppTypography.body.copyWith(fontSize: 16),
                  ),
                  Text(
                    context.l10n.registrationChange,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textHalf,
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
    );
  }

  Widget _dayChip(
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
  }) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: Material(
      color: selected ? const Color(0xfff4f5f7) : const Color(0x12ffffff),
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: selected
                      ? const Color(0xff121418)
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _field(String label, String value, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Container(
      height: 60,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14ffffff))),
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
              fontSize: 23,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    ),
  );
}
