import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../core/network/api_client.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../data/activity_workout_history_service.dart';
import '../../data/activity_type_directory_service.dart';
import '../../domain/models/activity_type.dart';
import '../localization/activity_type_localizations.dart';
import 'activity_type_icon.dart';

/// 活动选择面板，对应网页原型的 Modalidades 底部面板。
class ActivitySelectionSheet extends StatefulWidget {
  const ActivitySelectionSheet({
    this.title,
    this.selectedId,
    this.recentIds,
    this.help,
    super.key,
  });

  final String? title;
  final String? selectedId;
  final List<String>? recentIds;
  final String? help;

  /// 展示可拖动的全高活动面板，选中后将稳定活动类型返回调用方。
  static Future<ActivityType?> show(
    BuildContext context, {
    String? title,
    String? selectedId,
    List<String>? recentIds,
    String? help,
    bool waitForExit = false,
  }) async {
    final route = _ActivitySelectionRoute(
      title: title,
      selectedId: selectedId,
      recentIds: recentIds,
      help: help,
      routeBarrierLabel: MaterialLocalizations.of(
        context,
      ).modalBarrierDismissLabel,
    );
    final selected = await Navigator.of(context).push<ActivityType>(route);
    // 需要切换到另一张叶片时，等待退场动画和遮罩彻底结束。
    if (waitForExit) await route.completed;
    return selected;
  }

  @override
  State<ActivitySelectionSheet> createState() => _ActivitySelectionSheetState();
}

class _ActivitySelectionSheetState extends State<ActivitySelectionSheet> {
  final _searchController = TextEditingController();
  List<String> _recentActivityIds = const [];
  List<ActivityRecentWorkoutType> _recentActivityTypes = const [];
  ActivityTypeDirectoryData? _directory;
  bool _isLoadingDirectory = true;
  bool _directorySessionExpired = false;
  String? _requestedLocale;
  String _query = '';
  double _dragOffset = 0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    if (widget.recentIds != null) {
      _recentActivityIds = widget.recentIds!;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = context.l10n.localeName;
    if (_requestedLocale != locale) {
      _requestedLocale = locale;
      unawaited(_loadActivityDirectory(locale));
      if (widget.recentIds == null) unawaited(_loadRecentActivities(locale));
    }
  }

  Future<void> _loadActivityDirectory(String locale) async {
    setState(() {
      _directory = null;
      _isLoadingDirectory = true;
      _directorySessionExpired = false;
    });
    try {
      final directory = await ActivityTypeDirectoryService().load(
        locale: locale,
      );
      if (!mounted || _requestedLocale != locale) return;
      setState(() {
        _directory = directory;
        _isLoadingDirectory = false;
      });
    } catch (error) {
      if (!mounted || _requestedLocale != locale) return;
      if (kDebugMode) {
        debugPrint('[Activity directory] load failed: $error');
      }
      // A failed refresh keeps the last persisted server snapshot so the picker
      // still works offline instead of showing an empty list. An expired
      // session is different: it needs the login prompt, not stale options.
      // The error state is published first so the loading spinner stops before
      // the (async) local cache read; the snapshot replaces it when found.
      final sessionExpired =
          error is ApiException && error.code == 'authentication_required';
      setState(() {
        _isLoadingDirectory = false;
        _directorySessionExpired = sessionExpired;
      });
      if (sessionExpired) return;
      final cached = await ActivityDirectoryStore.instance.cachedFor(locale);
      if (!mounted || _requestedLocale != locale) return;
      if (cached != null && cached.types.isNotEmpty) {
        setState(() => _directory = cached);
      }
    }
  }

  Future<void> _loadRecentActivities(String locale) async {
    try {
      final recent = await ActivityWorkoutHistoryService()
          .fetchRecentActivities(locale: locale);
      if (!mounted || widget.recentIds != null || _requestedLocale != locale) {
        return;
      }
      setState(() {
        _recentActivityTypes = recent;
        _recentActivityIds = recent.map((item) => item.activityId).toList();
      });
    } catch (_) {
      // The catalog remains usable offline; omit the recent section when it
      // cannot be loaded instead of substituting fixed example modalities.
    }
  }

  @override
  void didUpdateWidget(covariant ActivitySelectionSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recentIds != widget.recentIds) {
      _recentActivityIds = widget.recentIds ?? const [];
      _recentActivityTypes = const [];
      final locale = _requestedLocale;
      if (widget.recentIds == null && locale != null) {
        unawaited(_loadRecentActivities(locale));
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 原型最小安全区为 20px，叶片再下移 34px；不能按屏幕比例缩放顶部留白。
    final media = MediaQuery.of(context);
    final safeTop = media.viewPadding.top < 20 ? 20.0 : media.viewPadding.top;
    final topInset = safeTop + 34;
    final height = (media.size.height - topInset).clamp(0.0, media.size.height);
    final dragProgress = height == 0 ? 0.0 : _dragOffset / height;
    final normalizedQuery = _normalize(_query.trim());
    final strings = context.l10n;
    final filtered = (_directory?.types ?? const <ActivityType>[])
        .where((type) {
          return [
            type.id,
            activityTypeLocalizedName(type, strings),
            ...type.searchAliases,
            type.description ?? '',
          ].any((value) => _normalize(value).contains(normalizedQuery));
        })
        .toList(growable: false);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AnimatedSlide(
        offset: Offset(0, dragProgress),
        duration: _isDragging
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: const Cubic(.32, .72, 0, 1),
        child: SizedBox(
          height: height,
          child: AppFrostedSurface.modalSheet(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.sheet),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x59000000),
                blurRadius: 60,
                offset: Offset(0, 24),
              ),
            ],
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    _SheetHandle(
                      title: widget.title ?? strings.startActivityTitle,
                      onClose: () => Navigator.of(context).pop(),
                      onDragStart: () => setState(() => _isDragging = true),
                      onDragUpdate: (delta) => setState(() {
                        _dragOffset = (_dragOffset + delta).clamp(
                          0.0,
                          height * 1.05,
                        );
                      }),
                      onDragEnd: (velocity) {
                        final projectedOffset = _dragOffset + velocity * .18;
                        if (projectedOffset > height * .35 ||
                            (velocity > 500 && _dragOffset > 0)) {
                          Navigator.of(context).pop();
                        } else {
                          setState(() {
                            _dragOffset = 0;
                            _isDragging = false;
                          });
                        }
                      },
                    ),
                    if (widget.help != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            widget.help!,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textHalf,
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      // 原型固定搜索区为上下 4/8px，搜索框另有 8px 顶间距。
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: _ActivitySearchField(
                        controller: _searchController,
                        activityCount: _directory?.types.length ?? 0,
                        onChanged: (value) => setState(() => _query = value),
                      ),
                    ),
                    Expanded(child: _buildDirectoryContent(filtered)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDirectoryContent(List<ActivityType> filtered) {
    if (_directory == null) {
      if (_isLoadingDirectory) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _directorySessionExpired
                    ? context.l10n.authSessionExpired
                    : context.l10n.authNetworkError,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () {
                  final locale = _requestedLocale;
                  if (locale != null) {
                    unawaited(_loadActivityDirectory(locale));
                  }
                },
                child: Text(context.l10n.workoutHistoryRetry),
              ),
            ],
          ),
        ),
      );
    }
    return _query.trim().isEmpty
        ? _buildGroupedList()
        : _buildSearchResults(filtered, _query.trim());
  }

  Widget _buildGroupedList() {
    final recentIds = widget.recentIds ?? _recentActivityIds;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.xl),
      children: [
        if (recentIds.isNotEmpty) ...[
          _SectionHeading(label: context.l10n.recent, topSpacing: 10),
          const SizedBox(height: 4),
        ],
        for (var index = 0; index < recentIds.length; index++)
          if (_typeById(recentIds[index]) case final type?)
            _ActivityOption(
              type: type,
              title: _recentTitle(type.id),
              iconKey: _recentIconKey(type.id),
              subtitle: type.description ?? '',
              selected: type.id == widget.selectedId,
              showTopDivider: index > 0,
              onTap: () => Navigator.of(context).pop(type),
            ),
        ..._buildCategorySections(),
      ],
    );
  }

  ActivityType? _typeById(String id) => _directory?.findById(id);

  String? _recentTitle(String id) => _recentActivityTypes
      .where((item) => item.activityId == id)
      .firstOrNull
      ?.name;

  String? _recentIconKey(String id) => _recentActivityTypes
      .where((item) => item.activityId == id)
      .firstOrNull
      ?.iconKey;

  Iterable<Widget> _buildCategorySections() sync* {
    for (final section in _directory!.categories) {
      final activities = section.items;
      if (activities.isEmpty) continue;

      yield _SectionHeading(
        label: activityCategoryLocalizedName(section.category, context.l10n),
        count: activities.length,
      );
      yield const SizedBox(height: 2);
      for (var index = 0; index < activities.length; index++) {
        final type = activities[index];
        yield _ActivityOption(
          type: type,
          subtitle: type.description ?? '',
          selected: type.id == widget.selectedId,
          showTopDivider: index > 0,
          onTap: () => Navigator.of(context).pop(type),
        );
      }
    }
  }

  Widget _buildSearchResults(List<ActivityType> results, String query) {
    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            context.l10n.noActivityMatches(query),
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.xl),
      itemCount: results.length,
      itemBuilder: (context, index) => _ActivityOption(
        type: results[index],
        subtitle: results[index].description ?? '',
        selected: results[index].id == widget.selectedId,
        onTap: () => Navigator.of(context).pop(results[index]),
      ),
    );
  }

  String _normalize(String value) {
    const replacements = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'ê': 'e',
      'í': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ü': 'u',
      'ç': 'c',
    };
    var normalized = value.toLowerCase();
    for (final entry in replacements.entries) {
      normalized = normalized.replaceAll(entry.key, entry.value);
    }
    return normalized;
  }
}

class _ActivitySelectionRoute extends PopupRoute<ActivityType> {
  _ActivitySelectionRoute({
    required this.routeBarrierLabel,
    this.title,
    this.selectedId,
    this.recentIds,
    this.help,
  });

  final String? title;
  final String? selectedId;
  final List<String>? recentIds;
  final String? help;

  final String routeBarrierLabel;

  static const _sheetCurve = Cubic(.32, .72, 0, 1);

  @override
  bool get barrierDismissible => true;

  @override
  Color get barrierColor => Colors.transparent;

  @override
  String get barrierLabel => routeBarrierLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 450);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 420);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final sheetAnimation = CurvedAnimation(
      parent: animation,
      curve: _sheetCurve,
      reverseCurve: _sheetCurve,
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: SlideTransition(
        // 原型移动的是叶片本身，位移距离应等于叶片高度，而不是整屏高度。
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(sheetAnimation),
        child: ActivitySelectionSheet(
          title: title,
          selectedId: selectedId,
          recentIds: recentIds,
          help: help,
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final veilAnimation = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, .67, curve: Curves.easeInOut),
      // 原型遮罩淡出为 350ms；反向路由为 420ms，因此占其约 5/6。
      reverseCurve: const Interval(0, .833, curve: Curves.easeInOut),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: FadeTransition(
              opacity: veilAnimation,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: const ColoredBox(color: Color(0x59080A0E)),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle({
    required this.title,
    required this.onClose,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final String title;
  final VoidCallback onClose;
  final VoidCallback onDragStart;
  final ValueChanged<double> onDragUpdate;
  final ValueChanged<double> onDragEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => onDragStart(),
      onVerticalDragUpdate: (details) => onDragUpdate(details.delta.dy),
      onVerticalDragEnd: (details) => onDragEnd(details.primaryVelocity ?? 0),
      child: SizedBox(
        height: 62,
        child: Stack(
          children: [
            const Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(child: _HandlePill()),
            ),
            Positioned(
              top: 12,
              left: 6,
              right: 6,
              height: 50,
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: IconButton(
                      tooltip: context.l10n.close,
                      onPressed: onClose,
                      icon: const Icon(
                        Icons.close,
                        size: 22,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.title.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HandlePill extends StatelessWidget {
  const _HandlePill();

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 5,
    decoration: BoxDecoration(
      color: const Color(0x47FFFFFF),
      borderRadius: AppRadii.pillBorder,
    ),
  );
}

class _ActivitySearchField extends StatelessWidget {
  const _ActivitySearchField({
    required this.controller,
    required this.activityCount,
    required this.onChanged,
  });

  final TextEditingController controller;
  final int activityCount;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTypography.body.copyWith(
        fontSize: 15,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        constraints: const BoxConstraints(minHeight: 44, maxHeight: 44),
        hintText: context.l10n.searchActivities(activityCount),
        hintStyle: AppTypography.body.copyWith(
          fontSize: 15,
          color: AppColors.textPlaceholder,
        ),
        prefixIcon: const Icon(
          Icons.search,
          size: 18,
          color: AppColors.textHalf,
        ),
        // CSS 搜索框的布局为 14px 内边距 + 18px 图标 + 10px 间隔。
        prefixIconConstraints: const BoxConstraints(minWidth: 38),
        filled: true,
        fillColor: const Color(0x12FFFFFF),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.label,
    this.count,
    this.topSpacing = 24,
  });

  final String label;
  final int? count;
  final double topSpacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(6, topSpacing, 6, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: AppTypography.kicker.copyWith(
                color: AppColors.textHalf,
                fontSize: 11,
                letterSpacing: 1.54,
              ),
            ),
          ),
          if (count != null)
            Text(
              '$count',
              style: AppTypography.caption.copyWith(
                color: AppColors.textInactive,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}

class _ActivityOption extends StatelessWidget {
  const _ActivityOption({
    required this.type,
    required this.subtitle,
    this.title,
    this.iconKey,
    this.showTopDivider = false,
    this.selected = false,
    required this.onTap,
  });

  final ActivityType type;
  final String subtitle;
  final String? title;
  final String? iconKey;
  final bool showTopDivider;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayTitle = title ?? activityTypeLocalizedName(type, context.l10n);
    final resolvedIconKey = iconKey ?? type.iconKey;
    return Semantics(
      button: true,
      label: displayTitle,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.controlBorder,
        // 原型仅在按下时显示极轻反馈，不保留桌面鼠标悬停底色。
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return const Color(0x08FFFFFF);
          }
          return Colors.transparent;
        }),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          decoration: showTopDivider
              ? const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0x12FFFFFF))),
                )
              : null,
          child: SizedBox(
            height: showTopDivider ? 71 : 72,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: resolvedIconKey == null
                      ? ActivityTypeIcon(
                          type: type,
                          fallback: _iconForType(type),
                          size: 20,
                        )
                      : Icon(
                          _iconForKey(resolvedIconKey),
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.listItem.copyWith(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontSize: 13,
                          color: AppColors.textHalf,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check : Icons.chevron_right,
                  color: selected ? AppColors.textPrimary : AppColors.textMuted,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconForType(ActivityType type) {
    final specificIcon = switch (type.id) {
      'corrida' || 'corrida-trilha' || 'atletismo' => Icons.directions_run,
      'caminhada' ||
      'trilha' ||
      'passear-cao' ||
      'carrinho-bebe' ||
      'carregar-bebe' ||
      'trajeto' => Icons.directions_walk,
      'ciclismo' || 'mountain-bike' => Icons.directions_bike,
      'natacao' || 'natacao-aberta' || 'hidroginastica' => Icons.pool,
      'musculacao' || 'powerlifting' || 'strongman' => Icons.fitness_center,
      'futebol' || 'futsal' || 'futebol-society' => Icons.sports_soccer,
      'tenis' ||
      'padel' ||
      'beach-tennis' ||
      'pickleball' ||
      'squash' => Icons.sports_tennis,
      'boxe' || 'box-fitness' || 'mma' || 'muay-thai' => Icons.sports_mma,
      'remo' || 'remo-ergometro' => Icons.rowing,
      'yoga' ||
      'yoga-quente' ||
      'meditacao' ||
      'tai-chi' => Icons.self_improvement,
      'sauna' => Icons.hot_tub,
      _ => null,
    };
    if (specificIcon != null) return specificIcon;

    return _iconForCategory(type.category);
  }

  IconData _iconForKey(String key) => switch (key) {
    'runner' => Icons.directions_run,
    'walking' => Icons.directions_walk,
    'bike' => Icons.directions_bike,
    'mountain' => Icons.terrain,
    'elliptical' => Icons.sports_gymnastics,
    'ball' => Icons.sports_volleyball,
    'glove' => Icons.sports_mma,
    'racket' => Icons.sports_tennis,
    'home' => Icons.home_outlined,
    'rowing' => Icons.rowing,
    'surfboard' || 'waves' => Icons.surfing,
    'snow' || 'ice' => Icons.ac_unit,
    'pulse' => Icons.monitor_heart_outlined,
    'kettlebell' || 'dumbbell' => Icons.fitness_center,
    'functional' => Icons.sports_gymnastics,
    'flame' => Icons.local_fire_department_outlined,
    'swimming' => Icons.pool,
    'dance' => Icons.music_note,
    'lotus' || 'stretch' => Icons.self_improvement,
    _ => Icons.sports,
  };

  IconData _iconForCategory(ActivityCategory category) => switch (category) {
    ActivityCategory.cardio => Icons.directions_run,
    ActivityCategory.strength => Icons.fitness_center,
    ActivityCategory.sports => Icons.sports_soccer,
    ActivityCategory.combat => Icons.sports_mma,
    ActivityCategory.aquatic => Icons.pool,
    ActivityCategory.mindBody => Icons.self_improvement,
    ActivityCategory.recovery => Icons.spa,
    ActivityCategory.other => Icons.more_horiz,
  };
}
