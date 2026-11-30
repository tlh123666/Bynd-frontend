import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../design_system/design_system.dart';
import '../../../diary/presentation/diary_page.dart';
import 'atlas_chat_page.dart';
import 'mapa_charts.dart';
import 'mapa_content.dart';

/// Mapa 页 —— 1:1 还原设计原型 bynd-app.vercel.app（bynd-app · MapaNovo）。
///
/// 页面自上而下 9 块：山景 Hero（评分/徽章/标题句/证据句）、Hoje à noite
/// 行动区、Marcar no Diário、Seus padrões、Em teste、O que vem aí、
/// Só a pulseira vê，外加顶栏与列表折叠交互。
///
/// 数据层与页面解耦：默认 [MapaDemoContent]（Clara 演示场景），
/// 接后端时传入 `MapaPage(content: MapaContent.fromOverview(...))` 即可。
class MapaPage extends StatefulWidget {
  const MapaPage({super.key, this.content});

  final MapaContent? content;

  @override
  State<MapaPage> createState() => _MapaPageState();
}

class _MapaPageState extends State<MapaPage> {
  static const _reminderKey = 'mapa_reminder_2230';

  bool _reminderSet = false;
  final Set<String> _expanded = <String>{};
  final Set<String> _openItems = <String>{};

  // 原型的 .ax-foto 是 .page 内的 absolute 层，随内容一起向上滚动；
  // .sn-cab 是 sticky 顶栏，滚动后叠加一层深色渐变 + 模糊。
  // 这里用同一个滚动位置驱动两者，保证顶栏颜色变化与山图位移同步。
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    unawaited(_loadReminder());
    _scrollController.addListener(() {
      _scrollOffset.value = _scrollController.hasClients
          ? _scrollController.offset.clamp(0.0, 4000.0)
          : 0.0;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  Future<void> _loadReminder() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _reminderSet = prefs.getBool(_reminderKey) ?? false);
  }

  Future<void> _toggleReminder(MapaCopy copy, MapaContent data) async {
    final next = !_reminderSet;
    setState(() => _reminderSet = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderKey, next);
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

  @override
  Widget build(BuildContext context) {
    final copy = MapaCopy.of(context);
    final data = widget.content ?? MapaDemoContent.instance;
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final screenHeight = media.size.height;

    // 原型：.page padding-top = safe-top，.sn-cab ≈ 100px，.ax-hero margin-top 56px。
    const headerHeight = 100.0;
    final topBarHeight = topInset + 56.0;
    final heroTop = topInset + headerHeight + 56.0;
    // .ax-hero 的 min-height: calc(100svh - safe-top - 385px)，撑出首屏留白。
    final heroMinHeight = (screenHeight - topInset - 385.0).clamp(280.0, 520.0);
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
                    Color(0xFF222C38),
                    Color(0xFF1A2029),
                    Color(0xFF121418),
                    Color(0xFF121418),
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
            onRefresh: () async {
              await Future<void>.delayed(const Duration(milliseconds: 320));
              if (mounted) setState(() {});
            },
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                heroTop,
                AppSpacing.md,
                150,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: heroMinHeight),
                    child: _Hero(copy: copy, data: data),
                  ),
                  _Tonight(
                    copy: copy,
                    data: data,
                    reminderSet: _reminderSet,
                    onReminder: () => _toggleReminder(copy, data),
                    onExplain: () => _showExplain(context, copy, data),
                  ),
                  const SizedBox(height: 18),
                  _DiaryEntry(copy: copy),
                  _ListSection(
                    sectionKey: 'pad',
                    title: copy.t('patterns'),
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
                  const SizedBox(height: 40),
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

  _RowItem _patternItem(MapaCopy c, MapaPattern p, int i) => _RowItem(
    id: 'pad$i',
    icon: p.icon,
    title: c.t(p.titleKey),
    status: c.t('confirmed'),
    detail: c.t(p.metricKey),
    value: p.unit.isEmpty ? p.value : '${p.value} ${p.unit}',
    valueColor: AppColors.textPrimary,
    statusColor: AppColors.sage,
    evidence:
        '${c.t('evidenceLine', {'a': '${p.matching}', 'b': '${p.total}'})} · '
        '${c.t('since', {'d': p.since})}',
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
    evidence: '${c.t(t.statusKey)} · ${c.t(t.helpKey)}',
  );

  _RowItem _forecastItem(MapaCopy c, MapaForecast f, int i) => _RowItem(
    id: 'prx$i',
    icon: f.icon,
    title: c.t(f.titleKey),
    status: c.t(f.whenKey),
    detail: '${c.t(f.conditionKey)} · ${c.t(f.basisKey)}',
    value: f.value,
    valueColor: AppColors.textPrimary,
    statusColor: f.positive ? AppColors.sage : AppColors.signalAttention,
  );

  void _showExplain(BuildContext context, MapaCopy copy, MapaContent data) {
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
                          stops: const [0, 0.6, 1],
                          colors: [
                            Color.fromRGBO(0, 0, 0, 0.50 * t),
                            Color.fromRGBO(0, 0, 0, 0.32 * t),
                            Color.fromRGBO(0, 0, 0, 0.0),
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
                      icon: const Icon(Icons.chevron_left, size: 24),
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

/// .ax-foto：夜色山景 + 顶部压暗渐变 + 65% 后 mask 渐隐。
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
      foregroundDecoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.20, 0.45, 0.65, 1],
          colors: [
            Color(0x610E1118),
            Color(0x1A0E1118),
            Color(0x4010141E),
            Color(0xCC121620),
            Color(0xFF121620),
          ],
        ),
      ),
      child: Image.asset(
        'assets/images/mapa-noite-azul.webp',
        width: double.infinity,
        height: height,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    ),
  );
}

// ── 1. Hero ─────────────────────────────────────────────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({required this.copy, required this.data});

  final MapaCopy copy;
  final MapaContent data;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // .ax-hero-l：68px 数字 + "em 10" + 绿色 selo 同行，全部左对齐。
      // 用 Wrap 而不是 Row：大字号/窄屏时 selo 自动换到下一行，不溢出。
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 6,
        runSpacing: 2,
        children: [
          Text(
            '${data.heroScore}',
            style: const TextStyle(
              fontFamily: AppFontFamilies.urbanist,
              fontSize: 68,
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
            child: Text(
              copy.t('heroBadge').toUpperCase(),
              style: const TextStyle(
                fontFamily: AppFontFamilies.urbanist,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
                color: Color(0xFF8FD6AB),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(
        copy.t('heroHeadline', {'time': data.heroTime}),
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
        copy.t('heroEvidence', {
          'matching': '${data.heroMatching}',
          'total': '${data.heroTotal}',
          'time': data.heroTime,
          'threshold': '${data.heroThreshold}',
        }),
        style: const TextStyle(
          fontSize: 17,
          height: 1.55,
          color: AppColors.textSecondary,
        ),
      ),
    ],
  );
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
      _SectionIconLabel(icon: 'lua', label: copy.t('tonight'), onPhoto: true),
      const SizedBox(height: AppSpacing.sm),
      LayoutBuilder(
        builder: (context, constraints) {
          final maxPill = (constraints.maxWidth - 10) / 2;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ActionPill(
                label: copy.t('why', {'time': data.heroTime}),
                primary: false,
                maxWidth: maxPill,
                onPressed: onExplain,
              ),
              const SizedBox(width: 10),
              _ActionPill(
                label: copy.t(reminderSet ? 'reminderSet' : 'remind', {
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
    child: Material(
      color: primary ? AppColors.brandLight : const Color(0x5714181E),
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadii.pillBorder,
        child: Container(
          height: 48,
          padding: EdgeInsets.symmetric(horizontal: primary ? 26 : 22),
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
              color: primary ? const Color(0xFF121418) : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    ),
  );
}

// ── 3. Marcar no Diário ────────────────────────────────────────────────────

class _DiaryEntry extends StatelessWidget {
  const _DiaryEntry({required this.copy});

  final MapaCopy copy;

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
                      copy.t('diarySub'),
                      style: const TextStyle(
                        fontSize: 13,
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
  });

  final String sectionKey;
  final String title;
  final String icon;
  final MapaCopy copy;
  final Set<String> expanded;
  final Set<String> openItems;
  final List<_RowItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final isExpanded = expanded.contains(sectionKey);
    final visible = isExpanded ? items : items.take(3).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionIconLabel(icon: icon, label: title),
              ),
              if (items.length > 3)
                Flexible(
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
            _RowCard(
              item: item,
              open: openItems.contains(item.id),
              onToggle: () => _toggleItem(context, item.id),
            ),
        ],
      ),
    );
  }

  void _toggleSection(BuildContext context, String key) {
    context.findAncestorStateOfType<_MapaPageState>()?.toggleSection(key);
  }

  void _toggleItem(BuildContext context, String id) {
    context.findAncestorStateOfType<_MapaPageState>()?.toggleItem(id);
  }
}

class _SectionIconLabel extends StatelessWidget {
  const _SectionIconLabel({
    required this.icon,
    required this.label,
    this.onPhoto = false,
  });

  final String icon;
  final String label;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppSvgIcon(
        _MapaIcons.of(icon),
        size: 18,
        color: onPhoto ? AppColors.textPrimary : AppColors.textSecondary,
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 22,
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
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.symmetric(vertical: 14),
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
                  Text(
                    item.value,
                    style: TextStyle(
                      fontFamily: AppFontFamilies.urbanist,
                      fontSize: 17,
                      fontWeight: FontWeight.w300,
                      color: item.valueColor,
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
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: const BoxDecoration(
      color: AppColors.glass,
      shape: BoxShape.circle,
    ),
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
                    c.t('explainTitle', {'time': d.heroTime}),
                    style: AppTypography.title,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                c.t('explainAnswer', {
                  'time': d.heroTime,
                  'matching': '${d.heroMatching}',
                  'total': '${d.heroTotal}',
                  'threshold': '${d.heroThreshold}',
                }),
                style: const TextStyle(
                  fontSize: 15.5,
                  height: 1.55,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < 2; i++) ...[
                _Followup(
                  label: c.t(i == 0 ? 'explainFollowup1' : 'explainFollowup2'),
                  answer: i == 0 ? c.t('explainFollowup1Answer') : '',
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
                    AtlasOverlayScope.show(context, origin: 'home');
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
      'diary' => 'livro',
      _ => 'nota',
    };
    return '${_base}diary-$name.svg';
  }
}

/// 健康面板（Saúde tab）的 Mapa 入口摘要卡。
class MapaEntryCard extends StatelessWidget {
  const MapaEntryCard({super.key, this.content});

  final MapaContent? content;

  @override
  Widget build(BuildContext context) {
    final copy = MapaCopy.of(context);
    final data = content ?? MapaDemoContent.instance;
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
            MaterialPageRoute<void>(builder: (_) => MapaPage(content: content)),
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
