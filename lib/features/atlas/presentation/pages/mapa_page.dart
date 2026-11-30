import 'dart:async';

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

  @override
  void initState() {
    super.initState();
    unawaited(_loadReminder());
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
    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        title: Text(copy.t('pageTitle'), style: AppTypography.title),
      ),
      body: Stack(
        children: [
          // .ax-foto：山景铺底 + 渐隐到画布色。
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 620,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, 0.22, 0.5, 0.76, 0.94],
                    colors: [
                      Color(0x590C0E12),
                      Color(0x1F0C0E12),
                      Color(0x470C0E12),
                      Color(0xD9121418),
                      AppColors.canvas,
                    ],
                  ),
                ),
                child: Image.asset(
                  'assets/images/mapa-montanha.webp',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.32),
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          RefreshIndicator(
            color: AppColors.action,
            backgroundColor: AppColors.surface,
            onRefresh: () async {
              await Future<void>.delayed(const Duration(milliseconds: 320));
              if (mounted) setState(() {});
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                104,
                AppSpacing.md,
                120,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Hero(copy: copy, data: data),
                const SizedBox(height: AppSpacing.xl),
                _Tonight(
                  copy: copy,
                  data: data,
                  reminderSet: _reminderSet,
                  onReminder: () => _toggleReminder(copy, data),
                  onExplain: () => _showExplain(context, copy, data),
                ),
                const SizedBox(height: AppSpacing.md),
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
    valueColor: p.value.startsWith('−')
        ? AppColors.rose
        : AppColors.sage,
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
    valueColor: AppColors.rose,
    statusColor: AppColors.sky,
    evidence:
        '${c.t(t.statusKey)} · ${c.t(t.helpKey)}',
  );

  _RowItem _forecastItem(MapaCopy c, MapaForecast f, int i) => _RowItem(
    id: 'prx$i',
    icon: f.icon,
    title: c.t(f.titleKey),
    status: c.t(f.whenKey),
    detail: '${c.t(f.conditionKey)} · ${c.t(f.basisKey)}',
    value: f.value,
    valueColor: f.positive ? AppColors.sage : AppColors.rose,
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

// ── 1. Hero ─────────────────────────────────────────────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({required this.copy, required this.data});

  final MapaCopy copy;
  final MapaContent data;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      // .ax-hero-n：64px Urbanist 300 + smaller "em 10"。
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '${data.heroScore}',
            style: const TextStyle(
              fontFamily: AppFontFamilies.urbanist,
              fontSize: 64,
              fontWeight: FontWeight.w300,
              height: 1,
              color: AppColors.textPrimary,
              shadows: [Shadow(blurRadius: 24, color: Color(0x4D000000))],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            copy.t('heroOutOf'),
            style: const TextStyle(
              fontFamily: AppFontFamilies.urbanist,
              fontSize: 20,
              fontWeight: FontWeight.w300,
              color: AppColors.textHalf,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xs),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.sage.withValues(alpha: 0.16),
          borderRadius: AppRadii.pillBorder,
          border: Border.all(color: AppColors.sage.withValues(alpha: 0.45)),
        ),
        child: Text(
          copy.t('heroBadge').toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: AppColors.sage,
          ),
        ),
      ),
      const SizedBox(height: 18),
      Text(
        copy.t('heroHeadline', {'time': data.heroTime}),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: AppFontFamilies.urbanist,
          fontSize: 30,
          fontWeight: FontWeight.w300,
          height: 1.18,
          letterSpacing: -0.3,
          color: AppColors.textPrimary,
          shadows: [Shadow(blurRadius: 24, color: Color(0x59000000))],
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        copy.t('heroEvidence', {
          'matching': '${data.heroMatching}',
          'total': '${data.heroTotal}',
          'time': data.heroTime,
          'threshold': '${data.heroThreshold}',
        }),
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 15,
          height: 1.5,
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
      _SectionIconLabel(
        icon: 'lua',
        label: copy.t('tonight'),
        onPhoto: true,
      ),
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          Expanded(
            child: _ActionPill(
              label: copy.t(
                reminderSet ? 'reminderSet' : 'remind',
                {'time': data.reminderTime},
              ),
              primary: true,
              onPressed: onReminder,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _ActionPill(
              label: copy.t('why', {'time': data.heroTime}),
              primary: false,
              onPressed: onExplain,
            ),
          ),
        ],
      ),
    ],
  );
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.primary,
    required this.onPressed,
  });

  final String label;
  final bool primary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 54,
    child: Material(
      color: primary
          ? AppColors.brandLight
          : AppColors.surfaceDock.withValues(alpha: 0.78),
      borderRadius: AppRadii.pillBorder,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadii.pillBorder,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: primary ? const Color(0xFF121418) : AppColors.textPrimary,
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
  const _DiaryEntry({required this.copy});

  final MapaCopy copy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
    child: Material(
      color: AppColors.glass,
      borderRadius: AppRadii.controlBorder,
      child: InkWell(
        borderRadius: AppRadii.controlBorder,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const DiaryPage(openRecord: true),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              _CircleIcon(icon: 'diary'),
              const SizedBox(width: AppSpacing.sm),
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
                        color: AppColors.textMuted,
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
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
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
          const SizedBox(height: AppSpacing.sm),
          for (final item in visible) ...[
            _RowCard(
              item: item,
              open: openItems.contains(item.id),
              onToggle: () => _toggleItem(context, item.id),
            ),
            const SizedBox(height: 6),
          ],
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
            fontSize: 21,
            fontWeight: FontWeight.w400,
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
    color: AppColors.glass,
    borderRadius: AppRadii.controlBorder,
    child: InkWell(
      onTap: item.evidence == null ? null : onToggle,
      borderRadius: AppRadii.controlBorder,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _CircleIcon(icon: item.icon),
                const SizedBox(width: AppSpacing.sm),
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
                                color:
                                    item.statusColor ?? AppColors.textMuted,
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
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.glass,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.value,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: item.valueColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (open && item.evidence != null) ...[
              const SizedBox(height: AppSpacing.sm),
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
                  onTap: () =>
                      setState(() => _openQuestion = _openQuestion == i ? -1 : i),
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
