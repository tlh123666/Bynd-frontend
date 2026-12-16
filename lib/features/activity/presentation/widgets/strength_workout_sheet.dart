import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../core/auth/auth_scope.dart';
import '../../data/local_workout_store.dart';
import '../../data/workout_template_catalog_api.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/models/activity_type.dart';
import '../localization/activity_type_localizations.dart';

import 'workout_builder_sheet.dart';
import 'workout_plan_row.dart';
import 'workout_delete_confirmation_sheet.dart';
import 'activity_frosted_sheet_header.dart';

/// 力量训练选择叶片；示例和本地模板分别标记来源。
class StrengthWorkoutSheet extends StatefulWidget {
  const StrengthWorkoutSheet({
    required this.activity,
    this.localPlans = const [],
    this.loadFailed = false,
    required this.store,
    required this.demoPlans,
    required this.demoCursor,
    required this.demoLocale,
    this.onCatalogPageLoaded,
    this.onCatalogLoadFailed,
    required this.hiddenDemoIds,
    super.key,
  });
  final ActivityType activity;
  final List<LocalWorkoutPlan> localPlans;
  final bool loadFailed;
  final LocalWorkoutStore store;
  final List<LocalWorkoutPlan> demoPlans;
  final String? demoCursor;
  final String demoLocale;
  final void Function(WorkoutTemplateCatalogPage page)? onCatalogPageLoaded;
  final VoidCallback? onCatalogLoadFailed;
  final Set<String> hiddenDemoIds;

  /// 选择新建时先关闭本叶片；编辑器关闭后恢复训练列表。
  static Future<StrengthWorkoutResult?> show(
    BuildContext context,
    ActivityType activity,
  ) async {
    // 按登录用户隔离本地模板，访客使用独立命名空间。
    final store = LocalWorkoutStore(AuthScope.maybeOf(context)?.userId);
    final s = context.l10n;
    // 模板目录不在弹层前预取：一次网络往返最长要等 15s 连接 + 30s 接收
    // （ApiClient 默认超时），用户点一下会看到十几秒的空白，弱网/离线必然踩。
    // 面板先弹出，首屏由 _StrengthWorkoutSheetState 自己拉。
    List<LocalWorkoutPlan> demos = [];
    String? demoCursor;
    final demoLocale = s.localeName.replaceAll('_', '-');
    while (context.mounted) {
      List<LocalWorkoutPlan> plans = [];
      Set<String> hidden = {};
      var loadFailed = false;
      try {
        plans = await store.load();
        hidden = await store.hiddenDemoIds();
      } catch (_) {
        loadFailed = true;
      }
      if (!context.mounted) return null;
      final action = await AppFrostedModalSheet.show<_StrengthAction>(
        context,
        topInset: math.max(MediaQuery.viewPaddingOf(context).top, 20) + 34,
        showHandle: false,
        barrierColor: AppColors.contentSheetVeil,
        waitForExit: true,
        builder: (_) => StrengthWorkoutSheet(
          activity: activity,
          localPlans: plans,
          loadFailed: loadFailed,
          store: store,
          demoPlans: demos,
          demoCursor: demoCursor,
          demoLocale: demoLocale,
          onCatalogPageLoaded: (page) {
            demos = [...demos, ...page.items];
            demoCursor = page.nextCursor;
          },
          hiddenDemoIds: hidden,
        ),
      );
      if (!context.mounted || action == null) return null;
      if (action.kind == _StrengthActionKind.start) {
        return StrengthWorkoutResult(action.plan?.copy());
      }
      final plan = await WorkoutBuilderSheet.show(
        context,
        store: store,
        initialPlan: action.kind == _StrengthActionKind.edit
            ? action.plan
            : null,
      );
      if (!context.mounted) return null;
      if (plan != null) return StrengthWorkoutResult(plan);
    }
    return null;
  }

  @override
  State<StrengthWorkoutSheet> createState() => _StrengthWorkoutSheetState();
}

class StrengthWorkoutResult {
  const StrengthWorkoutResult(this.plan);
  final LocalWorkoutPlan? plan;
}

enum _StrengthActionKind { start, build, edit }

class _StrengthAction {
  const _StrengthAction(this.kind, [this.plan]);
  final _StrengthActionKind kind;
  final LocalWorkoutPlan? plan;
}

class _StrengthWorkoutSheetState extends State<StrengthWorkoutSheet> {
  late List<LocalWorkoutPlan> _plans = widget.localPlans;
  late Set<String> _hidden = widget.hiddenDemoIds;
  late List<LocalWorkoutPlan> _demoPlans = List.of(widget.demoPlans);
  String? _nextDemoCursor;
  bool _loadingDemoPage = false;
  bool _catalogPending = false;
  bool _catalogFailed = false;
  bool _actionFailed = false;
  bool _busy = false;

  // 一个面板只建一个客户端：ApiClient.configured() 每次都会新建 http.Client，
  // 每翻一页造一个既不复用连接也不回收。延迟到首次使用，构造失败才留在
  // 调用方的 try 里。
  WorkoutTemplateCatalogApi? _catalogApi;
  WorkoutTemplateCatalogApi get _catalog =>
      _catalogApi ??= WorkoutTemplateCatalogApi();

  @override
  void initState() {
    super.initState();
    _nextDemoCursor = widget.demoCursor;
    if (_demoPlans.isEmpty && _nextDemoCursor == null) {
      _catalogPending = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _loadDemoPage(initial: true),
      );
    }
  }

  Future<void> _loadDemoPage({bool initial = false}) async {
    if (!mounted) return;
    final cursor = _nextDemoCursor;
    if (_loadingDemoPage || (!initial && cursor == null)) return;
    setState(() {
      _loadingDemoPage = true;
      _catalogFailed = false;
    });
    try {
      final page = await _catalog.list(
        cursor: cursor,
        locale: widget.demoLocale,
      );
      if (!mounted) return;
      final knownIds = _demoPlans.map((plan) => plan.id).toSet();
      setState(() {
        _demoPlans = [
          ..._demoPlans,
          for (final plan in page.items)
            if (knownIds.add(plan.id)) plan,
        ];
        _nextDemoCursor = page.nextCursor;
      });
      widget.onCatalogPageLoaded?.call(page);
    } catch (_) {
      if (mounted) setState(() => _catalogFailed = true);
      widget.onCatalogLoadFailed?.call();
    } finally {
      if (mounted) {
        setState(() {
          _loadingDemoPage = false;
          _catalogPending = false;
        });
      }
    }
  }

  Future<void> _showOptions(
    BuildContext anchorContext,
    LocalWorkoutPlan plan, {
    required Iterable<LocalWorkoutPlan> demoPlans,
  }) async {
    if (_busy) return;
    final box = anchorContext.findRenderObject() as RenderBox;
    final overlay =
        Navigator.of(anchorContext).overlay!.context.findRenderObject()
            as RenderBox;
    final anchor = MatrixUtils.transformRect(
      box.getTransformTo(overlay),
      Offset.zero & box.size,
    );
    final s = context.l10n;
    final action = await AppFrostedContextMenu.show<_WorkoutMenuAction>(
      anchorContext,
      anchor: anchor,
      items: [
        AppFrostedMenuItem(
          value: _WorkoutMenuAction.edit,
          label: s.workoutMenuEdit,
          icon: Icons.edit_outlined,
        ),
        AppFrostedMenuItem(
          value: _WorkoutMenuAction.duplicate,
          label: s.workoutDuplicateExercise,
          icon: Icons.copy_outlined,
        ),
        AppFrostedMenuItem(
          value: _WorkoutMenuAction.delete,
          label: s.workoutMenuDelete,
          icon: Icons.delete_outline,
          destructive: true,
        ),
      ],
    );
    if (!mounted || action == null) return;
    if (action == _WorkoutMenuAction.edit) {
      Navigator.pop(
        context,
        _StrengthAction(_StrengthActionKind.edit, plan.copy()),
      );
      return;
    }
    if (action == _WorkoutMenuAction.delete) {
      final confirmed = await WorkoutDeleteConfirmationSheet.show(
        context,
        name: plan.name,
      );
      if (!mounted || !confirmed) return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _actionFailed = false;
    });
    try {
      if (action == _WorkoutMenuAction.delete) {
        await widget.store.delete(plan.id, origin: plan.origin);
      } else {
        await widget.store.duplicate(plan, demoPlans: demoPlans);
      }
      final plans = await widget.store.load();
      final hidden = await widget.store.hiddenDemoIds();
      if (mounted) {
        setState(() {
          _plans = plans;
          _hidden = hidden;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _actionFailed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final media = MediaQuery.of(context);
    final height = math.max(
      0.0,
      media.size.height -
          math.max(media.viewPadding.top, 20) -
          34 -
          media.viewPadding.bottom -
          media.viewInsets.bottom,
    );
    // Match modelos(): personal edits first, followed by visible catalog
    // entries. Keep distinct user records manageable even when names match.
    final personal = _plans
        .where(
          (plan) =>
              plan.origin != WorkoutPlanOrigin.catalog ||
              !_hidden.contains(plan.id),
        )
        .toList();
    final overrides = {
      for (final plan in personal)
        if (plan.origin == WorkoutPlanOrigin.catalog) plan.id,
    };
    final names = {for (final plan in personal) plan.name.trim().toLowerCase()};
    final demos = [
      for (final plan in _demoPlans)
        if (!_hidden.contains(plan.id) &&
            !overrides.contains(plan.id) &&
            names.add(plan.name.trim().toLowerCase()))
          plan,
    ];
    final visiblePlans = [...personal, ...demos];
    final hasUnsyncedPlans = personal.any(
      (plan) =>
          plan.origin == WorkoutPlanOrigin.device ||
          plan.origin == WorkoutPlanOrigin.catalog,
    );
    return SizedBox(
      height: height,
      child: Column(
        children: [
          ActivityFrostedSheetHeader(
            height: math.min(62, height),
            title: activityTypeLocalizedName(widget.activity, s),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 0, 24),
              children: [
                WorkoutPlanRow(
                  icon: const WorkoutRowIcon.play(),
                  title: s.startWithoutPlan,
                  subtitle: s.exercisesCanBeAddedLater,
                  onTap: () => Navigator.pop(
                    context,
                    const _StrengthAction(_StrengthActionKind.start),
                  ),
                ),
                _SectionLabel(
                  label: s.yourWorkouts,
                  count: visiblePlans.length,
                ),
                if (widget.loadFailed || _catalogFailed)
                  Text(
                    s.workoutLoadError,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (_catalogFailed && _demoPlans.isEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _loadingDemoPage
                          ? null
                          : () => _loadDemoPage(initial: true),
                      child: Text(s.exerciseRetry),
                    ),
                  ),
                if (_catalogPending && _demoPlans.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                if (_actionFailed)
                  Text(
                    s.workoutActionError,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (hasUnsyncedPlans)
                  Text(
                    s.workoutLocalNote,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                for (final plan in visiblePlans)
                  WorkoutPlanRow(
                    icon: const WorkoutRowIcon.plan(),
                    title: plan.name,
                    subtitle: s.strengthExerciseCount(
                      plan.exercises.length,
                      plan.setCount,
                    ),
                    onTap: () => Navigator.pop(
                      context,
                      _StrengthAction(_StrengthActionKind.start, plan),
                    ),
                    optionsLabel: s.strengthOptions(plan.name),
                    onOptions: (anchor) =>
                        _showOptions(anchor, plan, demoPlans: demos),
                  ),
                if (_nextDemoCursor != null ||
                    (_loadingDemoPage && _demoPlans.isNotEmpty))
                  Center(
                    child: TextButton.icon(
                      onPressed: _loadingDemoPage ? null : _loadDemoPage,
                      icon: _loadingDemoPage
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.expand_more),
                      label: Text(s.workoutLoadMore),
                    ),
                  ),
                _SectionLabel(label: s.otherWays),
                WorkoutPlanRow(
                  icon: const Icon(
                    Icons.add,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  title: s.buildWorkout,
                  subtitle: s.strengthCreateHint,
                  onTap: () => Navigator.pop(
                    context,
                    const _StrengthAction(_StrengthActionKind.build),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _WorkoutMenuAction { edit, duplicate, delete }

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.count});
  final String label;
  final int? count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, right: 26, bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label.toUpperCase(),
            style: AppTypography.caption.copyWith(
              color: AppColors.textHalf,
              fontFamily: 'Urbanist',
              fontSize: 11,
              letterSpacing: 1.54,
            ),
          ),
        ),
        if (count != null)
          Text(
            '$count',
            style: AppTypography.caption.copyWith(
              color: AppColors.textHalf,
              fontSize: 11,
            ),
          ),
      ],
    ),
  );
}

// bynd-app P.play / P.peso. Plans share a glyph across strength activities.
