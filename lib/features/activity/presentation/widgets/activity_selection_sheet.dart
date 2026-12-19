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
    this.preferredActivityId,
    this.help,
    super.key,
  });

  final String? title;
  final String? selectedId;
  final List<String>? recentIds;
  final String? preferredActivityId;
  final String? help;

  /// 展示可拖动的全高活动面板，选中后将稳定活动类型返回调用方。
  static Future<ActivityType?> show(
    BuildContext context, {
    String? title,
    String? selectedId,
    List<String>? recentIds,
    String? preferredActivityId,
    String? help,
    bool waitForExit = false,
  }) async {
    final route = _ActivitySelectionRoute(
      title: title,
      selectedId: selectedId,
      recentIds: recentIds,
      preferredActivityId: preferredActivityId,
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
  final _searchIndex = <ActivityType, String>{};
  List<String> _recentActivityIds = const [];
  List<ActivityRecentWorkoutType> _recentActivityTypes = const [];
  ActivityTypeDirectoryData? _directory;
  bool _isLoadingDirectory = true;
  bool _directorySessionExpired = false;
  String? _requestedLocale;
  int _directoryRequest = 0;
  int _recentRequest = 0;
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
      _recentActivityTypes = const [];
      _recentActivityIds = widget.recentIds ?? const [];
      _requestedLocale = locale;
      unawaited(_loadActivityDirectory(locale));
      if (widget.recentIds == null) unawaited(_loadRecentActivities(locale));
    }
  }

  Future<void> _loadActivityDirectory(
    String locale, {
    bool force = false,
  }) async {
    final request = ++_directoryRequest;
    setState(() {
      _searchIndex.clear();
      _directory = null;
      _isLoadingDirectory = true;
      _directorySessionExpired = false;
    });
    try {
      final directory = await ActivityDirectoryStore.instance.loadChecked(
        force: force,
        locale: locale,
      );
      if (!mounted || request != _directoryRequest) return;
      setState(() {
        _directory = directory;
        _isLoadingDirectory = false;
      });
    } catch (error) {
      if (!mounted || request != _directoryRequest) return;
      if (kDebugMode) {
        debugPrint('[Activity directory] load failed: $error');
      }
      // A failed refresh keeps the last persisted server snapshot so the picker
      // still works offline instead of showing an empty list. An expired
      // session is different: it needs the login prompt, not stale options.
      // The error state is published first so the loading spinner stops before
      // the (async) local cache read; the snapshot replaces it when found.
      final sessionExpired =
          error is ApiException &&
          (error.code == 'authentication_required' ||
              error.code == 'account_changed');
      setState(() {
        _isLoadingDirectory = false;
        _directorySessionExpired = sessionExpired;
      });
      if (sessionExpired) return;
      final cached = await ActivityDirectoryStore.instance.cachedFor(locale);
      if (!mounted || request != _directoryRequest) return;
      if (cached != null && cached.types.isNotEmpty) {
        setState(() => _directory = cached);
      }
    }
  }

  Future<void> _loadRecentActivities(String locale) async {
    final request = ++_recentRequest;
    try {
      final recent = await ActivityWorkoutHistoryService()
          .fetchRecentActivities(locale: locale, limit: 4, frequent: true);
      if (!mounted || widget.recentIds != null || request != _recentRequest) {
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
    final filtered = normalizedQuery.isEmpty
        ? null
        : (_directory?.types ?? const <ActivityType>[])
              .where((type) {
                final index = _searchIndex.putIfAbsent(
                  type,
                  () => _normalize(
                    [
                      type.id,
                      activityTypeLocalizedName(type, strings),
                      ...type.searchAliases,
                    ].join('\n'),
                  ),
                );
                return index.contains(normalizedQuery);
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
                              fontFamily: 'Urbanist',
                              color: AppColors.textHalf,
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      // 原型固定搜索区为上下 4/8px，搜索框另有 8px 顶间距。
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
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

  Widget _buildDirectoryContent(List<ActivityType>? filtered) {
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
                    unawaited(_loadActivityDirectory(locale, force: true));
                    if (widget.recentIds == null) {
                      unawaited(_loadRecentActivities(locale));
                    }
                  }
                },
                child: Text(context.l10n.workoutHistoryRetry),
              ),
            ],
          ),
        ),
      );
    }
    if (filtered != null && filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            context.l10n.noActivityMatches(_query.trim()),
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.textMuted),
          ),
        ),
      );
    }
    return _buildGroupedList(filtered?.map((e) => e.id).toSet());
  }

  Widget _buildGroupedList(Set<String>? matches) {
    final recentTypes = matches != null
        ? const <ActivityType>[]
        : (widget.recentIds ??
                  [
                    ?widget.preferredActivityId,
                    ..._recentActivityIds,
                  ])
              .toSet()
              .map(_typeById)
              .whereType<ActivityType>()
              .take(4)
              .toList(growable: false);
    final sections =
        <({String label, List<ActivityType> items, bool recent})>[];
    if (recentTypes.isNotEmpty) {
      sections.add((
        label: context.l10n.recent,
        items: recentTypes,
        recent: true,
      ));
    }
    for (final section in _directory!.categories) {
      final items = matches == null
          ? section.items
          : section.items
                .where((item) => matches.contains(item.id))
                .toList(growable: false);
      if (items.isEmpty) continue;
      sections.add((
        label: activityCategoryLocalizedName(section.category, context.l10n),
        items: items,
        recent: false,
      ));
    }
    return CustomScrollView(
      key: ValueKey(_query.trim()),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        for (final section in sections)
          SliverPadding(
            padding: const EdgeInsets.only(left: 20),
            sliver: SliverList.builder(
              itemCount: section.items.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: section.recent ? 4 : 2),
                    child: section.recent
                        ? _SectionHeading(label: section.label, topSpacing: 10)
                        : _SectionHeading(
                            label: section.label,
                            count: section.items.length,
                          ),
                  );
                }
                final type = section.items[index - 1];
                final recent = section.recent
                    ? _recentActivityTypes
                          .where((item) => item.activityId == type.id)
                          .firstOrNull
                    : null;
                return _ActivityOption(
                  type: type,
                  title: recent?.name,
                  iconKey: type.iconKey ?? recent?.iconKey,
                  subtitle: activityTypeSubtitle(type, context.l10n),
                  selected: type.id == widget.selectedId,
                  showTopDivider: index > 1,
                  onTap: () => Navigator.of(context).pop(type),
                );
              },
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
      ],
    );
  }

  ActivityType? _typeById(String id) => _directory?.findById(id);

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
    this.preferredActivityId,
    this.help,
  });

  final String? title;
  final String? selectedId;
  final List<String>? recentIds;
  final String? preferredActivityId;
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
          preferredActivityId: preferredActivityId,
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
                        fontFamily: 'Urbanist',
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
        fontFamily: 'Urbanist',
        fontSize: 15,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        constraints: const BoxConstraints(minHeight: 44, maxHeight: 44),
        hintText: activityCount == 0
            ? MaterialLocalizations.of(context).searchFieldLabel
            : context.l10n.searchActivities(activityCount),
        hintStyle: AppTypography.body.copyWith(
          fontFamily: 'Urbanist',
          fontSize: 15,
          color: AppColors.textPrimary,
        ),
        prefixIcon: const Icon(
          Icons.search,
          size: 18,
          color: AppColors.textPrimary,
        ),
        // CSS 搜索框的布局为 14px 内边距 + 18px 图标 + 10px 间隔。
        prefixIconConstraints: const BoxConstraints(minWidth: 38),
        filled: true,
        fillColor: const Color(0x12FFFFFF),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 14),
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
      padding: EdgeInsets.fromLTRB(0, topSpacing, 26, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: AppTypography.kicker.copyWith(
                fontFamily: 'Urbanist',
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
          padding: const EdgeInsets.only(right: 14),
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
                  child: ActivityTypeIcon(
                    type: type,
                    iconKey: resolvedIconKey,
                    fallback: _iconForType(type),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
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
                          fontFamily: 'Urbanist',
                          fontSize: 15,
                          height: 1.2,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontFamily: 'Urbanist',
                          fontSize: 13,
                          height: 1.2,
                          color: AppColors.textPrimary,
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
