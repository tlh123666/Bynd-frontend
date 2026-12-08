import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../design_system/design_system.dart';
import '../../application/atlas_scope.dart';
import '../../data/atlas_repository.dart';
import '../../../diary/presentation/diary_page.dart';
import 'atlas_chat_page.dart';
import 'mapa_charts.dart';
import 'mapa_content.dart';

/// Mapa 主发现与关系列表，对照网站当前的弧光版本。
/// 正式入口读取 /mapa/overview；content 和 useDemoData 供离线预览及测试。
/// 读数不足时明确展示初步状态，不补入网站演示账户的数字。
class MapaPage extends StatefulWidget {
  const MapaPage({super.key, this.content, this.useDemoData = false});

  final MapaContent? content;
  final bool useDemoData;

  @override
  State<MapaPage> createState() => _MapaPageState();
}

class _MapaPageState extends State<MapaPage> {
  // 演示数据没有关系 ID，沿用旧 key；真实数据按关系隔离，避免 A 关系的
  // 提醒开关被 B 关系复用。
  static const _legacyReminderKey = 'mapa_reminder_2230';

  static String _reminderKeyFor(String? relationshipId) =>
      (relationshipId == null || relationshipId.isEmpty)
      ? _legacyReminderKey
      : 'mapa_reminder_$relationshipId';

  bool _reminderSet = false;
  final Set<String> _expanded = <String>{};
  final Set<String> _openItems = <String>{};
  MapaContent? _remote;
  bool _loading = false;
  bool _loadFailed = false;
  AtlasRepository? _repository;

  // 原型的 .ax-foto 是 .page 内的 absolute 层，随内容一起向上滚动；
  // .sn-cab 是 sticky 顶栏，滚动后叠加一层深色渐变 + 模糊。
  // 这里用同一个滚动位置驱动两者，保证顶栏颜色变化与山图位移同步。
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    // 只有纯演示预览才完全离线。入口卡即使传了 content，也要拉一次
    // overview 读后端 reminder_set，否则两个入口的开关状态会不一致。
    final pureDemo = widget.useDemoData;
    if (pureDemo) {
      unawaited(_loadReminder());
    } else {
      _loading = widget.content == null;
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
    }
    _scrollController.addListener(() {
      _scrollOffset.value = _scrollController.hasClients
          ? _scrollController.offset.clamp(0.0, 4000.0)
          : 0.0;
    });
  }

  /// AtlasScope 在 widget 测试里不存在，读不到时降级为「加载失败」而不是抛异常。
  AtlasRepository? get _repo {
    if (_repository != null) return _repository;
    try {
      _repository = AtlasScope.of(context);
    } catch (_) {
      return null;
    }
    return _repository;
  }

  Future<void> _load() async {
    final repository = _repo;
    if (repository == null) {
      // widget 测试 / 预览没有 AtlasScope：有本地内容就照常显示，
      // 只有完全依赖网络时才降级成失败页。
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = widget.content == null && !widget.useDemoData;
        });
      }
      return;
    }
    try {
      final overview = await repository.fetchMapaOverview();
      if (!mounted) return;
      final content = MapaContent.fromOverview(overview);
      setState(() {
        _remote = content;
        _reminderSet = content.reminderSet;
        _loading = false;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  Future<void> _loadReminder([String? relationshipId]) async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(
      () => _reminderSet =
          prefs.getBool(_reminderKeyFor(relationshipId)) ?? false,
    );
  }

  Future<void> _toggleReminder(MapaCopy copy, MapaContent data) async {
    final next = !_reminderSet;
    setState(() => _reminderSet = next);
    final prefs = await SharedPreferences.getInstance();
    final key = _reminderKeyFor(data.focusRelationshipId);
    final previous = prefs.getBool(key) ?? false;
    await prefs.setBool(key, next);

    // 真实数据：把开关同步到后端（原型只写 localStorage）。
    // 同步失败时连本地缓存一起回滚，避免界面显示「已开启」但服务端没记录。
    final relationshipId = data.focusRelationshipId;
    if (relationshipId != null && relationshipId.isNotEmpty) {
      final repository = _repo;
      if (repository != null) {
        try {
          await repository.setMapaReminder(
            relationshipId,
            time: data.reminderTime,
            enabled: next,
          );
        } catch (_) {
          await prefs.setBool(key, previous);
          if (mounted) setState(() => _reminderSet = !next);
          return;
        }
      }
    }
    if (!mounted || !next) return;
    AppNotice.show(
      context,
      kind: AppNoticeKind.info,
      message: copy.t('reminderSaved', {'time': data.reminderTime}),
    );
  }

  void toggleSection(String key) => setState(() {
    if (!_expanded.remove(key)) _expanded.add(key);
  });

  void toggleItem(String id) => setState(() {
    if (!_openItems.remove(id)) _openItems.add(id);
  });

  void revealItem(BuildContext rowContext) {
    if (!mounted || !rowContext.mounted || !_scrollController.hasClients) {
      return;
    }
    final box = rowContext.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom > AppSizes.navBottomInset
        ? media.padding.bottom
        : AppSizes.navBottomInset;
    final visibleBottom = media.size.height - bottomInset - 56 - 12;
    final overflow =
        box.localToGlobal(Offset(0, box.size.height)).dy - visibleBottom;
    if (overflow <= 0) return;
    unawaited(
      _scrollController.animateTo(
        (_scrollController.offset + overflow).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = MapaCopy.of(context);
    if (_loading) {
      return _MapaStatusPage(copy: copy, loading: true, onRetry: _load);
    }
    if (_loadFailed && _remote == null && widget.content == null) {
      return _MapaStatusPage(copy: copy, loading: false, onRetry: _load);
    }
    final data =
        _remote ??
        widget.content ??
        (widget.useDemoData ? MapaDemoContent.instance : null);
    if (data == null) {
      return _MapaStatusPage(copy: copy, loading: true, onRetry: _load);
    }
    if (data.isEmpty) {
      return _MapaEmptyPage(copy: copy, onRefresh: _load);
    }
    final media = MediaQuery.of(context);
    final topInset = media.padding.top < 50 ? 62.0 : media.padding.top + 12;
    final screenHeight = media.size.height;
    final dockInset = media.padding.bottom > AppSizes.navBottomInset
        ? media.padding.bottom
        : AppSizes.navBottomInset;

    // 原型：.page padding-top = safe-top，.sn-cab ≈ 100px，.ax-hero margin-top 56px。
    const headerHeight = 48.0;
    final topBarHeight = topInset + headerHeight;
    final heroTop = topInset + headerHeight + 66.0;
    // .ax-hero 的 min-height: calc(100svh - safe-top - 385px)，撑出首屏留白。
    final heroMinHeight = (screenHeight - topInset - 406.0).clamp(280.0, 900.0);
    // .ax-foto 的 height: calc(100svh * .9)。
    final photoHeight = screenHeight * 0.9;

    return Scaffold(
      backgroundColor: const Color(0xFF121418),
      body: Stack(
        children: [
          // .sn:before —— 视口固定的中性渐变底，山图滚走后顶栏露出的就是它。
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.22, 0.5, 1],
                  colors: [
                    Color(0xFF182026),
                    Color(0xFF172027),
                    Color(0xFF151B20),
                    Color(0xFF111519),
                  ],
                ),
              ),
            ),
          ),
          // .ax-foto —— absolute 定位在 .page 内，随内容 1:1 上移，65% 起渐隐。
          ValueListenableBuilder<double>(
            valueListenable: _scrollOffset,
            builder: (context, offset, _) {
              if (offset >= photoHeight) return const SizedBox.shrink();
              return Positioned(
                top: -offset,
                left: 0,
                right: 0,
                height: photoHeight,
                child: IgnorePointer(child: _MapaPhoto(height: photoHeight)),
              );
            },
          ),
          RefreshIndicator(
            color: AppColors.action,
            backgroundColor: AppColors.surface,
            onRefresh: _repo != null
                ? _load
                : () async {
                    await Future<void>.delayed(
                      const Duration(milliseconds: 320),
                    );
                    if (mounted) setState(() {});
                  },
            child: SingleChildScrollView(
              key: const ValueKey('mapa-scroll'),
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(6, heroTop, 6, 56 + dockInset + 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero 与行动区始终显示：数据不足时不隐藏，而是把徽章、
                  // 说明行与建议统一标成 PRELIMINAR（见 _Hero / _Tonight）。
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: heroMinHeight),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: _Hero(copy: copy, data: data),
                    ),
                  ),
                  _Tonight(
                    copy: copy,
                    data: data,
                    reminderSet: _reminderSet,
                    onReminder: () => _toggleReminder(copy, data),
                    onExplain: () => _showExplain(context, copy, data),
                  ),
                  const SizedBox(height: 18),
                  _DiaryEntry(copy: copy, subtitle: data.diarySubText),
                  _ListSection(
                    sectionKey: 'pad',
                    title: copy.t('discoveries'),
                    collapsible: false,
                    bottomSpacing:
                        data.testing.isEmpty &&
                            data.forecasts.isEmpty &&
                            data.earlySignal == null
                        ? 0
                        : 36,
                    icon: 'grafo',
                    copy: copy,
                    expanded: _expanded,
                    openItems: _openItems,
                    items: [
                      for (var i = 0; i < data.patterns.length; i++)
                        _patternItem(copy, data.patterns[i], i),
                    ],
                  ),
                  _ListSection(
                    sectionKey: 'tst',
                    title: copy.t('testing'),
                    bottomSpacing:
                        data.forecasts.isEmpty && data.earlySignal == null
                        ? 0
                        : 36,
                    icon: 'raio',
                    copy: copy,
                    expanded: _expanded,
                    openItems: _openItems,
                    items: [
                      for (var i = 0; i < data.testing.length; i++)
                        _testingItem(copy, data.testing[i], i),
                    ],
                  ),
                  _ListSection(
                    sectionKey: 'prx',
                    title: copy.t('forecasts'),
                    bottomSpacing: data.earlySignal == null ? 0 : 36,
                    icon: 'sol',
                    copy: copy,
                    expanded: _expanded,
                    openItems: _openItems,
                    items: [
                      for (var i = 0; i < data.forecasts.length; i++)
                        _forecastItem(copy, data.forecasts[i], i),
                    ],
                  ),
                  if (data.earlySignal != null)
                    _EarlySignal(copy: copy, signal: data.earlySignal!),
                ],
              ),
            ),
          ),
          // .sn-cab —— sticky 固定顶栏，滚动时叠加渐变遮罩（.rolou:before）。
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _MapaTopBar(
              title: copy.t('pageTitle'),
              topInset: topInset,
              height: topBarHeight,
              scroll: _scrollOffset,
            ),
          ),
          // 原型的全局浮动 dock，推入式页面不选中任何主标签。
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AppBottomNav(
              selectedIndex: null,
              onDestinationSelected: (_) => Navigator.maybePop(context),
              onMorePressed: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }

  /// 拼接副标题时丢掉空段，避免出现孤立的「 · 」
  /// （AI 关系没有 effect / 首次同步没有 since 时很容易触发）。
  static String _joinParts(Iterable<String> parts) =>
      parts.where((part) => part.trim().isNotEmpty).join(' · ');

  _RowItem _patternItem(MapaCopy c, MapaPattern p, int i) => _RowItem(
    id: 'pad$i',
    icon: p.icon,
    title: c.t(p.titleKey),
    status: c.t('confirmed'),
    detail: c.t(p.metricKey),
    value: p.unit.isEmpty ? p.value : '${p.value} ${p.unit}',
    valueColor: AppColors.textPrimary,
    statusColor: AppColors.sage,
    evidence: _joinParts([
      c.t('evidenceLine', {'a': '${p.matching}', 'b': '${p.total}'}),
      p.since.isEmpty ? '' : c.t('since', {'d': p.since}),
    ]),
  );

  _RowItem _testingItem(MapaCopy c, MapaTesting t, int i) => _RowItem(
    id: 'tst$i',
    icon: t.icon,
    title: c.t(t.titleKey),
    status: c.t('testingState', {'a': '${t.matching}', 'b': '${t.total}'}),
    detail: c.t(t.metricKey),
    value: t.value,
    valueColor: AppColors.textPrimary,
    statusColor: AppColors.sky,
    evidence: _joinParts([
      t.statusKey.isEmpty ? '' : c.t(t.statusKey),
      t.helpKey.isEmpty ? '' : c.t(t.helpKey),
    ]),
  );

  _RowItem _forecastItem(MapaCopy c, MapaForecast f, int i) => _RowItem(
    id: 'prx$i',
    icon: f.icon,
    title: c.t(f.titleKey),
    status: _joinParts([
      f.preliminary ? c.t('preliminaryTag') : '',
      c.t(f.whenKey),
    ]),
    detail: _joinParts([
      f.conditionKey.isEmpty ? '' : c.t(f.conditionKey),
      f.basisKey.isEmpty ? '' : c.t(f.basisKey),
    ]),
    value: f.value,
    valueColor: AppColors.textPrimary,
    statusColor: f.positive ? AppColors.sage : AppColors.signalAttention,
  );

  void _showExplain(BuildContext context, MapaCopy copy, MapaContent data) {
    final question =
        data.explainQuestionText ??
        (data.heroTime.isEmpty
            ? copy.t('whyGeneric')
            : copy.t('why', {'time': data.heroTime}));
    if (AtlasOverlayScope.ask(context, question, pageKey: 'mapa')) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ExplainSheet(copy: copy, data: data),
    );
  }
}

// ── 加载 / 失败 / 全空态 ───────────────────────────────────────────────────

class _MapaStatusPage extends StatelessWidget {
  const _MapaStatusPage({
    required this.copy,
    required this.loading,
    required this.onRetry,
  });

  final MapaCopy copy;
  final bool loading;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF121418),
    appBar: AppBar(
      backgroundColor: const Color(0xFF222C38),
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: true,
      title: Text(
        copy.t('pageTitle'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      ),
    ),
    body: Center(
      child: loading
          ? const CircularProgressIndicator()
          : Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    copy.t('mapaError'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: copy.t('mapaRetry'),
                    onPressed: () => onRetry(),
                  ),
                ],
              ),
            ),
    ),
  );
}

/// 只有完全没有任何关系与读数时才显示空态；有数据但样本不足时
/// 走带 PRELIMINAR 标记的 Hero，不填 Clara 演示数字。
class _MapaEmptyPage extends StatelessWidget {
  const _MapaEmptyPage({required this.copy, required this.onRefresh});

  final MapaCopy copy;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF121418),
    appBar: AppBar(
      backgroundColor: const Color(0xFF222C38),
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: true,
      title: Text(
        copy.t('pageTitle'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      ),
    ),
    body: RefreshIndicator(
      color: AppColors.action,
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.68,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppSvgIcon(AppSvgAssets.atlas, size: 40),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    copy.t('mapaEmptyTitle'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppFontFamilies.urbanist,
                      fontSize: 24,
                      fontWeight: FontWeight.w300,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    copy.t('mapaEmptyBody'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

// ── 顶栏与山图（滚动联动） ──────────────────────────────────────────────────

/// .sn-cab：未滚动时完全透明（直接透出山图），滚动后叠加
/// linear-gradient(#00000080,#00000052 60%,#0000) + blur(22px)。
/// 遮罩透明度随滚动连续插值，山图同时向上移出，顶栏最终稳定在深色底上。
class _MapaTopBar extends StatelessWidget {
  const _MapaTopBar({
    required this.title,
    required this.topInset,
    required this.height,
    required this.scroll,
  });

  final String title;
  final double topInset;
  final double height;
  final ValueNotifier<double> scroll;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: scroll,
    builder: (context, offset, _) {
      final t = (offset / 80.0).clamp(0.0, 1.0);
      return SizedBox(
        height: height + 20,
        child: Stack(
          children: [
            if (t > 0.01)
              Positioned.fill(
                key: const Key('mapa-topbar-scrim'),
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, 0.85, 1],
                          colors: [
                            Color.fromRGBO(18, 22, 32, 0.94 * t),
                            Color.fromRGBO(18, 22, 32, 0.90 * t),
                            Color.fromRGBO(18, 22, 32, 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: topInset,
              left: 0,
              right: 0,
              height: height - topInset,
              child: Stack(
                children: [
                  Center(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                      ),
                      color: AppColors.textPrimary,
                      padding: const EdgeInsets.only(left: 12),
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// 弧光原图随页面滚动，并渐隐到蓝灰色页面背景。
class _MapaPhoto extends StatelessWidget {
  const _MapaPhoto({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => ShaderMask(
    key: const Key('mapa-photo'),
    blendMode: BlendMode.dstIn,
    shaderCallback: (rect) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [0, 0.65, 1],
      colors: [Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
    ).createShader(rect),
    child: Container(
      color: Colors.black,
      foregroundDecoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.20, 0.45, 0.65, 1],
          colors: [
            Color(0x610E1118),
            Color(0x1A0E1118),
            Color(0xB3121620),
            Color(0xE6121620),
            Color(0xFF121620),
          ],
        ),
      ),
      child: Transform.translate(
        offset: const Offset(0, -48),
        child: Image.asset(
          'assets/images/reading/mapa-arco-luz.jpg',
          width: double.infinity,
          height: height,
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    ),
  );
}

// ── 1. Hero ─────────────────────────────────────────────────────────────────

/// 主发现的数字、样本单位和状态徽章。
/// preliminary 时读数照常显示，但徽章换成琥珀色 PRELIMINAR、补一行带
/// 样本量的说明；没有样本时数字位用破折号，不显示虚构的「0 em 10」。
class _Hero extends StatelessWidget {
  const _Hero({required this.copy, required this.data});

  final MapaCopy copy;
  final MapaContent data;

  @override
  Widget build(BuildContext context) {
    final preliminary = data.isPreliminary;
    final badge =
        (preliminary ? copy.t('heroBadgePreliminary') : copy.t('heroBadge'))
            .toUpperCase();
    final badgeStyle = TextStyle(
      fontFamily: AppFontFamilies.urbanist,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.5,
      color: preliminary ? const Color(0xFFE8C07A) : const Color(0xFF8FD6AB),
    );
    final score = data.heroTotal > 0
        ? '${data.heroScore}'
        : copy.t('preliminaryNoScore');
    final headline =
        (data.headlineText != null && data.headlineText!.isNotEmpty)
        ? data.headlineText!
        : preliminary
        ? copy.t('preliminaryHeadline')
        : copy.t('heroHeadline', {'time': data.heroTime});
    final evidence =
        (data.evidenceText != null && data.evidenceText!.isNotEmpty)
        ? data.evidenceText!
        : preliminary
        ? copy.t('preliminaryEvidence')
        : copy.t('heroEvidence', {
            'matching': '${data.heroMatching}',
            'total': '${data.heroTotal}',
            'time': data.heroTime,
            'threshold': '${data.heroThreshold}',
          });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.t('heroKicker'),
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.54,
            color: Color(0x99F4F5F7),
          ),
        ),
        const SizedBox(height: 6),
        // .ax-hero-l：68px 数字 + "em 10" + 绿色 selo 同行，全部左对齐。
        // 用 Wrap 而不是 Row：大字号/窄屏时 selo 自动换到下一行，不溢出。
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 6,
          runSpacing: 2,
          children: [
            Text(
              score,
              style: const TextStyle(
                fontFamily: AppFontFamilies.urbanist,
                fontSize: 56,
                fontWeight: FontWeight.w300,
                height: 1,
                color: AppColors.textPrimary,
                shadows: [Shadow(blurRadius: 24, color: Color(0x4D000000))],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Text(
                copy.t('heroOutOf'),
                style: const TextStyle(
                  fontFamily: AppFontFamilies.urbanist,
                  fontSize: 20,
                  fontWeight: FontWeight.w300,
                  color: AppColors.textHalf,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 13),
              child: preliminary
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x1FE8C07A),
                        border: Border.all(color: const Color(0x80E8C07A)),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(badge, style: badgeStyle),
                    )
                  : Text(badge, style: badgeStyle),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          headline,
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 30,
            fontWeight: FontWeight.w300,
            height: 1.2,
            letterSpacing: -0.3,
            color: AppColors.textPrimary,
            shadows: [Shadow(blurRadius: 24, color: Color(0x59000000))],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          evidence,
          style: const TextStyle(
            fontSize: 15,
            height: 1.75,
            color: AppColors.textSecondary,
          ),
        ),
        if (preliminary) ...[
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                size: 15,
                color: Color(0xFFE8C07A),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  data.heroTotal > 0
                      ? copy.t('preliminaryNote', {'n': '${data.heroTotal}'})
                      : copy.t('preliminaryNoteNoData'),
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: Color(0xFFE8C07A),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ── 2. Hoje à noite ────────────────────────────────────────────────────────

class _Tonight extends StatelessWidget {
  const _Tonight({
    required this.copy,
    required this.data,
    required this.reminderSet,
    required this.onReminder,
    required this.onExplain,
  });

  final MapaCopy copy;
  final MapaContent data;
  final bool reminderSet;
  final VoidCallback onReminder;
  final VoidCallback onExplain;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LayoutBuilder(
        builder: (context, constraints) {
          // 网站当前顺序：解释问题在左，白色提醒按钮在右。
          final maxPill = (constraints.maxWidth - 8) / 2;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ActionPill(
                label: data.heroTime.isEmpty
                    ? copy.t('whyGeneric')
                    : copy.t('why', {'time': data.heroTime}),
                primary: false,
                maxWidth: maxPill,
                onPressed: onExplain,
              ),
              const SizedBox(width: 8),
              _ActionPill(
                label: data.reminderTime.isEmpty
                    ? copy.t(
                        reminderSet ? 'reminderSetGeneric' : 'remindGeneric',
                      )
                    : copy.t(reminderSet ? 'reminderSet' : 'remind', {
                        'time': data.reminderTime,
                      }),
                primary: true,
                maxWidth: maxPill,
                onPressed: onReminder,
              ),
            ],
          );
        },
      ),
      // 建议时间/提醒按钮照常显示，但明确写出「初步建议」。
      if (data.isPreliminary) ...[
        const SizedBox(height: 10),
        Text(
          copy.t('preliminaryTonight'),
          style: const TextStyle(
            fontSize: 13,
            height: 1.45,
            color: Color(0xFFE8C07A),
          ),
        ),
      ],
    ],
  );
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.primary,
    required this.maxWidth,
    required this.onPressed,
  });

  final String label;
  final bool primary;
  final double maxWidth;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: IntrinsicWidth(
      child: Material(
        color: primary ? AppColors.brandLight : const Color(0x5714181E),
        borderRadius: AppRadii.pillBorder,
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppRadii.pillBorder,
          child: Container(
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: primary ? 30 : 22),
            alignment: Alignment.center,
            decoration: primary
                ? null
                : BoxDecoration(
                    borderRadius: AppRadii.pillBorder,
                    border: Border.all(color: const Color(0x1AFFFFFF)),
                  ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: primary ? FontWeight.w500 : FontWeight.w400,
                color: primary
                    ? const Color(0xFF121418)
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

// ── 3. Marcar no Diário ────────────────────────────────────────────────────

class _DiaryEntry extends StatelessWidget {
  const _DiaryEntry({required this.copy, this.subtitle});

  final MapaCopy copy;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 36),
    child: Material(
      color: const Color(0x0BFFFFFF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const DiaryPage(openRecord: true),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              AppSvgIcon(
                _MapaIcons.of('diary'),
                size: 20,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.t('diaryTitle'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      (subtitle != null && subtitle!.isNotEmpty)
                          ? subtitle!
                          : copy.t('diarySub'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0x99F4F5F7),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                size: 16,
                color: AppColors.textDim,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ── 4-6. 通用列表区（Ver todos / 点击展开证据） ──────────────────────────────

class _RowItem {
  const _RowItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.status,
    required this.detail,
    required this.value,
    required this.valueColor,
    this.statusColor,
    this.evidence,
  });

  final String id;
  final String icon;
  final String title;
  final String status;
  final String detail;
  final String value;
  final Color valueColor;
  final Color? statusColor;
  final String? evidence;
}

class _ListSection extends StatelessWidget {
  const _ListSection({
    required this.sectionKey,
    required this.title,
    required this.icon,
    required this.copy,
    required this.expanded,
    required this.openItems,
    required this.items,
    this.collapsible = true,
    this.bottomSpacing = 36,
  });

  final String sectionKey;
  final String title;
  final String icon;
  final MapaCopy copy;
  final Set<String> expanded;
  final Set<String> openItems;
  final List<_RowItem> items;
  final bool collapsible;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final isExpanded = !collapsible || expanded.contains(sectionKey);
    final visible = isExpanded ? items : items.take(3).toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionIconLabel(icon: icon, label: title),
              ),
              if (collapsible && items.length > 3)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: TextButton(
                    onPressed: () => _toggleSection(context, sectionKey),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            isExpanded
                                ? copy.t('verMenos')
                                : copy.t('verTodos', {'n': '${items.length}'}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up
                              : Icons.chevron_right,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          for (final item in visible)
            Builder(
              builder: (rowContext) => _RowCard(
                key: ValueKey('mapa-row-${item.id}'),
                item: item,
                open: openItems.contains(item.id),
                onToggle: () => _toggleItem(rowContext, item.id),
              ),
            ),
        ],
      ),
    );
  }

  void _toggleSection(BuildContext context, String key) {
    context.findAncestorStateOfType<_MapaPageState>()?.toggleSection(key);
  }

  void _toggleItem(BuildContext context, String id) {
    final state = context.findAncestorStateOfType<_MapaPageState>();
    final opening = !openItems.contains(id);
    state?.toggleItem(id);
    if (opening) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) state?.revealItem(context);
      });
    }
  }
}

class _SectionIconLabel extends StatelessWidget {
  const _SectionIconLabel({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppSvgIcon(_MapaIcons.of(icon), size: 18, color: AppColors.textSecondary),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 20,
            fontWeight: FontWeight.w300,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );
}

class _RowCard extends StatelessWidget {
  const _RowCard({
    super.key,
    required this.item,
    required this.open,
    required this.onToggle,
  });

  final _RowItem item;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: item.evidence == null ? null : onToggle,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0x14FFFFFF))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _CircleIcon(icon: item.icon),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: item.status,
                              style: TextStyle(
                                fontSize: 13,
                                color: item.statusColor ?? AppColors.textMuted,
                              ),
                            ),
                            if (item.detail.isNotEmpty)
                              TextSpan(
                                text: ' · ${item.detail}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (item.value.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * .34,
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: item.value.split(' ').first),
                          if (item.value.contains(' '))
                            TextSpan(
                              text:
                                  ' ${item.value.split(' ').skip(1).join(' ')}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0x66F4F5F7),
                              ),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppFontFamilies.urbanist,
                        fontSize: 17,
                        fontWeight: FontWeight.w300,
                        color: item.valueColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (open && item.evidence != null) ...[
              const SizedBox(height: 10),
              Text(
                item.evidence!,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _CircleIcon extends StatelessWidget {
  const _CircleIcon({required this.icon});

  final String icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 24,
    height: 24,
    child: Center(
      child: AppSvgIcon(
        _MapaIcons.of(icon),
        size: 18,
        color: AppColors.textSecondary,
      ),
    ),
  );
}

// ── 7. Só a pulseira vê ────────────────────────────────────────────────────

class _EarlySignal extends StatelessWidget {
  const _EarlySignal({required this.copy, required this.signal});

  final MapaCopy copy;
  final MapaEarlySignal signal;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionIconLabel(icon: 'olho', label: copy.t('earlyTitle')),
      const SizedBox(height: AppSpacing.sm),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              copy.t('earlyHeadline', {'n': '${signal.leadDays}'}),
              style: const TextStyle(
                fontFamily: AppFontFamilies.urbanist,
                fontSize: 20,
                fontWeight: FontWeight.w400,
                height: 1.25,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            MapaDualAxisChart(signal: signal, copy: copy),
          ],
        ),
      ),
    ],
  );
}

// ── Atlas 解释对话（原型的预置问答） ─────────────────────────────────────────

class _ExplainSheet extends StatefulWidget {
  const _ExplainSheet({required this.copy, required this.data});

  final MapaCopy copy;
  final MapaContent data;

  @override
  State<_ExplainSheet> createState() => _ExplainSheetState();
}

class _ExplainSheetState extends State<_ExplainSheet> {
  int _openQuestion = -1;

  @override
  Widget build(BuildContext context) {
    final c = widget.copy;
    final d = widget.data;
    final remoteFollowups = d.explainFollowups.isNotEmpty
        ? d.explainFollowups
        : <String>[c.t('explainFollowup1'), c.t('explainFollowup2')];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.glassBorderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const AppSvgIcon(AppSvgAssets.atlas, size: 20),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    (d.explainQuestionText != null &&
                            d.explainQuestionText!.isNotEmpty)
                        ? d.explainQuestionText!
                        : (d.isPreliminary && d.heroTime.isEmpty
                              ? c.t('preliminaryQuestion')
                              : c.t('explainTitle', {'time': d.heroTime})),
                    style: AppTypography.title,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                (d.explainAnswerText != null && d.explainAnswerText!.isNotEmpty)
                    ? d.explainAnswerText!
                    : (d.isPreliminary && d.heroTime.isEmpty
                          ? c.t('preliminaryEvidence')
                          : c.t('explainAnswer', {
                              'time': d.heroTime,
                              'matching': '${d.heroMatching}',
                              'total': '${d.heroTotal}',
                              'threshold': '${d.heroThreshold}',
                            })),
                style: const TextStyle(
                  fontSize: 15.5,
                  height: 1.55,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < remoteFollowups.length; i++) ...[
                _Followup(
                  label: remoteFollowups[i],
                  answer: d.explainFollowups.isEmpty && i == 0
                      ? c.t('explainFollowup1Answer')
                      : '',
                  open: _openQuestion == i,
                  onTap: () => setState(
                    () => _openQuestion = _openQuestion == i ? -1 : i,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: c.t('openAtlas'),
                onPressed: () {
                  Navigator.of(context).pop();
                  try {
                    AtlasOverlayScope.show(
                      context,
                      origin: 'home',
                      pageKey: 'mapa',
                    );
                  } catch (_) {
                    // Mapa 可从任意入口打开；没有 Atlas 浮层祖先时保持当前页。
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Followup extends StatelessWidget {
  const _Followup({
    required this.label,
    required this.answer,
    required this.open,
    required this.onTap,
  });

  final String label;
  final String answer;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Material(
      color: AppColors.glass,
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillBorder,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              if (open && answer.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  answer,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

// ── 图标映射（复用项目里从原型导出的 SVG） ───────────────────────────────────

abstract final class _MapaIcons {
  static const _base = 'assets/icons/site/';

  static String of(String key) {
    if (key == 'grafo') return '${_base}mapa-discoveries.svg';
    if (key == 'ciclo') return '${_base}mapa-cycle.svg';
    final name = switch (key) {
      'taca' => 'taca',
      'cafe' => 'cafe',
      'relo' => 'relo',
      'lua' => 'lua',
      'ciclo' => 'ovo',
      'pes' => 'pes',
      'corre' => 'corre',
      'sol' => 'sol',
      'olho' => 'mente',
      'grafo' => 'grafo',
      'raio' => 'raio',
      'diary' => 'nota',
      _ => 'nota',
    };
    return '${_base}diary-$name.svg';
  }
}

/// 健康面板（Saúde tab）的 Mapa 入口摘要卡。
///
/// 默认从 `GET /mapa/overview` 取真实数据；传入 [content] 或置
/// [useDemoData] 时不发请求（widget 测试与原型预览用）。
class MapaEntryCard extends StatefulWidget {
  const MapaEntryCard({super.key, this.content, this.useDemoData = false});

  final MapaContent? content;
  final bool useDemoData;

  @override
  State<MapaEntryCard> createState() => _MapaEntryCardState();
}

class _MapaEntryCardState extends State<MapaEntryCard> {
  MapaContent? _remote;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested || widget.content != null || widget.useDemoData) return;
    AtlasRepository? repository;
    try {
      repository = AtlasScope.of(context);
    } catch (_) {
      return;
    }
    _requested = true;
    repository
        .fetchMapaOverview()
        .then((overview) {
          if (mounted) {
            setState(() => _remote = MapaContent.fromOverview(overview));
          }
        })
        .catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final copy = MapaCopy.of(context);
    final data =
        widget.content ??
        (widget.useDemoData ? MapaDemoContent.instance : _remote);
    if (data == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Material(
        color: AppColors.glass,
        borderRadius: AppRadii.cardBorder,
        child: InkWell(
          borderRadius: AppRadii.cardBorder,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => MapaPage(
                content: widget.useDemoData ? null : data,
                useDemoData: widget.useDemoData,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppSvgIcon(AppSvgAssets.atlas, size: 18),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        copy.t('panelTitle'),
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: AppColors.textDim,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  copy.t('panelSubtitle'),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                MapaScatterPreview(points: data.previewPoints),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(
                      copy.t('panelCount', {'n': '${data.confirmedCount}'}),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.sage,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      copy.t('panelHint'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
