import 'package:flutter/material.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../core/network/api_client.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/navigation/app_quick_action_navigation.dart';
import '../../../../shared/navigation/app_tab_navigation.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../data/activity_workout_history_service.dart';
import '../../data/local_activity_session_store.dart';
import '../../data/activity_type_directory_service.dart';
import '../../domain/services/activity_training_scope.dart';
import '../localization/activity_type_localizations.dart';
import '../widgets/activity_saved_session_sheet.dart';
import '../widgets/activity_type_icon.dart';

class ActivityHistoryPage extends StatefulWidget {
  const ActivityHistoryPage({this.historyService, super.key});

  final ActivityWorkoutHistoryService? historyService;

  @override
  State<ActivityHistoryPage> createState() => _ActivityHistoryPageState();
}

class _ActivityHistoryPageState extends State<ActivityHistoryPage> {
  final _moreKey = GlobalKey();
  late final _service =
      widget.historyService ?? ActivityWorkoutHistoryService();
  Rect? _origin;
  bool _menuOpen = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _remoteError;
  String? _localError;
  String? _nextCursor;
  String? _ownerId;
  int _loadGeneration = 0;
  List<ActivityWorkoutSummary> _remote = [];
  List<Map<String, dynamic>> _local = [];

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = AuthScope.maybeOf(context)?.userId;
    if (!_initialized || owner != _ownerId) {
      _ownerId = owner;
      _initialized = true;
      _loadFirstPage();
    }
  }

  Future<void> _loadFirstPage() async {
    final generation = ++_loadGeneration;
    final ownerId = _ownerId;
    if (mounted) {
      setState(() {
        _loading = true;
        _remoteError = null;
        _localError = null;
        _remote = [];
        _local = [];
        _nextCursor = null;
      });
    }
    final results = await Future.wait<Object?>(
      [
        _service.fetchPage(),
        LocalActivitySessionStore(ownerId).load(),
        ActivityDirectoryStore.instance.ensureLoaded(
          locale: context.l10n.localeName,
        ),
      ].map((future) async {
        try {
          return await future;
        } catch (error) {
          return error;
        }
      }),
    );
    if (!mounted || generation != _loadGeneration) return;
    final remoteResult = results[0];
    final localResult = results[1];
    setState(() {
      if (remoteResult is ActivityWorkoutHistoryPage) {
        _remote = remoteResult.items;
        _nextCursor = remoteResult.nextCursor;
      } else {
        _remoteError = _errorText(remoteResult);
        _remote = [];
        _nextCursor = null;
      }
      if (localResult is List<Map<String, dynamic>>) {
        _local = localResult;
      } else {
        _localError = _errorText(localResult);
        _local = [];
      }
      _loading = false;
    });
  }

  String _errorText(Object? error) => error is ApiException
      ? error.message
      : context.l10n.workoutHistoryLoadError;

  Future<void> _loadMore() async {
    final cursor = _nextCursor;
    if (cursor == null || _loadingMore) return;
    final generation = _loadGeneration;
    setState(() => _loadingMore = true);
    try {
      final page = await _service.fetchPage(cursor: cursor);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        final existing = _remote.map((item) => item.id).toSet();
        _remote = [
          ..._remote,
          ...page.items.where((item) => existing.add(item.id)),
        ];
        _nextCursor = page.nextCursor;
        _remoteError = null;
      });
    } catch (error) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _remoteError = _errorText(error));
      }
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() => _loadingMore = false);
      }
    }
  }

  void _openMenu() {
    final box = _moreKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    setState(() {
      _origin = box.localToGlobal(Offset.zero) & box.size;
      _menuOpen = true;
    });
  }

  void _onQuickAction(AppQuickAction action) {
    if (AppQuickActionNavigation.open(
      context,
      action,
      onActivityChanged: action == AppQuickAction.logActivity
          ? () {
              if (mounted) _loadFirstPage();
            }
          : null,
    )) {
      return;
    }
    if (action == AppQuickAction.dayReview || action == AppQuickAction.meal) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DiaryPage(
            openRecord: true,
            initialTracker: action == AppQuickAction.meal ? 'almoco' : null,
          ),
        ),
      );
    } else {
      AppNotice.show(
        context,
        kind: AppNoticeKind.info,
        message: context.l10n.comingSoon(
          action.localizedLabel(context.l10n).replaceAll('\n', ' '),
        ),
      );
    }
  }

  List<_HistoryEntry> get _entries {
    final remoteIds = _remote.map((item) => item.id).toSet();
    final entries = <_HistoryEntry>[
      for (final item in _remote)
        _HistoryEntry.remote(
          item,
          _local.where((row) => row['remoteWorkoutId'] == item.id).firstOrNull,
        ),
      for (final session in _local)
        if (session['syncStatus'] != 'uploaded' ||
            session['remoteWorkoutId'] is! String ||
            !remoteIds.contains(session['remoteWorkoutId']))
          _HistoryEntry.local(session),
    ];
    entries.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return entries;
  }

  Future<void> _openEntry(_HistoryEntry entry) async {
    if (entry.localSession != null) {
      await ActivitySavedSessionSheet.show(context, entry.localSession!);
      if (mounted) await _loadFirstPage();
      return;
    }
    final summary = entry.remote!;
    final generation = _loadGeneration;
    try {
      final detail = await _service.fetchDetail(summary.id);
      if (!mounted || generation != _loadGeneration) return;
      await _showRemoteDetail(summary, detail);
    } catch (error) {
      if (mounted) {
        AppNotice.show(
          context,
          kind: AppNoticeKind.error,
          message: _errorText(error),
        );
      }
    }
  }

  Future<void> _showRemoteDetail(
    ActivityWorkoutSummary summary,
    Map<String, dynamic> detail,
  ) async {
    final strings = context.l10n;
    final rawWorkout = detail['workout'];
    final exercises = rawWorkout is Map && rawWorkout['exercises'] is List
        ? (rawWorkout['exercises'] as List).whereType<Map>().toList()
        : const <Map>[];
    final activity = resolveActivityType(summary.activityId);
    final title = activity == null
        ? summary.activityId
        : activityTypeLocalizedName(activity, strings);
    if (detail['source'] == 'manual') {
      await ActivitySavedSessionSheet.show(context, {
        ...detail,
        'activityName': title,
        'startedAt': detail['startAt'] ?? summary.startAt.toIso8601String(),
        'endedAt': detail['endAt'] ?? summary.endAt.toIso8601String(),
        'durationMilliseconds':
            detail['durationMilliseconds'] ?? summary.activeSeconds * 1000,
      }, readOnly: true);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xff191615),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.section),
              const SizedBox(height: 6),
              Text(_dateTime(summary.startAt), style: AppTypography.caption),
              const SizedBox(height: 18),
              _detailLine(
                strings.workoutHistoryActiveTime,
                '${summary.activeSeconds ~/ 60} min',
              ),
              if (summary.averageHeartRate != null)
                _detailLine(
                  strings.workoutHistoryHeartRate,
                  '${summary.averageHeartRate} bpm',
                ),
              if (summary.calories != null)
                _detailLine(
                  strings.activityMetricActiveCalories,
                  '${summary.calories} kcal',
                ),
              if (exercises.isNotEmpty) ...[
                const SizedBox(height: 14),
                for (final exercise in exercises)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(
                      '${exercise['name'] ?? exercise['exerciseId'] ?? ''} · ${exercise['sets'] is List ? (exercise['sets'] as List).length : 0}',
                      style: AppTypography.body,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailLine(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppTypography.caption)),
        Text(value, style: AppTypography.label),
      ],
    ),
  );

  String _dateTime(DateTime value) =>
      '${value.toLocal().year}-${value.toLocal().month.toString().padLeft(2, '0')}-${value.toLocal().day.toString().padLeft(2, '0')}  ${value.toLocal().hour.toString().padLeft(2, '0')}:${value.toLocal().minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final entries = _entries;
    // The list keeps every recorded activity. Only the summary counters
    // follow the training scope, matching goals, challenges and AI context.
    final trainingEntries = entries.where((entry) {
      final local = entry.localSession;
      if (local != null) {
        return ActivityTrainingScope.isTrainingSession(local);
      }
      final remote = entry.remote;
      return remote == null ||
          ActivityTrainingScope.isTrainingId(remote.activityId);
    }).toList();
    final totalMinutes = trainingEntries.fold<int>(
      0,
      (sum, entry) => sum + entry.activeSeconds ~/ 60,
    );
    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          backgroundColor: const Color(0xff100e0d),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xff39251d),
                  Color(0xff151110),
                  Color(0xff100e0d),
                ],
                stops: [0, .35, 1],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  AppPageHeader(
                    title: Text(strings.history, style: AppTypography.title),
                    leading: Semantics(
                      label: strings.back,
                      button: true,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const AppSvgIcon(AppSvgAssets.back, size: 21),
                      ),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _loadFirstPage,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(21, 26, 21, 125),
                        children: [
                          Text(
                            strings.activities,
                            style: AppTypography.kicker.copyWith(
                              color: AppColors.sage,
                              fontSize: 11,
                              letterSpacing: 1.54,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${trainingEntries.length}',
                            style: AppTypography.hero.copyWith(
                              fontSize: 48,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                          Text(
                            strings.workoutHistorySessions,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            strings.workoutHistoryTotalActiveMinutes(
                              totalMinutes,
                            ),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 28),
                          if (_loading)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(30),
                                child: CircularProgressIndicator(),
                              ),
                            ),
                          if (_remoteError != null)
                            _errorCard(_remoteError!, _loadFirstPage),
                          if (_localError != null)
                            _errorCard(_localError!, _loadFirstPage),
                          if (!_loading &&
                              entries.isEmpty &&
                              _remoteError == null &&
                              _localError == null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 60),
                              child: Center(
                                child: Text(
                                  strings.workoutHistoryEmpty,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          for (
                            var index = 0;
                            index < entries.length;
                            index++
                          ) ...[
                            _HistoryRow(
                              entry: entries[index],
                              onTap: () => _openEntry(entries[index]),
                            ),
                            if (index + 1 < entries.length)
                              const Divider(
                                height: 1,
                                color: AppColors.divider,
                              ),
                          ],
                          if (_nextCursor != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: OutlinedButton(
                                onPressed: _loadingMore ? null : _loadMore,
                                child: _loadingMore
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(strings.workoutHistoryLoadMore),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: AppBottomNav(
            selectedIndex: null,
            moreButtonKey: _moreKey,
            moreOpen: _menuOpen,
            onDestinationSelected: (index) => AppTabNavigation.open(
              context,
              index,
              origin: 'activity',
              pageKey: 'activity-history',
            ),
            onMorePressed: _openMenu,
          ),
        ),
        if (_menuOpen)
          Positioned.fill(
            child: AppQuickActionsOverlay(
              origin: _origin!,
              onClose: () => setState(() => _menuOpen = false),
              onActionSelected: _onQuickAction,
            ),
          ),
      ],
    );
  }

  Widget _errorCard(String message, VoidCallback retry) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: const Color(0xFF2A201D),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: AppTypography.caption)),
            TextButton(
              onPressed: retry,
              child: Text(context.l10n.workoutHistoryRetry),
            ),
          ],
        ),
      ),
    ),
  );
}

class _HistoryEntry {
  const _HistoryEntry.remote(this.remote, this.localSession) : local = null;
  const _HistoryEntry.local(Map<String, dynamic> session)
    : local = session,
      localSession = session,
      remote = null;

  final ActivityWorkoutSummary? remote;
  final Map<String, dynamic>? localSession;
  final Map<String, dynamic>? local;

  DateTime get startedAt =>
      remote?.startAt ??
      DateTime.tryParse('${local?['startedAt'] ?? ''}') ??
      DateTime.fromMillisecondsSinceEpoch(0);
  int get activeSeconds =>
      remote?.activeSeconds ??
      ((local?['durationMilliseconds'] as num?)?.toInt() ?? 0) ~/ 1000;
  String get activityId =>
      remote?.activityId ?? '${local?['activityId'] ?? ''}';
  String get syncStatus => '${local?['syncStatus'] ?? 'uploaded'}';
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.onTap});
  final _HistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final type = resolveActivityType(entry.activityId);
    final title = entry.local?['activityName'] is String
        ? entry.local!['activityName'] as String
        : type == null
        ? entry.activityId
        : activityTypeLocalizedName(type, strings);
    final date = entry.startedAt.toLocal();
    final meta =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} · ${entry.activeSeconds ~/ 60} min';
    final status = entry.syncStatus;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 5),
      leading: type == null
          ? const Icon(Icons.fitness_center, color: AppColors.textSecondary)
          : ActivityTypeIcon(type: type, fallback: Icons.fitness_center),
      title: Text(title, style: AppTypography.label),
      subtitle: Text(
        '$meta${status == 'failed'
            ? ' · ${strings.workoutHistoryUploadFailed}'
            : status == 'pending' || status == 'uploading'
            ? ' · ${strings.workoutHistoryPending}'
            : ''}',
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}
