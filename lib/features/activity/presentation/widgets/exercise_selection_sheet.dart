import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../models/exercise_catalog_item.dart';
import 'activity_frosted_sheet_header.dart';
import 'exercise_anatomy.dart';
import 'exercise_detail_sheet.dart';

/// 动作目录叶片：搜索、筛选和多选只作用于当前草稿。
class ExerciseSelectionSheet extends StatefulWidget {
  const ExerciseSelectionSheet({
    this.initialIds = const {},
    this.initialItems = const [],
    this.replaceMode = false,
    super.key,
  });
  final Set<String> initialIds;
  final List<ExerciseCatalogItem> initialItems;
  final bool replaceMode;

  static Future<List<ExerciseCatalogItem>?> show(
    BuildContext context, {
    Set<String> initialIds = const {},
    List<ExerciseCatalogItem> initialItems = const [],
    bool replaceMode = false,
  }) => AppFrostedModalSheet.show<List<ExerciseCatalogItem>>(
    context,
    topInset: math.max(MediaQuery.viewPaddingOf(context).top, 20) + 34,
    showHandle: false,
    constrainContentHeight: true,
    barrierColor: AppColors.contentSheetVeil,
    waitForExit: true,
    builder: (_) => ExerciseSelectionSheet(
      initialIds: initialIds,
      initialItems: initialItems,
      replaceMode: replaceMode,
    ),
  );

  @override
  State<ExerciseSelectionSheet> createState() => _ExerciseSelectionSheetState();
}

class _ExerciseSelectionSheetState extends State<ExerciseSelectionSheet> {
  late final Set<String> _selected = {...widget.initialIds};
  final ScrollController _listController = ScrollController();
  final List<ExerciseCatalogItem> _items = [];
  final Map<String, ExerciseCatalogItem> _itemsById = {};
  List<String> _groups = const [];
  String? _nextCursor;
  int _total = 0;
  int _generation = 0;
  bool _loading = true;
  Object? _error;
  Timer? _searchDebounce;
  String _query = '';
  String? _group;

  @override
  void initState() {
    super.initState();
    for (final item in widget.initialItems) {
      _itemsById[item.id] = item;
    }
    unawaited(_loadPage(reset: true));
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _listController.dispose();
    super.dispose();
  }

  Future<void> _loadPage({bool reset = false}) async {
    if (!reset && (_loading || _nextCursor == null)) return;
    final generation = reset ? ++_generation : _generation;
    final cursor = reset ? null : _nextCursor;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
        if (reset) {
          _items.clear();
          _nextCursor = null;
          _total = 0;
        }
      });
      if (reset && _listController.hasClients) _listController.jumpTo(0);
    }
    try {
      final page = await ExerciseCatalogItem.loadPage(
        cursor: cursor,
        group: _group,
        query: _query,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        final visibleIds = _items.map((item) => item.id).toSet();
        for (final item in page.items) {
          if (visibleIds.add(item.id)) _items.add(item);
          _itemsById[item.id] = item;
        }
        _groups = page.groups;
        _total = page.total;
        _nextCursor = page.nextCursor;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _changeGroup(String? group) {
    if (_group == group) return;
    setState(() => _group = group);
    unawaited(_loadPage(reset: true));
  }

  void _changeQuery(String query) {
    setState(() => _query = query);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_loadPage(reset: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return _buildContent(
      context,
      BoxConstraints(maxWidth: size.width, maxHeight: size.height),
    );
  }

  Widget _buildContent(BuildContext context, BoxConstraints constraints) {
    final s = context.l10n;
    // 浏览器初始化或键盘占满屏幕时，避免固定搜索栏挤压到负高度。
    if (constraints.maxHeight < 180 || constraints.maxWidth < 120) {
      return const SizedBox.expand();
    }
    return SizedBox.expand(
      child: Column(
        children: [
          ActivityFrostedSheetHeader(
            title: widget.replaceMode
                ? s.workoutReplaceExercise
                : s.exerciseSelectorTitle,
          ),
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    onChanged: _changeQuery,
                    style: AppTypography.body,
                    decoration: InputDecoration(
                      hintText: s.exerciseSearch,
                      hintStyle: AppTypography.body.copyWith(
                        color: AppColors.textHalf,
                        fontSize: 15,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      filled: true,
                      fillColor: const Color(0x12ffffff),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _chip(
                        s.exerciseAll,
                        _group == null,
                        () => _changeGroup(null),
                      ),
                      for (final group in _groups)
                        _chip(
                          group,
                          _group == group,
                          () => _changeGroup(group),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.pixels >=
                              notification.metrics.maxScrollExtent - 240) {
                            unawaited(_loadPage());
                          }
                          return false;
                        },
                        child: ListView.builder(
                          key: ValueKey('exercise-list-$_generation'),
                          controller: _listController,
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                          itemCount: _items.isEmpty
                              ? 2
                              : _items.length +
                                    1 +
                                    (_loading || _error != null ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                                child: Text(
                                  _items.isEmpty && !_loading && _error == null
                                      ? s.exerciseEmpty
                                      : s.exerciseCount(_total),
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              );
                            }
                            if (_items.isEmpty) {
                              if (_error != null) {
                                return Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(s.exerciseLoadError),
                                      TextButton(
                                        onPressed: () =>
                                            unawaited(_loadPage(reset: true)),
                                        child: Text(s.exerciseRetry),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              if (!_loading) return const SizedBox.shrink();
                              return const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            if (index > _items.length) {
                              return Center(
                                child: _loading
                                    ? const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: CircularProgressIndicator(),
                                      )
                                    : TextButton(
                                        onPressed: () => unawaited(_loadPage()),
                                        child: Text(s.exerciseRetry),
                                      ),
                              );
                            }
                            final item = _items[index - 1];
                            final selected = _selected.contains(item.id);
                            return _ExerciseRow(
                              item: item,
                              selected: selected,
                              replaceMode: widget.replaceMode,
                              onDetails: () async {
                                // 从搜索进入详情时先收起键盘，避免遮挡动作示意。
                                FocusManager.instance.primaryFocus?.unfocus();
                                final marked = await ExerciseDetailSheet.show(
                                  context,
                                  item,
                                  selected: _selected.contains(item.id),
                                );
                                if (!context.mounted || !marked) return;
                                setState(() => _selected.add(item.id));
                              },
                              onTap: () {
                                if (widget.replaceMode) {
                                  Navigator.pop(context, [item]);
                                  return;
                                }
                                setState(() {
                                  if (selected) {
                                    _selected.remove(item.id);
                                  } else {
                                    _selected.add(item.id);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
                      if (!widget.replaceMode)
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: Center(
                            child: SizedBox(
                              width: 272,
                              height: 48,
                              child: FilledButton(
                                // 允许清空之前的选择；全新草稿仍须先选择动作。
                                onPressed:
                                    _selected.isEmpty &&
                                        widget.initialIds.isEmpty
                                    ? null
                                    : () => Navigator.pop(
                                        context,
                                        // 按用户选择顺序加入训练，与原型一致。
                                        _selected
                                            .map((id) => _itemsById[id])
                                            .whereType<ExerciseCatalogItem>()
                                            .toList(growable: false),
                                      ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xfff4f5f7),
                                  foregroundColor: const Color(0xff121418),
                                  disabledBackgroundColor: const Color(
                                    0xff1b1e23,
                                  ),
                                  disabledForegroundColor: AppColors.textMuted,
                                ),
                                child: Text(
                                  _selected.isEmpty
                                      ? (widget.initialIds.isEmpty
                                            ? s.exerciseMark
                                            : s.exerciseConfirmEmpty)
                                      : s.exerciseAdd(_selected.length),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: Align(
      widthFactor: 1,
      child: SizedBox(
        height: 34,
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          // 原型以背景色表示选中，不显示也不预留 Material 勾号空间。
          showCheckmark: false,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          labelPadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          selectedColor: const Color(0xfff4f5f7),
          backgroundColor: const Color(0x0fffffff),
          side: BorderSide.none,
          labelStyle: TextStyle(
            fontSize: 13,
            color: selected ? const Color(0xff121418) : AppColors.textPrimary,
          ),
          shape: const StadiumBorder(),
        ),
      ),
    ),
  );
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.item,
    required this.selected,
    required this.replaceMode,
    required this.onTap,
    required this.onDetails,
  });
  final ExerciseCatalogItem item;
  final bool selected;
  final bool replaceMode;
  final VoidCallback onTap;
  final VoidCallback onDetails;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          border: const Border(bottom: BorderSide(color: Color(0x14ffffff))),
        ),
        child: Row(
          children: [
            Semantics(
              label: replaceMode
                  ? context.l10n.workoutReplaceExercise
                  : context.l10n.exerciseDetailHow(item.name),
              button: true,
              child: InkWell(
                onTap: onDetails,
                child: SizedBox(
                  width: 40,
                  height: 48,
                  child: Center(
                    child: ExerciseAnatomy(exercise: item, size: 40),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.listItem.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.muscles.take(3).join(' · ')} · ${item.equipment.toLowerCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (!replaceMode) ...[
              const SizedBox(width: 12),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                size: 22,
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
