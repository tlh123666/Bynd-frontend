import 'dart:async';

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
import '../widgets/activity_workout_load_trend_card.dart';
import '../widgets/activity_type_icon.dart';

class ActivityHistoryPage extends StatefulWidget {
  const ActivityHistoryPage({
    this.historyService,
    this.initialWorkoutId,
    this.initialWorkout,
    super.key,
  });

  final ActivityWorkoutHistoryService? historyService;
  final String? initialWorkoutId;
  final ActivityWorkoutSummary? initialWorkout;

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
  bool _loadingLoadTrend = true;
  String? _remoteError;
  String? _localError;
  String? _nextCursor;
  String? _ownerId;
  bool _loadTrendUnavailable = false;
  int _loadGeneration = 0;
  List<ActivityWorkoutSummary> _remote = [];
  List<Map<String, dynamic>> _local = [];
  ActivityWorkoutLoadTrend? _loadTrend;

  bool _initialized = false;
  bool _initialWorkoutOpened = false;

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
        _loadTrend = null;
        _loadTrendUnavailable = false;
        _loadingLoadTrend = true;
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
    _openInitialWorkoutIfRequested();
    unawaited(_loadLoadTrend(generation, ownerId));
  }

  void _openInitialWorkoutIfRequested() {
    final id = widget.initialWorkoutId;
    if (id == null || id.isEmpty || _initialWorkoutOpened) return;
    final entry =
        _entries.where((entry) {
          return entry.remote?.id == id ||
              entry.local?['sessionId'] == id ||
              entry.local?['remoteWorkoutId'] == id;
        }).firstOrNull ??
        (widget.initialWorkout?.id == id
            ? _HistoryEntry.remote(
                widget.initialWorkout!,
                _local.where((row) => row['remoteWorkoutId'] == id).firstOrNull,
              )
            : null);
    if (entry == null) return;
    _initialWorkoutOpened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openEntry(entry);
    });
  }

  Future<void> _loadLoadTrend(int generation, String? ownerId) async {
    if (mounted) {
      setState(() {
        _loadingLoadTrend = true;
        _loadTrendUnavailable = false;
      });
    }
    try {
      final trend = await _service.fetchLoadTrend();
      if (!mounted || generation != _loadGeneration || ownerId != _ownerId) {
        return;
      }
      setState(() {
        _loadTrend = trend;
        _loadTrendUnavailable = false;
      });
    } catch (_) {
      if (mounted && generation == _loadGeneration && ownerId == _ownerId) {
        setState(() {
          _loadTrend = null;
          _loadTrendUnavailable = true;
        });
      }
    } finally {
      if (mounted && generation == _loadGeneration && ownerId == _ownerId) {
        setState(() => _loadingLoadTrend = false);
      }
    }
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
    final entries = <_HistoryEntry>[
      for (final item in _remote)
        _HistoryEntry.remote(
          item,
          _local.where((row) => row['remoteWorkoutId'] == item.id).firstOrNull,
        ),
      for (final session in _local)
        if (LocalActivitySessionStore.showLocal(
          session,
          remoteAvailable: _remoteError == null || _remote.isNotEmpty,
        ))
          _HistoryEntry.local(session),
    ];
    entries.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return entries;
  }

  Future<void> _openEntry(_HistoryEntry entry) async {
    // A remote history row may carry its local outbox copy for editing and
    // display metadata. Prefer the server detail whenever the remote record
    // exists, otherwise new server-computed fields (such as strength volume)
    // are lost by opening that stale local snapshot.
    if (entry.remote == null && entry.localSession != null) {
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
    final generation = _loadGeneration;
    final strings = context.l10n;
    final activity = resolveActivityType(summary.activityId);
    final title = activity == null
        ? summary.activityId
        : activityTypeLocalizedName(activity, strings);

    // 首屏只需要一张画得出来的轨迹：一次请求拿服务端抽稀后的副本。全量原始点
    // 留到用户真的要编辑时再按页拉（见 routeLoader），这样打开详情不再发几十个
    // 串行请求，而编辑保存时也不会把几千个点覆盖成几百个。
    ActivityWorkoutRoute? routePreview;
    final expectsRoute = detail['hasRoute'] == true;
    if (expectsRoute) {
      try {
        routePreview = await _service.fetchRoutePreview(summary.id);
      } catch (_) {
        // Keep summary metrics readable. Editing still requires all points.
      }
      if (!mounted || generation != _loadGeneration) return;
    }
    final routeParts = _groupRouteParts(
      routePreview?.points ?? const <Map<String, dynamic>>[],
    );

    final remoteSession = <String, dynamic>{
      ...detail,
      'remoteWorkoutId': summary.id,
      'remoteOnly': true,
      'isTraining': ActivityTrainingScope.isTrainingId(summary.activityId),
      'activityId': summary.activityId,
      'activityName': title,
      'startedAt': detail['startAt'] ?? summary.startAt.toIso8601String(),
      'endedAt': detail['endAt'] ?? summary.endAt.toIso8601String(),
      'durationMilliseconds': detail['durationMilliseconds'] is num
          ? (detail['durationMilliseconds'] as num).toInt()
          : summary.activeSeconds * 1000,
      'routeSegments': routeParts,
      'routeSampled':
          expectsRoute &&
          (routePreview == null || routePreview.sampled || routeParts.isEmpty),
      'routeSplits': routePreview?.splits,
    };
    if (!mounted) return;
    await ActivitySavedSessionSheet.show(
      context,
      remoteSession,
      routeLoader: !expectsRoute
          ? null
          : () async =>
                _groupRouteParts(await _service.fetchRoutePoints(summary.id)),
    );
    if (mounted) await _loadFirstPage();
  }

  /// 按 (segment, part) 把服务端轨迹点分组，并补上本地命名的时间与速度字段。
  List<List<Map<String, dynamic>>> _groupRouteParts(
    List<Map<String, dynamic>> points,
  ) {
    final parts = <String, List<Map<String, dynamic>>>{};
    for (final point in points) {
      final segmentIndex = point['segmentIndex'];
      final routePartIndex = point['routePartIndex'];
      if (segmentIndex is! num || routePartIndex is! num) continue;
      final key = '${segmentIndex.toInt()}:${routePartIndex.toInt()}';
      parts.putIfAbsent(key, () => <Map<String, dynamic>>[]).add({
        ...point,
        // Local route editors and split calculation use timestamp and
        // speedMetersPerSecond; the history API names them recordedAt/speedMps.
        'timestamp': point['recordedAt'],
        'speedMetersPerSecond': point['speedMps'],
      });
    }
    return parts.values.toList(growable: false);
  }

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
                          const SizedBox(height: 24),
                          ActivityWorkoutLoadTrendCard(
                            trend: _loadTrend,
                            loading: _loadingLoadTrend,
                            unavailable: _loadTrendUnavailable,
                            onRetry: () =>
                                _loadLoadTrend(_loadGeneration, _ownerId),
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

  /// 这次训练给当天贡献的负荷。服务端记录直接用它算好的值；还没同步的本地
  /// 记录用同一公式补算，这样列表里两个来源的数字可以直接相加对上趋势图。
  int? get load {
    final remoteLoad = remote?.load;
    if (remoteLoad != null) return remoteLoad;
    final effort = local?['effort'];
    if (effort is! num || effort < 1 || effort > 10) return null;
    if (activeSeconds <= 0) return null;
    return (effort * activeSeconds / 60).round();
  }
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
      // 设计稿的历史列表把负荷放在行尾（数字 + "carga"），不放大数字也不加
      // 单位后缀——一条训练对当天趋势图贡献的就是这个数。
      trailing: entry.load == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${entry.load}', style: AppTypography.label),
                Text(
                  strings.activityLoadUnit,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
      onTap: onTap,
    );
  }
}
