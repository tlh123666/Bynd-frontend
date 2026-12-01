import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/design_system.dart';
import '../../../../core/auth/auth_scope.dart';
import '../../data/local_activity_session_store.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../models/exercise_catalog_item.dart';
import 'activity_frosted_sheet_header.dart';

/// 真实本地会话的总结；未采集的健康数据保持不可用状态。
class ActivitySavedSessionSheet extends StatelessWidget {
  const ActivitySavedSessionSheet({required this.session, super.key});
  final Map<String, dynamic> session;

  static Future<void> show(
    BuildContext context,
    Map<String, dynamic> session,
  ) => AppFrostedModalSheet.show<void>(
    context,
    topInset: math.max(MediaQuery.viewPaddingOf(context).top, 20) + 34,
    showHandle: false,
    constrainContentHeight: true,
    barrierColor: AppColors.contentSheetVeil,
    builder: (_) => ActivitySavedSessionSheet(session: session),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final milliseconds = session['durationMilliseconds'];
    final seconds = milliseconds is num && milliseconds >= 0
        ? milliseconds.toInt() ~/ 1000
        : null;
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.hasBoundedHeight
            ? math.min(height, constraints.maxHeight)
            : height;
        return SizedBox(
          height: availableHeight,
          child: Column(
            children: [
              ActivityFrostedSheetHeader(
                title: '',
                height: math.min(62, availableHeight),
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
                              s.activitySavedLocal,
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
                      Text(
                        s.activitySavedAnalysisUnavailable,
                        style: AppTypography.body.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 30),
                      _SavedMetricRow(
                        leftLabel: s.activityDetailDuration,
                        leftValue: time,
                        rightLabel: s.activityDetailCalories,
                        rightValue: '—',
                      ),
                      const SizedBox(height: 24),
                      _SavedMetricRow(
                        leftLabel: s.activityDetailAverageHeartRate,
                        leftValue: '—',
                        rightLabel: s.activityDetailMaximumHeartRate,
                        rightValue: '—',
                      ),
                      const SizedBox(height: 24),
                      _SavedMetricRow(
                        leftLabel: s.activityDetailHighIntensity,
                        leftValue: '—',
                        rightLabel: s.activityDetailEffortPeaks,
                        rightValue: '—',
                      ),
                      const SizedBox(height: 30),
                      SizedBox(
                        height: 145,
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
                      Text(
                        s.activitySavedZonesUnavailable,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final entry in [
                        s.activityDetailZoneRest,
                        s.activityDetailZoneVeryLight,
                        s.activityDetailZoneLight,
                        s.activityDetailZoneModerate,
                        s.activityDetailZoneHard,
                        s.activityDetailZoneMaximum,
                      ].asMap().entries)
                        _SavedZoneRow(
                          index: entry.key,
                          description: entry.value,
                        ),
                      const SizedBox(height: 32),
                      _SavedUnavailableSection(
                        icon: Icons.history,
                        title: s.activitySavedHalves,
                        rows: [
                          (s.activitySavedFirstHalf, s.liveNoSensor),
                          (s.activitySavedSecondHalf, s.liveNoSensor),
                        ],
                      ),
                      const SizedBox(height: 28),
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
                        rightLabel: s.registrationEffort,
                        rightValue: session['effort'] is int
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
        );
      },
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
  const _SavedZoneRow({required this.index, required this.description});
  final int index;
  final String description;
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
                description,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Text('—', style: AppTypography.body),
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
          for (final exercise in exercises) {
            final sets = exercise['sets'];
            final id = exercise['id'];
            if (sets is! List || id is! String || remaining <= 0) continue;
            final used = math.min(remaining, sets.length);
            remaining -= used;
            final item = catalog[id];
            rows.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(item?.name ?? id, style: AppTypography.body),
              ),
            );
            for (var index = 0; index < used; index++) {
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
