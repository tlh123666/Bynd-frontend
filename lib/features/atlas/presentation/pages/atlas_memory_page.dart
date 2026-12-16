import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show SpringDescription, SpringSimulation;
import 'package:intl/intl.dart' show DateFormat;

import '../../../../l10n/app_localizations_context.dart';
import '../../../../design_system/components/app_notice.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/atlas_scope.dart';
import '../../data/atlas_repository.dart';
import '../../data/models/memory.dart';
import 'system_gesture_zone.dart';

/// Memória 子层 —— 按客户源码复刻（Assistente.jsx 的 `at-tela at-sub` 区 +
/// atlas-caixa.css `.at-heroi/.at-faixa/.at-lem` 定稿）。
///
/// **不是推入页**：与主对话同为 Atlas 浮层内的一个 tela，由宿主
/// （AtlasChatPage）叠放——打开时主对话左移淡出（`atras`：-22%）、
/// 本层从右滑入；头部支持下滑（velocity > 600）返回对话，‹ 按钮同效。
///
/// 结构（对照 vercel 截图）：
/// * 顶栏：‹ 返回（左）/ Memória（中），44/1fr/44；
/// * hero：`O que o Atlas sabe de você`（Urbanist 300/30）+ 副题；
/// * kicker `O QUE ELE GUARDOU`（11 大写 .16em）；
/// * 分类 tab 条 `.at-faixa`：横滑、选中项滚到正中、下方 110px 白线 +
///   下指小三角（`.marca::after` 的 border-top-color 形态——尖端朝下）；
/// * 记忆卡 `.at-lem`：标题 + X 删除、状态行（Atual 绿 / Passou 灰 ·
///   Você contou / O Atlas percebeu · desde 日期）、正文 60% 灰。
///
/// 数据来自后端 `/me/ai/memories`：六个分类由后端 `categories` 给出，
/// 卡片字段对应 `MemoryData`（title/detail/displayState/source/since）。
/// 候选记忆（O Atlas percebeu）带确认按钮，与已确认事实明确区分。
class AtlasMemoryLayer extends StatefulWidget {
  const AtlasMemoryLayer({
    required this.onClose,
    this.onDragMove,
    this.onDragEnd,
    this.repository,
    this.onOpenConversation,
    this.onShare,
    super.key,
  });

  /// 显式注入仓储；测试或从非 AtlasScope 的子树打开时传入。
  /// 正常由宿主从 AtlasScope 取同一份实例。
  final AtlasRepository? repository;
  final ValueChanged<String>? onOpenConversation;
  final VoidCallback? onShare;

  /// 返回对话（‹ 按钮）。
  final VoidCallback onClose;

  /// 拖拽量上移给宿主：子层只报告位移，由宿主平移整张卡（含子层），
  /// 滑动过程中露出的就是上一页背景——若子层自己在卡内滑动，只会露出
  /// 卡片自身底色。
  final ValueChanged<double>? onDragMove;

  /// 松手结算：true=关闭整个 Atlas 浮层，false=弹回原位。
  final ValueChanged<bool>? onDragEnd;

  @override
  State<AtlasMemoryLayer> createState() => _AtlasMemoryLayerState();
}

/// 后端展示分类 key → 界面标签。顺序由 [AtlasMemoryList.categoryTabs] 决定。
String _categoryLabel(String key, AppLocalizations s) => switch (key) {
  'routine' => s.memoriaCategoryRoutine,
  'training' => s.memoriaCategoryTraining,
  'goals' => s.memoriaCategoryGoals,
  'health' => s.memoriaCategoryHealth,
  'mood' => s.memoriaCategoryMood,
  'personal' => s.memoriaCategoryPersonal,
  _ => key,
};

class _AtlasMemoryLayerState extends State<AtlasMemoryLayer> {
  AtlasMemoryList _data = const AtlasMemoryList();
  bool _loading = true;
  String? _error;
  final Set<String> _pending = {};

  /// 六个展示分类固定顺序；数量以后端 categories 为准，缺省 0。
  List<AtlasMemoryCategory> get _tabs => _data.categoryTabs;

  final ScrollController _tabScroll = ScrollController();
  int _active = 0;

  late final AtlasRepository _repository;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 只在首次拿到依赖时装配：AtlasScope 在应用生命周期内不变。
    if (!_repositoryReady) {
      _repository = widget.repository ?? AtlasScope.of(context);
      _repositoryReady = true;
      _load();
    }
  }

  bool _repositoryReady = false;

  Future<void> _load() async {
    try {
      final items = <String, AtlasMemory>{};
      final cursors = <String>{};
      String? cursor;
      late AtlasMemoryList page;
      do {
        page = await _repository.fetchMemories(
          includeCandidates: true,
          includeHistory: true,
          limit: 200,
          cursor: cursor,
        );
        for (final item in page.items) {
          items[item.id] = item;
        }
        cursor = page.nextCursor;
        if (page.hasMore && (cursor == null || !cursors.add(cursor))) {
          throw StateError('Invalid memory pagination cursor');
        }
      } while (page.hasMore);
      final result = AtlasMemoryList(
        items: items.values.toList(),
        categories: page.categories,
        memoryEnabled: page.memoryEnabled,
        settingsVersion: page.settingsVersion,
      );
      if (!mounted) return;
      setState(() {
        _data = result;
        _error = null;
        _loading = false;
        if (_active >= _tabs.length) _active = 0;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = context.l10n.memoriaLoadError;
        _loading = false;
      });
    }
  }

  // ── 下滑关闭（拖拽量上移给宿主，整卡跟手）──────────────────────────
  // 用裸 Listener 而不是手势 arena：内层 ListView 的纵向滚动不与之竞争。
  // 只有列表处于顶部时才累积位移（否则是正常滚动列表内容）。
  // 子层自身不平移（offset 恒为 0）——位移由宿主作用在整张卡上，滑动
  // 过程中露出的才是上一页背景而不是卡片底色。_dragDy 仅用于速度与
  // 关闭阈值判定。
  double _dragDy = 0;
  bool _listAtTop = true;
  Duration? _lastMoveAt;
  double? _lastMoveDy;
  double _velocity = 0;

  void _onPointerDown(PointerDownEvent event) {
    _dragDy = 0;
    _velocity = 0;
    _lastMoveAt = null;
    _lastMoveDy = null;
    // 系统手势区内不起手（避免与系统返回/回桌面手势叠加，详见
    // system_gesture_zone.dart 的注释）。
    _dragBlocked = pointerStartsInSystemGestureZone(event, context);
  }

  bool _dragBlocked = false;

  void _onPointerMove(PointerMoveEvent event) {
    if (_dragBlocked || !_listAtTop) return;
    final delta = event.delta.dy;
    if (delta <= 0 && _dragDy <= 0) return;
    // 速度估计（px/s），用于松手时的甩动判定
    final dt = _lastMoveAt == null
        ? null
        : (event.timeStamp - _lastMoveAt!).inMicroseconds / 1e6;
    if (dt != null && dt > 0 && _lastMoveDy != null) {
      _velocity = (delta - _lastMoveDy!) / dt;
    }
    _lastMoveAt = event.timeStamp;
    _lastMoveDy = delta;
    if (delta > 0 || _dragDy > 0) {
      _dragDy = (_dragDy + delta).clamp(0.0, double.infinity);
      widget.onDragMove?.call(_dragDy);
    }
  }

  void _onPointerUp() {
    if (_dragBlocked) {
      _dragBlocked = false;
      return;
    }
    final shouldClose = _dragDy > 90 || _velocity > 650;
    final dy = _dragDy;
    _dragDy = 0;
    _velocity = 0;
    if (widget.onDragEnd != null) {
      widget.onDragEnd!(shouldClose);
    } else if (shouldClose) {
      widget.onClose();
    } else if (dy > 0) {
      // 无宿主回调时的兜底：无动画直接回弹（正常挂载不会走到）
      setState(() {});
    }
  }

  bool _onListScroll(ScrollNotification notification) {
    final atTop = notification.metrics.pixels <= 0.5;
    if (atTop != _listAtTop) setState(() => _listAtTop = atTop);
    return false;
  }

  @override
  void initState() {
    super.initState();
    // 首帧后把默认 tab 滚到正中，marca（固定居中）正好压住它。
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollTabTo(_active, jump: true),
    );
  }

  /// 客户源码 centraAba：点 tab → 条带横向滑动把它带到正中；marca 固定
  /// 居中不动。tab 与两端 spacer 等宽（各 1/3 条带宽），吸附偏移 = i×宽/3。
  void _selectTab(int index) {
    setState(() => _active = index);
    _scrollTabTo(index);
  }

  void _scrollTabTo(int index, {bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_tabScroll.hasClients) return;
      final step = _tabScroll.position.viewportDimension / 3;
      final target = (index * step).clamp(
        0.0,
        _tabScroll.position.maxScrollExtent,
      );
      if (jump) {
        _tabScroll.jumpTo(target);
      } else {
        _tabScroll.animateTo(
          target,
          duration: const Duration(milliseconds: 320),
          curve: const Cubic(0.32, 0.72, 0, 1),
        );
      }
    });
  }

  /// 吸附物理上报目标档位 → 立即高亮（松手瞬间切换，无 ~1s 滞后）。
  void _onSnapTarget(int index) {
    if (index != _active && mounted) setState(() => _active = index);
  }

  /// 源码 rolouAbas：拖动松手时，吸附到离中心最近的 tab。
  void _onTabStripScroll() {
    if (!_tabScroll.hasClients) return;
    final step = _tabScroll.position.viewportDimension / 3;
    final index = (_tabScroll.offset / step).round().clamp(0, _tabs.length - 1);
    if (index != _active) setState(() => _active = index);
  }

  Future<void> _remove(AtlasMemory item) async {
    if (_pending.contains(item.id)) return;
    final language = Localizations.localeOf(context).languageCode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          language == 'zh'
              ? '删除记忆？'
              : language == 'en'
              ? 'Delete memory?'
              : 'Excluir memória?',
        ),
        content: Text(
          language == 'zh'
              ? '这条记忆将被移除，不再影响你的洞察。此操作无法撤销。'
              : language == 'en'
              ? "This memory will be removed and will no longer influence your insights. It can't be restored."
              : 'Esta memória será removida e não influenciará mais seus insights. Não será possível restaurá-la.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              language == 'zh'
                  ? '删除'
                  : language == 'en'
                  ? 'Delete'
                  : 'Excluir',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _pending.add(item.id));
    try {
      await _repository.deleteMemory(item.id);
      if (!mounted) return;
      setState(() {
        _data = AtlasMemoryList(
          items: _data.items.where((m) => m.id != item.id).toList(),
          categories: [
            for (final category in _data.categories)
              AtlasMemoryCategory(
                key: category.key,
                count: category.key == item.category && category.count > 0
                    ? category.count - 1
                    : category.count,
              ),
          ],
          hasMore: _data.hasMore,
          nextCursor: _data.nextCursor,
          memoryEnabled: _data.memoryEnabled,
          settingsVersion: _data.settingsVersion,
        );
        _pending.remove(item.id);
      });
    } catch (_) {
      if (!mounted) return;
      // 删除失败不静默假装成功：条目保留，用户可重试。
      setState(() => _pending.remove(item.id));
      AppNotice.error(context, context.l10n.memoriaLoadError);
    }
  }

  Future<void> _setActive(AtlasMemory item, bool active) async {
    if (_pending.contains(item.id)) return;
    setState(() => _pending.add(item.id));
    try {
      await _repository.setMemoryActive(item.id, active);
      if (!mounted) return;
      setState(() => _pending.remove(item.id));
      await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() => _pending.remove(item.id));
      AppNotice.error(context, context.l10n.memoriaLoadError);
    }
  }

  Future<void> _confirm(AtlasMemory item) async {
    if (_pending.contains(item.id)) return;
    setState(() => _pending.add(item.id));
    try {
      await _repository.confirmMemory(item.id);
      if (!mounted) return;
      // 确认后重新拉列表：状态从 candidate 变 current，计数也随之变化。
      _pending.remove(item.id);
      await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() => _pending.remove(item.id));
      AppNotice.error(context, context.l10n.memoriaLoadError);
    }
  }

  List<AtlasMemory> _visibleItems(String categoryKey) =>
      _data.items.where((item) => item.category == categoryKey).toList();

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    // 下滑关闭：裸 Listener 追踪下拖位移（不与内层列表滚动手势竞争），
    // 列表在顶部时才累积；位移经 onDragMove 上移给宿主平移整张卡，
    // 松手超过阈值或快速下甩 → onDragEnd(true) 关闭整个浮层，否则弹回。
    // 子层自身不再平移（宿主的 AnimatedSlide 负责全部位移）。
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: (_) => _onPointerUp(),
      onPointerCancel: (_) => _onPointerUp(),
      child: ColoredBox(
        color: _MemCss.bgBottom,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.2, 0.55],
              colors: [_MemCss.bgTop, _MemCss.bgMid, _MemCss.bgBottom],
            ),
          ),
          child: Column(
            children: [
              _buildHeader(strings),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onListScroll,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(21, 8, 21, 40),
                    children: [
                      // .at-heroi
                      Text(
                        strings.memoriaHeroTitle,
                        style: const TextStyle(
                          color: _MemCss.textFull,
                          fontSize: 30,
                          fontWeight: FontWeight.w200,
                          height: 1.1,
                          letterSpacing: -0.01,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          strings.memoriaHeroSub,
                          style: const TextStyle(
                            color: _MemCss.text2,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      if (widget.onShare != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 18),
                          child: OutlinedButton.icon(
                            onPressed: widget.onShare,
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(
                              strings.localeName.startsWith('zh')
                                  ? '分享新信息'
                                  : strings.localeName.startsWith('en')
                                  ? 'Share something new'
                                  : 'Compartilhar algo novo',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _MemCss.textFull,
                              side: const BorderSide(color: _MemCss.text42),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      if (_data.items.any(
                        (item) =>
                            item.status == 'confirmed' &&
                            item.displayState == 'current',
                      ))
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            iconColor: _MemCss.textFull,
                            collapsedIconColor: _MemCss.text2,
                            title: Text(
                              strings.localeName.startsWith('zh')
                                  ? '我的记忆摘要'
                                  : strings.localeName.startsWith('en')
                                  ? 'My memory summary'
                                  : 'Resumo da minha memória',
                              style: const TextStyle(
                                color: _MemCss.textFull,
                                fontSize: 15,
                              ),
                            ),
                            children: [
                              for (final item in _data.items.where(
                                (item) =>
                                    item.status == 'confirmed' &&
                                    item.displayState == 'current',
                              ))
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    item.title,
                                    style: const TextStyle(
                                      color: _MemCss.textFull,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    item.detail,
                                    style: const TextStyle(
                                      color: _MemCss.text2,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      // kicker：O QUE ELE GUARDOU
                      Padding(
                        padding: const EdgeInsets.only(top: 26),
                        child: Text(
                          strings.memoriaKicker.toUpperCase(),
                          style: const TextStyle(
                            color: _MemCss.text3,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            letterSpacing: .16,
                          ),
                        ),
                      ),
                      _buildTabs(strings),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: _MemCss.text3,
                            ),
                          ),
                        ),
                      if (_error != null && !_loading)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: _MemCss.text3,
                                  fontSize: 14,
                                ),
                              ),
                              TextButton(
                                onPressed: _load,
                                child: Text(strings.vitalityRetry),
                              ),
                            ],
                          ),
                        ),
                      if (!_loading && _error == null)
                        for (final item in _visibleItems(_tabs[_active].key))
                          _MemoryCard(
                            item: item,
                            pending: _pending.contains(item.id),
                            onDelete: () => _remove(item),
                            onToggle: (value) => _setActive(item, value),
                            onSource:
                                item.conversationId == null ||
                                    widget.onOpenConversation == null
                                ? null
                                : () => widget.onOpenConversation!(
                                    item.conversationId!,
                                  ),
                            onConfirm: item.isCandidate
                                ? () => _confirm(item)
                                : null,
                          ),
                      if (!_loading &&
                          _error == null &&
                          _visibleItems(_tabs[_active].key).isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            strings.memoriaEmpty,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _MemCss.text3,
                              fontSize: 14,
                            ),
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
    );
  }

  /// `.at-subcab`：‹ 返回（左）/ Memória（中）；头部下滑返回对话
  Widget _buildHeader(AppLocalizations strings) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) > 600) widget.onClose();
      },
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_ios_new, size: 20),
              color: _MemCss.textFull,
              onPressed: widget.onClose,
            ),
            Expanded(
              child: Text(
                strings.memoriaTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _MemCss.textFull,
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  /// `.at-faixa`：tab 条——可横向滑动 + scroll-snap（源码 trilho），但
  /// **marca 固定居中永不移动**。布局按源码：两端各 1/3 宽的 `<i>` spacer、
  /// 每个 tab 也占 1/3 宽、snap 对中。点 tab → 条带横向滑把它带到正中；
  /// 拖动松手 → 吸附到离中心最近的 tab（rolouAbas）。
  Widget _buildTabs(AppLocalizations strings) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final third = constraints.maxWidth / 3;
          return SizedBox(
            height: 54,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // trilho：spacer + tabs + spacer，全部 1/3 宽、snap 对中
                NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollEndNotification) {
                      _onTabStripScroll();
                    }
                    return false;
                  },
                  child: ListView(
                    controller: _tabScroll,
                    scrollDirection: Axis.horizontal,
                    physics: _TabSnapPhysics(
                      step: third,
                      onSnapTarget: _onSnapTarget,
                    ),
                    children: [
                      SizedBox(width: third, height: 54), // <i> 首占位
                      for (var i = 0; i < _tabs.length; i++)
                        GestureDetector(
                          onTap: () => _selectTab(i),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: third,
                            height: 54,
                            alignment: Alignment.topCenter,
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              _categoryLabel(_tabs[i].key, strings),
                              style: TextStyle(
                                color: i == _active
                                    ? _MemCss.textFull
                                    : _MemCss.text42,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      SizedBox(width: third, height: 54), // <i> 尾占位
                    ],
                  ),
                ),
                // .at-marca：固定居中，永不移动（源码 left:50%; margin-left:-55px）
                Positioned(
                  bottom: 12,
                  child: Column(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: _MemCss.textFull,
                          borderRadius: BorderRadius.circular(1),
                        ),
                        child: const SizedBox(width: 110, height: 1.5),
                      ),
                      ClipRect(
                        child: CustomPaint(
                          size: const Size(12, 6),
                          painter: _NotchPainter(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// `.marca::after`：贴着线的下指三角（平底在上、尖朝下）。
class _NotchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _MemCss.textFull;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 吸附物理：松手（含快速滑动）后弹簧滑到最近的整数档位——档位 = 条带宽
/// 的 1/3（与 tab/spacer 同宽）。保证松手时必有一个 tab 与 marca 对齐，
/// 下划线永远不可能停在两个 tab 之间。快速滑动按速度方向多走一档。
class _TabSnapPhysics extends ScrollPhysics {
  // 非常量构造：携带吸附目标回调（函数字段无法 const）
  // ignore: prefer_const_constructors_in_immutables
  _TabSnapPhysics({
    required this.step,
    required this.onSnapTarget,
    super.parent,
  });

  final double step;
  final ValueChanged<int> onSnapTarget;

  // 弹簧比默认更硬：吸附到位 ~0.25s（默认要 ~1s）
  @override
  SpringDescription get spring =>
      SpringDescription(damping: 30, stiffness: 280, mass: 1);

  @override
  _TabSnapPhysics applyTo(ScrollPhysics? ancestor) => _TabSnapPhysics(
    step: step,
    onSnapTarget: onSnapTarget,
    parent: buildParent(ancestor),
  );

  double _snapTarget(double pixels, double velocity, double maxExtent) {
    final base = pixels / step;
    final maxSteps = (maxExtent / step).round();
    int index;
    if (velocity > minFlingVelocity) {
      index = base.ceil();
    } else if (velocity < -minFlingVelocity) {
      index = base.floor();
    } else {
      index = base.round();
    }
    return index.clamp(0, maxSteps) * step;
  }

  @override
  SpringSimulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final target = _snapTarget(
      position.pixels,
      velocity,
      position.maxScrollExtent,
    ).clamp(position.minScrollExtent, position.maxScrollExtent);
    // 吸附目标一出就高亮对应 tab——不等弹簧停完（此前高亮滞后 ~1s 的根因）
    onSnapTarget((target / step).round());
    if ((target - position.pixels).abs() < toleranceFor(position).distance) {
      return null;
    }
    return SpringSimulation(spring, position.pixels, target, velocity);
  }
}

/// `.at-lem`：记忆卡片。
class _MemoryCard extends StatelessWidget {
  const _MemoryCard({
    required this.item,
    required this.onDelete,
    required this.onToggle,
    this.onConfirm,
    this.onSource,
    this.pending = false,
  });

  final AtlasMemory item;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onConfirm;
  final VoidCallback? onSource;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final since = _formatSince(item.since, strings.localeName);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _MemCss.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: _MemCss.insetHighlight, blurRadius: 0),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    color: _MemCss.textFull,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // .at-lem-x：删除
              if (!pending)
                GestureDetector(
                  onTap: onDelete,
                  child: const Icon(
                    Icons.close,
                    size: 18,
                    color: _MemCss.text2,
                  ),
                )
              else
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _MemCss.text3,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          // 状态行：Atual/Passou/Em teste · Você contou/O Atlas percebeu · desde 日期
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 12, color: _MemCss.text42),
              children: [
                TextSpan(
                  text: item.status == 'inactive'
                      ? (strings.localeName.startsWith('zh')
                            ? '已停用'
                            : strings.localeName.startsWith('en')
                            ? 'Inactive'
                            : 'Inativa')
                      : item.isCandidate
                      ? strings.memoriaCandidate
                      : item.isScheduled
                      ? strings.memoriaScheduled
                      : (item.isPast
                            ? strings.memoriaPast
                            : strings.memoriaCurrent),
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: item.isPast || item.status == 'inactive'
                        ? _MemCss.text42
                        : const Color(0xFF86D4A3),
                  ),
                ),
                const TextSpan(text: ' · '),
                TextSpan(
                  text: item.isModelInferred
                      ? strings.memoriaPerceived
                      : strings.memoriaTold,
                ),
                if (since.isNotEmpty)
                  TextSpan(text: ' · ${strings.memoriaSince} $since'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.detail,
            style: const TextStyle(
              color: _MemCss.text2,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          if (onSource != null)
            TextButton.icon(
              onPressed: onSource,
              icon: const Icon(Icons.forum_outlined, size: 16),
              label: Text(
                strings.localeName.startsWith('zh')
                    ? '查看来源对话'
                    : strings.localeName.startsWith('en')
                    ? 'View source conversation'
                    : 'Ver conversa de origem',
              ),
              style: TextButton.styleFrom(
                foregroundColor: _MemCss.text2,
                padding: EdgeInsets.zero,
              ),
            ),
          if (item.status == 'confirmed' || item.status == 'inactive')
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.status == 'inactive'
                        ? (strings.localeName.startsWith('zh')
                              ? '已停用'
                              : strings.localeName.startsWith('en')
                              ? 'Inactive'
                              : 'Inativa')
                        : (strings.localeName.startsWith('zh')
                              ? '已启用'
                              : strings.localeName.startsWith('en')
                              ? 'Active'
                              : 'Ativa'),
                    style: const TextStyle(fontSize: 13, color: _MemCss.text2),
                  ),
                ),
                Switch(
                  value: item.status == 'confirmed',
                  onChanged: pending ? null : onToggle,
                  activeThumbColor: const Color(0xFF86D4A3),
                ),
              ],
            ),
          // 候选记忆不是已确认事实：给出显式确认入口，不把它当成事实呈现。
          if (onConfirm != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: OutlinedButton(
                onPressed: pending ? null : onConfirm,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _MemCss.textFull,
                  side: const BorderSide(color: _MemCss.text42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(strings.memoriaConfirm),
              ),
            ),
        ],
      ),
    );
  }
}

/// 后端 since 是 ISO 时间戳（可能是日期前缀）。格式化失败时原样返回，
/// 绝不编造日期。
String _formatSince(String value, String locale) {
  if (value.isEmpty) return '';
  DateTime? parsed;
  try {
    parsed = DateTime.tryParse(value);
  } catch (_) {
    parsed = null;
  }
  if (parsed == null) return value;
  try {
    return DateFormat('d MMM y', locale).format(parsed.toLocal());
  } catch (_) {
    return value;
  }
}

/// atlas-caixa.css 的定稿色值（与聊天页同一族）。
class _MemCss {
  // This layer sits inside AtlasChatPage's glass surface. Keeping it clear
  // makes the conversation and Memoria views share exactly the same backdrop.
  static const bgTop = Color(0x00000000);
  static const bgMid = Color(0x00000000);
  static const bgBottom = Color(0x00000000);
  static const textFull = Color(0xFFF4F5F7);
  static const text2 = Color(0xB8F4F5F7);
  static const text3 = Color(0x73F4F5F7);
  static const text42 = Color(0x6BF4F5F7); // rgba(244,245,247,.42)
  static const card = Color(0xFF1C1F24);
  static const insetHighlight = Color(0x0DFFFFFF);
}
