import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../design_system/design_system.dart';
import '../../application/atlas_scope.dart';
import '../../data/atlas_repository.dart';
import '../../data/models/mapa.dart';
import '../../../diary/presentation/diary_page.dart';
import '../../../membership/data/subscription_service.dart';
import '../../../membership/presentation/pages/subscription_page.dart';
import 'mapa_charts.dart';
import 'mapa_content.dart';

/// 原型 `.cab` sticky 占 50px + `.mp-hero{margin-top:196px}`，
/// kicker 落在屏幕高度约 38%（参考稿 y=335/852）。标题栏在本 App 里是
/// Stack 覆盖层、不占文档流，所以这里把 246px 补回正文起点。
double _heroTop(BuildContext context) {
  final h = MediaQuery.of(context).size.height;
  return (h * 0.30).clamp(210.0, 300.0).toDouble();
}

/// Mapa 页面 · 04/12 参考稿 1:1 对齐版。
///
/// 结构：弧光 Hero → Corpo e mente 14 天轨迹 → Suas descobertas 双向条形图
/// → 两张摘要卡与行动按钮 → Como funciona 弹层 → Suas descobertas 子页。
///
/// 所有数字来自 `/mapa/overview` 的真实证据；演示数字只在 `useDemoData`
/// 的离线预览里出现。样本不足时保持区块可见并明确标注 preliminary。
class MapaPage extends StatefulWidget {
  const MapaPage({super.key, this.content, this.useDemoData = false});

  final MapaContent? content;
  final bool useDemoData;

  @override
  State<MapaPage> createState() => _MapaPageState();
}

class _MapaPageState extends State<MapaPage> with WidgetsBindingObserver {
  static const _legacyReminderKey = 'mapa_reminder_2230';

  static String _reminderKeyFor(String? relationshipId) =>
      (relationshipId == null || relationshipId.isEmpty)
      ? _legacyReminderKey
      : 'mapa_reminder_$relationshipId';

  bool _reminderSet = false;
  MapaContent? _remote;
  bool _loading = false;
  bool _loadFailed = false;
  AtlasRepository? _repository;

  /// 进行中的一次总览读取，以及读取期间是否又有刷新请求排队的标记。
  Future<void>? _inFlight;
  bool _reloadQueued = false;

  final ScrollController _scrollController = ScrollController();

  /// 原型 `.cab.vidro`：滚到标题被内容顶住时，标题栏变成毛玻璃背景。
  bool _headerGlass = false;

  void _onScroll() {
    final glass = _scrollController.offset >= 8;
    if (glass != _headerGlass && mounted) {
      setState(() => _headerGlass = glass);
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
    membershipRevision.addListener(_onMembershipChanged);
    final pureDemo = widget.useDemoData;
    if (pureDemo) {
      unawaited(_loadReminder());
    } else {
      _loading = widget.content == null;
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
    }
  }

  void _onMembershipChanged() {
    if (widget.useDemoData || !mounted) return;
    unawaited(_load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    // 回到前台时权益可能已在别处生效（待处理的购买、另一台设备付款）。
    // 已经解锁的页面不必再向商店核对。
    final current = _remote ?? widget.content;
    if (current != null && !current.locked) return;
    unawaited(_refreshAfterMembership());
  }

  /// 先让后端向商店核对一次权益，再重读总览。
  ///
  /// [purchaseRevisionBefore] 是打开订阅页之前的购买计数：计数变了说明用户
  /// 刚刚确实付了款，而商店侧偶尔晚几秒才把权益标成生效，所以仍锁定时
  /// 隔几秒再核对，最多三次；没发起过付费就只核对一次。
  Future<void> _refreshAfterMembership({int? purchaseRevisionBefore}) async {
    if (widget.useDemoData || !mounted) return;
    final attempts = purchaseRevisionBefore == null
        ? 1
        : 3;
    for (var attempt = 0; attempt < attempts && mounted; attempt++) {
      await SubscriptionService.instance.syncBackend();
      if (!mounted) return;
      await _load();
      final data = _remote;
      final purchased =
          purchaseRevisionBefore != null &&
          membershipPurchaseRevision != purchaseRevisionBefore;
      if (!purchased || data == null || !data.locked) return;
      if (attempt < attempts - 1) {
        await Future<void>.delayed(const Duration(seconds: 3));
      }
    }
  }

  AtlasRepository? get _repo {
    if (_repository != null) return _repository;
    try {
      _repository = AtlasScope.of(context);
    } catch (_) {
      return null;
    }
    return _repository;
  }

  /// 合并并发刷新：购买成功的通知与「从订阅页返回」常常同时触发，
  /// 进行中的那次读完后如有新请求再补读一次，保证最终显示的是最新一帧。
  Future<void> _load() {
    final running = _inFlight;
    if (running != null) {
      _reloadQueued = true;
      return running;
    }
    final run = _loadOnce().whenComplete(() {
      _inFlight = null;
      if (_reloadQueued && mounted) {
        _reloadQueued = false;
        unawaited(_load());
      }
    });
    _inFlight = run;
    return run;
  }

  Future<void> _loadOnce() async {
    final repository = _repo;
    if (repository == null) {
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
    membershipRevision.removeListener(_onMembershipChanged);
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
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

  Future<void> _openSubscription() async {
    final purchaseRevision = membershipPurchaseRevision;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const SubscriptionPage(),
      ),
    );
    // widget.content 只是入口卡带进来的首帧快照，不能当成「不再刷新」的依据：
    // 否则从入口卡进入的用户付款后，本页会一直停在购买前的锁定画面。
    await _refreshAfterMembership(purchaseRevisionBefore: purchaseRevision);
  }

  void _openHowItWorks(MapaCopy copy) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151A20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _HowItWorksSheet(copy: copy),
    );
  }

  void _openAllDiscoveries(MapaCopy copy, MapaContent data) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _DiscoveriesPage(
          copy: copy,
          data: data,
          reminderSet: _reminderSet,
          onReminder: () => _toggleReminder(copy, data),
        ),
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
    if (data.locked) {
      return _MapaLockedPage(
        copy: copy,
        discoveryCount: data.lockedDiscoveryCount,
        patternCount: data.lockedPatternCount,
        signalCount: data.lockedSignalCount,
        onSubscribe: () => unawaited(_openSubscription()),
        onInfo: () => _openHowItWorks(copy),
      );
    }
    if (data.isEmpty) {
      return _MapaEmptyPage(copy: copy, onRefresh: _load);
    }

    final media = MediaQuery.of(context);
    final topInset = media.padding.top < 50 ? 20.0 : media.padding.top;
    final dockInset = media.padding.bottom > AppSizes.navBottomInset
        ? media.padding.bottom
        : AppSizes.navBottomInset;
    // AppBottomNav 是悬浮在 Stack 上的：SafeArea 底部内边距 + 56px 胶囊。
    // 滚动区必须额外留出这段高度，否则最后一张卡会被底部 tab 盖住。
    const navHeight = 56.0 + AppSizes.navBottomInset;

    return Scaffold(
      backgroundColor: const Color(0xFF111519),
      body: Stack(
        children: [
          const _MapaBackdrop(),
          RefreshIndicator(
            color: AppColors.action,
            backgroundColor: AppColors.surface,
            onRefresh: _repo != null
                ? _load
                : () async {
                    await Future<void>.delayed(const Duration(milliseconds: 320));
                    if (mounted) setState(() {});
                  },
            child: SingleChildScrollView(
              key: const ValueKey('mapa-scroll'),
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              // 原型 .arco 从 left:0/right:0/top:0 全幅铺底；正文与卡片
              // 分别按 CSS 的 20px / 8px 内缩，不再给整页套 20px 外边距。
              padding: EdgeInsets.only(bottom: dockInset + navHeight + 24),
              child: Stack(
                children: [
                  // 弧光图放进滚动内容，才会像原型那样随页面一起上滑。
                  const _ArcBackdrop(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Hero(copy: copy, data: data),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (data.mindBody.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          _BodyMindSection(copy: copy, data: data),
                        ],
                        if (data.discoveries.isNotEmpty) ...[
                          const SizedBox(height: 30),
                          _DiscoveriesSection(
                            copy: copy,
                            data: data,
                            onOpenAll: () => _openAllDiscoveries(copy, data),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (data.discoveries.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: _SummaryCards(
                        copy: copy,
                        data: data,
                        onOpenAll: () => _openAllDiscoveries(copy, data),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _ActionRow(
                      copy: copy,
                      data: data,
                      reminderSet: _reminderSet,
                      onReminder: () => _toggleReminder(copy, data),
                      onOpenAll: () => _openAllDiscoveries(copy, data),
                    ),
                  ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              copy: copy,
              topInset: topInset,
              glass: _headerGlass,
              onInfo: () => _openHowItWorks(copy),
            ),
          ),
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
    backgroundColor: const Color(0xFF111519),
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
                  AppButton(label: copy.t('mapaRetry'), onPressed: () => onRetry()),
                ],
              ),
            ),
    ),
  );
}

class _MapaEmptyPage extends StatelessWidget {
  const _MapaEmptyPage({required this.copy, required this.onRefresh});

  final MapaCopy copy;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF111519),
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

class _MapaLockedPage extends StatelessWidget {
  const _MapaLockedPage({
    required this.copy,
    required this.discoveryCount,
    required this.patternCount,
    required this.signalCount,
    required this.onSubscribe,
    required this.onInfo,
  });

  final MapaCopy copy;
  final int discoveryCount;
  final int patternCount;
  final int signalCount;
  final VoidCallback onSubscribe;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topInset = media.padding.top < 50 ? 20.0 : media.padding.top;
    final dockInset = media.padding.bottom > AppSizes.navBottomInset
        ? media.padding.bottom
        : AppSizes.navBottomInset;
    return Scaffold(
      key: const Key('mapa-locked'),
      backgroundColor: const Color(0xFF111519),
      body: Stack(
        children: [
          const _MapaBackdrop(),
          SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: dockInset + 28),
            child: Stack(
              children: [
                // 原型 .arco 高 560、全幅铺底；不能用 420，否则弧线被截断。
                const _ArcBackdrop(),
                // 必须 stretch：start 会让 Column 收缩到内容宽度，
                // 右侧露出的就是底层渐变，看起来像一条阴影带。
                Column(
                  key: const Key('mapa-locked-body'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: _heroTop(context)),
                    Padding(
                  // 原型正文统一 20px 内缩，弧光图由 Stack 底层全幅铺底。
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x1FE8C07A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          copy.t('mapaLockedBadge'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFE8C07A),
                            letterSpacing: .6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        copy.t('mapaLockedTitle'),
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 28,
                          fontWeight: FontWeight.w300,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        copy.t('mapaLockedSummary', {
                          'signals': '$signalCount',
                          'discoveries': '$discoveryCount',
                        }),
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  // 卡片按原型 .cartao / .duo 的 8px 边距，接近全幅。
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                  key: const Key('mapa-locked-counts'),
                  children: [
                    Expanded(
                      child: _LockedMetric(
                        value: discoveryCount,
                        label: copy.t('mapaLockedDiscoveries'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _LockedMetric(
                        value: patternCount,
                        label: copy.t('mapaLockedPatterns'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _LockedMetric(
                        value: signalCount,
                        label: copy.t('mapaLockedSignals'),
                      ),
                    ),
                  ],
                ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Container(
                    key: const Key('mapa-locked-hidden'),
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF191E24),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0x1FFFFFFF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lock_outline,
                            size: 14,
                            color: Color(0xFFE8C07A),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            copy.t('mapaLockedHidden'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE8C07A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Container(
                                height: 8,
                                width: i == 1 ? 96.0 : 124.0,
                                decoration: BoxDecoration(
                                  color: const Color(0x14FFFFFF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                height: 8,
                                width: i == 2 ? 34.0 : 48.0,
                                decoration: BoxDecoration(
                                  color: const Color(0x10FFFFFF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                AppButton(
                  key: const Key('mapa-locked-cta'),
                  label: copy.t('mapaLockedCta'),
                  onPressed: onSubscribe,
                ),
                Center(
                  child: TextButton(
                    key: const Key('mapa-locked-later'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(
                      copy.t('mapaLockedLater'),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                    ],
                  ),
                ),
              ],
            ),
                ],
              ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              copy: copy,
              topInset: topInset,
              onInfo: onInfo,
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedMetric extends StatelessWidget {
  const _LockedMetric({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
    decoration: BoxDecoration(
      color: const Color(0xFF191E24),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0x1FFFFFFF)),
    ),
    child: Column(
      children: [
        Text(
          '$value',
          key: Key('mapa-locked-metric-$label'),
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 22,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: const TextStyle(
            fontSize: 10,
            height: 1.2,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

/// 原型 CSS `.arco`：left:0/right:0/top:0、height:560、整幅背景图，
/// 底部用 mask 渐隐；`.a-base/.a-luz/.a-halo` 三个 keyframes 分别是
/// 上浮淡入、扫光与呼吸。放在滚动内容里的 Stack 底层，图片会随页面滚走。
class _ArcBackdrop extends StatefulWidget {
  const _ArcBackdrop();

  /// 原型 `.arco{height:560px}`，全幅铺底。
  static const double arcHeight = 560;

  @override
  State<_ArcBackdrop> createState() => _ArcBackdropState();
}

class _ArcBackdropState extends State<_ArcBackdrop>
    with TickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final CurvedAnimation _entryCurve = CurvedAnimation(
    parent: _entry,
    curve: Curves.easeOutCubic,
  );
  late final AnimationController _breathe = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );
  bool _started = false;

  @override
  void dispose() {
    _entry.dispose();
    _breathe.dispose();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) {
      _started = true;
      // 测试/减少动态效果时直接停在终态，避免无限循环动画让 pumpAndSettle 卡住。
      if (MediaQuery.of(context).disableAnimations) {
        _entry.value = 1;
      } else {
        _entry.forward();
        _breathe.repeat(reverse: true);
        _sweep.repeat();
      }
    }
    return Positioned(
    top: 0,
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([_entry, _breathe, _sweep]),
        builder: (context, _) {
          final t = _entryCurve.value;
          return SizedBox(
            height: _ArcBackdrop.arcHeight,
            child: Stack(
              children: [
                Transform.scale(
                  scale: 0.97 + 0.03 * t,
                  alignment: Alignment.topCenter,
                  child: Transform.translate(
                    offset: Offset(0, 46 * (1 - t)),
                    child: Opacity(
                      opacity: t,
                      child: ClipRect(
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (rect) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, 0.52, 0.76, 1],
                          colors: [
                            Colors.black,
                            Colors.black,
                            Color(0x73000000),
                            Colors.transparent,
                          ],
                        ).createShader(rect),
                        child: Image.asset(
                          'assets/images/reading/mapa-arco-luz.jpg',
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
                // .a-halo：弧线中心的呼吸光晕。
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  height: 170,
                  child: Opacity(
                    opacity: 0.25 + 0.3 * _breathe.value,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0, 0.55),
                          radius: 0.85,
                          colors: [Color(0x66FF9A5A), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
                // .a-luz：原型是把弧光图复制一层，filter 提亮后叠回原图，
                // 再用 300% 宽的横向渐变遮罩从右向左扫，亮条会沿着弧线走，
                // 而不是一条竖直白光。mask 的 stops 对应
                // linear-gradient(90deg,transparent 35%,#000 50%,transparent 65%)。
                Positioned.fill(
                  child: KeyedSubtree(
                    key: const Key('mapa-arc-sweep'),
                    child: Opacity(
                    opacity: 0.75,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) {
                        // mask-size:300% + mask-position:100%→0，
                        // 亮条（遮罩 50% 处）随之从屏幕左侧扫到右侧。
                        final w = rect.width;
                        final left = rect.left - 2 * w + 2 * w * _sweep.value;
                        return LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.topRight,
                          stops: const [0, 0.35, 0.5, 0.65, 1],
                          colors: const [
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black,
                            Colors.transparent,
                            Colors.transparent,
                          ],
                        ).createShader(
                          Rect.fromLTWH(left, rect.top, 3 * w, rect.height),
                        );
                      },
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.matrix(<double>[
                          1.9, 0, 0, 0, 0, //
                          0, 1.9, 0, 0, 0, //
                          0, 0, 1.9, 0, 0, //
                          0, 0, 0, 1, 0, //
                        ]),
                        child: Image.asset(
                          'assets/images/reading/mapa-arco-luz.jpg',
                          fit: BoxFit.fitWidth,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
  }
}

/// 原型 `#app` 的背景渐变：#182026 → #151b20 → #111519。
class _MapaBackdrop extends StatelessWidget {
  const _MapaBackdrop();

  @override
  Widget build(BuildContext context) => const Positioned.fill(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF182026), Color(0xFF151B20), Color(0xFF111519)],
          stops: [0, 0.45, 1],
        ),
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.copy,
    required this.topInset,
    required this.onInfo,
    this.glass = false,
  });

  final MapaCopy copy;
  final double topInset;
  final VoidCallback onInfo;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final bar = SizedBox(
      // 原型 .cab{height:calc(var(--sa) + 50px);padding-top:calc(var(--sa) + 15px)}。
      height: topInset + 58,
      child: Padding(
        padding: EdgeInsets.only(top: topInset + 18),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              copy.t('pageTitle'),
              style: const TextStyle(
                fontFamily: AppFontFamilies.urbanist,
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            Positioned(
              right: 8,
              child: IconButton(
                key: const Key('mapa-how-it-works'),
                onPressed: onInfo,
                icon: const Icon(Icons.info_outline, size: 21),
                color: AppColors.textSecondary,
                tooltip: copy.t('comoFunciona'),
              ),
            ),
          ],
        ),
      ),
    );
    if (!glass) return bar;
    // 原型 `.cab.vidro`：滚动后背景渐变 + backdrop-filter: blur(14px)。
    return ClipRect(
      child: BackdropFilter(
        key: const Key('mapa-header-blur'),
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xB8111519), Color(0x66111519), Color(0x00111519)],
              stops: [0, 0.6, 1],
            ),
          ),
          child: bar,
        ),
      ),
    );
  }
}

// ── 1. Hero ─────────────────────────────────────────────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({required this.copy, required this.data});

  final MapaCopy copy;
  final MapaContent data;

  @override
  Widget build(BuildContext context) {
    final confirmed = data.discoveries
        .where((item) => item.group == 'help' || item.group == 'weigh')
        .length;
    final confirmedCount = confirmed > 0 ? confirmed : data.confirmedCount;
    final testing = data.discoveries
        .where((item) => item.isTesting)
        .length;
    final days = data.daysObserved > 0 ? data.daysObserved : data.heroTotal;
    final headline = copy.t('newHeroHeadline', {
      'n': '$confirmedCount',
    });
    final body = testing > 0
        ? copy.t('newHeroBody', {
            'ordinal': copy.ordinalPhrase(confirmedCount, testing),
          })
        : copy.t('newHeroBodyNoTesting');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          key: const Key('mapa-hero-copy'),
          // 原型正文 kicker 落在屏幕高度约 38%（参考稿 y=335/852），
          // 标题栏 sticky 占 50px，故内容起点 = 50 + 196 = 246 + 安全区。
          // 用屏幕高度比例定位，避免不同机型上正文压到弧光上。
          padding: EdgeInsets.fromLTRB(20, _heroTop(context), 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      copy.t('newHeroKicker', {'n': '$days'}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppFontFamilies.urbanist,
                  fontSize: 13,
                  color: Color(0x99F4F5F7),
                ),
              ),
            ),
            if (data.isPreliminary) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0x1FE8C07A),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  copy.t('preliminaryTag'),
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 0.6,
                    color: Color(0xFF8FD6AB),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Text(
          headline,
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 30,
            fontWeight: FontWeight.w300,
            height: 1.2,
            letterSpacing: -0.3,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          body,
          style: const TextStyle(
            fontSize: 14.5,
            height: 1.65,
            color: Color(0xB3F4F5F7),
          ),
        ),
        if (data.isPreliminary) ...[
          const SizedBox(height: 12),
          Text(
            copy.t('preliminaryNoteNoData'),
            style: const TextStyle(fontSize: 12.5, color: Color(0xFFE8C07A)),
          ),
        ],
          ],
        ),
        ),
      ],
    );
  }
}

// ── 2. Corpo e mente ────────────────────────────────────────────────────────

class _BodyMindSection extends StatelessWidget {
  const _BodyMindSection({required this.copy, required this.data});

  final MapaCopy copy;
  final MapaContent data;

  @override
  Widget build(BuildContext context) {
    final trend = _trend(data.mindBody);
    final headlineKey = switch (trend) {
      _Trend.overload => 'bodyMindOverload',
      _Trend.returning => 'bodyMindReturn',
      _ => 'bodyMindBalance',
    };
    final subKey = switch (trend) {
      _Trend.overload => 'bodyMindOverloadSub',
      _Trend.returning => 'bodyMindReturnSub',
      _ => 'bodyMindBalanceSub',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(icon: Icons.show_chart, label: copy.t('bodyMind')),
        const SizedBox(height: 14),
        Text(
          copy.t(headlineKey),
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 20,
            fontWeight: FontWeight.w300,
            height: 1.3,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          copy.t(subKey),
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.6,
            color: Color(0x99F4F5F7),
          ),
        ),
        const SizedBox(height: 18),
        _BodyMindChart(copy: copy, points: data.mindBody),
      ],
    );
  }

  static _Trend _trend(List<MapaMindBodyPoint> points) {
    final paired = points.where((p) => p.mind != null && p.body != null).toList();
    if (paired.length < 4) return _Trend.balanced;
    final first = paired.first;
    final last = paired.last;
    final mindDelta = last.mind! - first.mind!;
    final bodyDelta = last.body! - first.body!;
    if (mindDelta > 8 && bodyDelta < -8) return _Trend.overload;
    if (mindDelta < -8 && bodyDelta > 8) return _Trend.returning;
    return _Trend.balanced;
  }
}

enum _Trend { overload, returning, balanced }

class _BodyMindChart extends StatefulWidget {
  const _BodyMindChart({required this.copy, required this.points});

  final MapaCopy copy;
  final List<MapaMindBodyPoint> points;

  @override
  State<_BodyMindChart> createState() => _BodyMindChartState();
}

class _BodyMindChartState extends State<_BodyMindChart> {
  int _selected = 0;

  List<MapaMindBodyPoint> get _paired =>
      widget.points.where((p) => p.mind != null && p.body != null).toList();

  @override
  void initState() {
    super.initState();
    _selected = _paired.length - 1;
  }

  void _selectFromDx(double dx, double width) {
    final paired = _paired;
    if (paired.isEmpty || width <= 0) return;
    const inset = 20.0;
    final usable = (width - inset * 2).clamp(1.0, double.infinity);
    final index = ((dx - inset) / usable * (paired.length - 1)).round().clamp(
      0,
      paired.length - 1,
    );
    if (index != _selected) setState(() => _selected = index);
  }

  String _label(MapaMindBodyPoint point) {
    final copy = widget.copy;
    if (point.date == _paired.last.date) return copy.t('hoje');
    final parsed = DateTime.tryParse(point.date);
    if (parsed == null) return point.date;
    final locale = switch (copy.lang) {
      'pt' => 'pt_BR',
      'zh' => 'zh_CN',
      _ => 'en',
    };
    return DateFormat('EEE, d MMM', locale).format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.copy;
    final paired = _paired;
    final selected = paired.isEmpty
        ? null
        : paired[_selected.clamp(0, paired.length - 1)];
    final left = paired.isEmpty ? copy.t('chartDaysAgo', {'n': '14'}) : _label(paired.first);
    final right = copy.t('hoje');

    return Container(
      key: const Key('mapa-body-mind-chart'),
      decoration: BoxDecoration(
        color: const Color(0x08FFFFFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 300,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTapDown: (details) => _selectFromDx(
                      details.localPosition.dx,
                      MediaQuery.sizeOf(context).width - 40,
                    ),
                    onHorizontalDragUpdate: (details) => _selectFromDx(
                      details.localPosition.dx,
                      MediaQuery.sizeOf(context).width - 40,
                    ),
                    child: CustomPaint(
                      painter: _BodyMindPainter(paired: paired, selected: _selected),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                      copy.t('chartTop'),
                      style: const TextStyle(fontSize: 11, color: Color(0x8CF4F5F7)),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                      copy.t('chartBottom'),
                      style: const TextStyle(fontSize: 11, color: Color(0x8CF4F5F7)),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 138,
                  child: Text(
                    copy.t('chartLeft'),
                    style: const TextStyle(fontSize: 11, color: Color(0x8CF4F5F7)),
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 138,
                  child: Text(
                    copy.t('chartRight'),
                    style: const TextStyle(fontSize: 11, color: Color(0x8CF4F5F7)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selected == null ? copy.t('hoje') : _label(selected),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${copy.t('mindLabel')} ${selected?.mind?.round() ?? 0}',
                      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${copy.t('bodyLabel')} ${selected?.body?.round() ?? 0}',
                      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(left, style: const TextStyle(fontSize: 10.5, color: Color(0x66F4F5F7))),
                    const Spacer(),
                    Text(right, style: const TextStyle(fontSize: 10.5, color: Color(0x66F4F5F7))),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 18,
                  child: Row(
                    children: [
                      for (var i = 0; i < paired.length; i++)
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: 1,
                              height: i == _selected ? 16 : 9,
                              color: i == _selected
                                  ? AppColors.textPrimary
                                  : const Color(0x33FFFFFF),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.swap_horiz, size: 13, color: Color(0x66F4F5F7)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        copy.t('chartDrag'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10.5, color: Color(0x66F4F5F7)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyMindPainter extends CustomPainter {
  const _BodyMindPainter({required this.paired, required this.selected});

  final List<MapaMindBodyPoint> paired;
  final int selected;

  static const _x0 = 24.0;
  static const _top = 30.0;
  static const _bottom = 258.0;

  Offset _offset(MapaMindBodyPoint point, Size size) {
    final x1 = size.width - 24;
    return Offset(
      _x0 + (point.mind ?? 0) / 100 * (x1 - _x0),
      _top + (100 - (point.body ?? 0)) / 100 * (_bottom - _top),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = (_top + _bottom) / 2;

    final balance = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.55, -0.55),
        radius: 0.9,
        colors: [const Color(0x2E8FD6AB), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Offset.zero & size, balance);
    final overload = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.6, 0.6),
        radius: 0.85,
        colors: [const Color(0x26F1D98C), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Offset.zero & size, overload);

    final grid = Paint()..color = const Color(0x14FFFFFF)..strokeWidth = 1;
    for (final x in [centerX - 74, centerX - 37, centerX + 37, centerX + 74]) {
      canvas.drawLine(Offset(x, _top), Offset(x, _bottom), grid);
    }
    for (final y in [centerY - 57, centerY - 28, centerY + 28, centerY + 57]) {
      canvas.drawLine(Offset(_x0, y), Offset(size.width - 24, y), grid);
    }
    canvas.drawLine(
      Offset(centerX, _top),
      Offset(centerX, _bottom),
      Paint()..color = const Color(0x33FFFFFF)..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(_x0, centerY),
      Offset(size.width - 24, centerY),
      Paint()..color = const Color(0x33FFFFFF)..strokeWidth = 1,
    );

    if (paired.isEmpty) return;
    final offsets = paired.map((p) => _offset(p, size)).toList();
    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 0; i < offsets.length - 1; i++) {
      final current = offsets[i];
      final next = offsets[i + 1];
      final mid = Offset((current.dx + next.dx) / 2, (current.dy + next.dy) / 2);
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    path.lineTo(offsets.last.dx, offsets.last.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x33F4F5F7)
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xE6F4F5F7)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < offsets.length; i++) {
      final point = offsets[i];
      final isSelected = i == selected;
      if (isSelected) {
        canvas.drawCircle(
          point,
          18,
          Paint()..color = const Color(0x29F4F5F7)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawCircle(
          point,
          8,
          Paint()..color = const Color(0x33F4F5F7),
        );
      }
      canvas.drawCircle(
        point,
        isSelected ? 5 : 2.4 + i * 0.08,
        Paint()..color = Color.fromRGBO(
          244,
          245,
          247,
          isSelected ? 1 : (0.3 + i / offsets.length * 0.6).clamp(0.0, 1.0),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BodyMindPainter oldDelegate) =>
      oldDelegate.selected != selected || oldDelegate.paired != paired;
}

// ── 3. Suas descobertas ─────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.label, this.trailing});

  final IconData icon;
  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: AppColors.textSecondary),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 20,
            fontWeight: FontWeight.w300,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

class _DiscoveriesSection extends StatelessWidget {
  const _DiscoveriesSection({
    required this.copy,
    required this.data,
    required this.onOpenAll,
  });

  final MapaCopy copy;
  final MapaContent data;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) {
    // 原型主页双向条只放已确认、有真实效应值的发现；Em teste / neutral
    // 走下方小卡与「Ver todas」子页，不能塞进条形区（否则左栏全空）。
    final items = [...data.discoveries.where((d) => !d.isTesting && d.group != 'neutral')]
      ..sort((a, b) => b.strength.compareTo(a.strength));
    final maxStrength = items.fold<double>(
      0,
      (previous, item) => math.max(previous, item.strength),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          icon: Icons.insert_chart_outlined,
          label: copy.t('discoveriesV2'),
          trailing: GestureDetector(
            onTap: onOpenAll,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  copy.t('verTodas'),
                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                const Icon(Icons.chevron_right, size: 14, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          copy.t('discoveriesSub'),
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            color: Color(0x99F4F5F7),
          ),
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Text(
              copy.t('discoveriesEmpty'),
              style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0x99F4F5F7)),
            ),
          )
        else ...[
          // 原型 `.dv { margin:18px 20px 0 }` + `.dv-h{margin-bottom:8px}`：
          // 标签行与发现行共用同一条 50/50 栅格，中线两侧对称。
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                copy.t('labelPesa'),
                style: const TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.54,
                  color: Color(0xFFF1D98C),
                ),
              ),
              Text(
                copy.t('labelAjuda'),
                style: const TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.54,
                  color: Color(0xFF8FD6AB),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in items)
            _DiscoveryBar(
              key: Key('mapa-bar-${item.id}'),
              item: item,
              copy: copy,
              maxStrength: maxStrength,
            ),
        ],
      ],
    );
  }
}

class _DiscoveryBar extends StatelessWidget {
  const _DiscoveryBar({
    super.key,
    required this.item,
    required this.copy,
    required this.maxStrength,
  });

  final MapaDiscoveryCard item;
  final MapaCopy copy;
  final double maxStrength;

  Color get _color => item.isHelpful
      ? const Color(0xFF8FD6AB)
      : const Color(0xFFE8C07A);

  String get _status {
    final strength = item.strength;
    if (item.isTesting) return copy.t('statusTesting');
    if (item.group == 'neutral') return copy.t('statusNeutral');
    if (!item.isHelpful) {
      if (strength >= 0.8) return copy.t('statusWeighVery');
      if (strength <= 0.35) return copy.t('statusWeighLittle');
      return copy.t('statusWeigh');
    }
    return strength >= 0.8 ? copy.t('statusHelpVery') : copy.t('labelAjuda');
  }

  /// 原型每条见的宽度是 strength×100px（96/86/60/26），从中心轴向外延伸。
  /// 去掉了旧的 FittedBox：它会把整行缩放，窄屏上把条形和数值一起压扁，
  /// 这正是真机上「左侧没有内容」的根因。
  Widget _bar() {
    final width = (item.strength * 100).round().clamp(0, 200).toDouble();
    return Container(
      width: width,
      height: 6,
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  /// `.dv-v`：数值 13px + `<small>` 11px；帮助项是 `7 em 10`，
  /// 负担项是 `−28 min`。原型里单位都是紧贴数值的小字。
  Widget _value() {
    final isHelp = item.isHelpful;
    final main = isHelp && item.value.isEmpty ? '${item.score}' : item.value;
    final small = isHelp ? copy.t('barOutOf', {'n': '${item.total}'}) : item.unit;
    if (main.isEmpty && small.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (main.isNotEmpty)
          Flexible(
            child: Text(
              main,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w300,
                color: Color(0xB8F4F5F7),
              ),
            ),
          ),
        if (small.isNotEmpty) ...[
          const SizedBox(width: 2),
          Flexible(
            child: Text(
              small,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Color(0x8CF4F5F7)),
            ),
          ),
        ],
      ],
    );
  }

  /// `.dv-tx`：标题 15px / 状态 11px 大字距 / 说明 13px。
  /// 帮助项文字靠中线右对齐（`.dv-tx.e`），负担项文字背离中线左对齐。
  Widget _text() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: item.isHelpful
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        item.title,
        textAlign: item.isHelpful ? TextAlign.right : TextAlign.left,
        style: const TextStyle(fontSize: 15, height: 20 / 15, color: AppColors.textPrimary),
      ),
      const SizedBox(height: 5),
      Text(
        _status,
        textAlign: item.isHelpful ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1.54,
          color: _color,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        copy.t(item.metricKey.isEmpty ? 'metricRecovery' : item.metricKey),
        textAlign: item.isHelpful ? TextAlign.right : TextAlign.left,
        style: const TextStyle(fontSize: 13, height: 17 / 13, color: Color(0x8CF4F5F7)),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    // `.dv-r{min-height:76px}`：原型是「最小高度」，大字号时可继续增高。
    constraints: const BoxConstraints(minHeight: 76),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // `.dv-c{margin:0 14px}`：条形列与文字列各留 14px，中线两侧对称。
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: item.isHelpful
                ? _text()
                : Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      _value(),
                      const SizedBox(width: 8),
                      // 大字号窄屏时条形可收缩，数值不被压缩。
                      Flexible(
                        fit: FlexFit.loose,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _bar(),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        // `.dv-r::after`：直径 7px、1px 半透明白环的实心圆点，不是竖线。
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF151B20),
            border: Border.all(color: const Color(0x66FFFFFF), width: 1),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: item.isHelpful
                ? Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Flexible(
                        fit: FlexFit.loose,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _bar(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(child: _value()),
                    ],
                  )
                : _text(),
          ),
        ),
      ],
    ),
  );
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({
    required this.copy,
    required this.data,
    required this.onOpenAll,
  });

  final MapaCopy copy;
  final MapaContent data;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) {
    final best = data.discoveries
        .where((item) => item.group == 'help')
        .fold<MapaDiscoveryCard?>(null, (current, item) =>
            current == null || item.strength > current.strength ? item : current);
    final testing = data.discoveries
        .where((item) => item.isTesting)
        .fold<MapaDiscoveryCard?>(null, (current, item) =>
            current == null || item.total > current.total ? item : current);

    Widget card({
      required String label,
      required IconData icon,
      required String value,
      required String unit,
      required String status,
      required String note,
      required Color statusColor,
    }) {
      return Expanded(
        child: Material(
          color: const Color(0x09FFFFFF),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onOpenAll,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 15, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 13, color: AppColors.textMuted),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: value,
                          style: const TextStyle(
                            fontFamily: AppFontFamilies.urbanist,
                            fontSize: 30,
                            fontWeight: FontWeight.w300,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (unit.isNotEmpty)
                          TextSpan(
                            text: ' $unit',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    status,
                    style: TextStyle(fontSize: 12, color: statusColor),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: Color(0x99F4F5F7)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        card(
          label: copy.t('biggestDiscovery'),
          icon: Icons.nightlight_round,
          value: best == null ? '—' : '${best.score}',
          unit: best == null ? '' : copy.t('scoreOut'),
          status: copy.t('statusHelpVery'),
          note: best == null
              ? ''
              : data.heroTime.isNotEmpty
              ? copy.t('byBedtime', {'time': data.heroTime})
              : best.title,
          statusColor: const Color(0xFF8FD6AB),
        ),
        const SizedBox(width: 12),
        card(
          label: copy.t('statusTesting'),
          icon: Icons.local_cafe_outlined,
          value: testing == null ? '—' : '${testing.matching}',
          unit: testing == null ? '' : 'de ${testing.total} dias',
          status: testing == null
              ? copy.t('statusTesting')
              : copy.t('missingDays', {'n': '${testing.remaining}'}),
          note: testing?.title ?? '',
          statusColor: const Color(0xFFE8C07A),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.copy,
    required this.data,
    required this.reminderSet,
    required this.onReminder,
    required this.onOpenAll,
  });

  final MapaCopy copy;
  final MapaContent data;
  final bool reminderSet;
  final VoidCallback onReminder;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _PillButton(
          label: copy.t('verTodas'),
          primary: false,
          onPressed: onOpenAll,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _PillButton(
          label: reminderSet
              ? copy.t('reminderSet', {'time': data.reminderTime})
              : data.reminderTime.isEmpty
              ? copy.t('remindGeneric')
              : copy.t('remind', {'time': data.reminderTime}),
          primary: true,
          onPressed: onReminder,
        ),
      ),
    ],
  );
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.primary,
    required this.onPressed,
  });

  final String label;
  final bool primary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: primary ? const Color(0xFFF4F5F7) : const Color(0x0DFFFFFF),
    borderRadius: AppRadii.pillBorder,
    child: InkWell(
      key: Key(primary ? 'mapa-reminder' : 'mapa-see-all'),
      onTap: onPressed,
      borderRadius: AppRadii.pillBorder,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: primary
            ? null
            : BoxDecoration(
                borderRadius: AppRadii.pillBorder,
                border: Border.all(color: const Color(0x26FFFFFF)),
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
  );
}

// ── Como funciona ───────────────────────────────────────────────────────────

class _HowItWorksSheet extends StatelessWidget {
  const _HowItWorksSheet({required this.copy});

  final MapaCopy copy;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: 0.92,
    child: Container(
      decoration: const BoxDecoration(
        color: Color(0xFF151A20),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 20),
                  color: AppColors.textSecondary,
                ),
                Expanded(
                  child: Text(
                    copy.t('comoFunciona'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
              children: [
                Text(
                  copy.t('discoveriesV2'),
                  style: const TextStyle(fontSize: 12, letterSpacing: 1.4, color: Color(0xFF8FD6AB)),
                ),
                const SizedBox(height: 8),
                Text(
                  copy.t('howHero'),
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.urbanist,
                    fontSize: 25,
                    fontWeight: FontWeight.w300,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  copy.t('howIntro'),
                  style: const TextStyle(fontSize: 14, height: 1.6, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                Text(
                  copy.t('in3Steps'),
                  style: const TextStyle(fontSize: 12, letterSpacing: 1.3, color: AppColors.textMuted),
                ),
                const SizedBox(height: 14),
                _Step(icon: Icons.fitness_center, title: copy.t('step1Title'), body: copy.t('step1Body')),
                _Step(icon: Icons.edit_note, title: copy.t('step2Title'), body: copy.t('step2Body')),
                _Step(icon: Icons.blender, title: copy.t('step3Title'), body: copy.t('step3Body')),
                const SizedBox(height: 20),
                Text(
                  copy.t('fromTestToCertainty'),
                  style: const TextStyle(fontSize: 12, letterSpacing: 1.3, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                _StateCard(color: const Color(0xFFE8C07A), title: copy.t('testingCard'), body: copy.t('testingCardBody'), progress: 5),
                const SizedBox(height: 10),
                _StateCard(color: const Color(0xFF8FD6AB), title: copy.t('confirmedCard'), body: copy.t('confirmedCardBody'), progress: 10),
                const SizedBox(height: 20),
                Text(
                  copy.t('howToReadBars'),
                  style: const TextStyle(fontSize: 12, letterSpacing: 1.3, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                Text(copy.t('barRight'), style: const TextStyle(fontSize: 13.5, color: Color(0xFF8FD6AB))),
                const SizedBox(height: 6),
                Text(copy.t('barLeft'), style: const TextStyle(fontSize: 13.5, color: Color(0xFFE8C07A))),
                const SizedBox(height: 6),
                Text(copy.t('barSize'), style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary)),
                const SizedBox(height: 30),
                Text(
                  copy.t('moreYouLog'),
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.urbanist,
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  copy.t('lessThanMinute'),
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: _PillButton(
                  label: copy.t('abrirDiario'),
                  primary: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const DiaryPage(openRecord: true),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: Color(0x14FFFFFF),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 17, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: const TextStyle(fontSize: 13.5, height: 1.55, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.color,
    required this.title,
    required this.body,
    required this.progress,
  });

  final Color color;
  final String title;
  final String body;
  final int progress;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0x08FFFFFF),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0x14FFFFFF)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(fontSize: 12, letterSpacing: 1, color: color)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 10; i++)
              Expanded(
                child: Container(
                  height: 4,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: i < progress ? color : const Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(body, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      ],
    ),
  );
}

// ── Suas descobertas · 子页 ─────────────────────────────────────────────────

class _DiscoveriesPage extends StatefulWidget {
  const _DiscoveriesPage({
    required this.copy,
    required this.data,
    required this.reminderSet,
    required this.onReminder,
  });

  final MapaCopy copy;
  final MapaContent data;
  final bool reminderSet;
  final VoidCallback onReminder;

  @override
  State<_DiscoveriesPage> createState() => _DiscoveriesPageState();
}

class _DiscoveriesPageState extends State<_DiscoveriesPage> {
  String _filter = 'todas';

  @override
  Widget build(BuildContext context) {
    final copy = widget.copy;
    final data = widget.data;
    final confirmed = data.discoveries
        .where((item) => item.group == 'help' || item.group == 'weigh')
        .length;
    final testing = data.discoveries.where((item) => item.isTesting).length;
    final days = data.daysObserved > 0 ? data.daysObserved : data.heroTotal;
    final media = MediaQuery.of(context);
    final topInset = media.padding.top < 50 ? 20.0 : media.padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFF111519),
      body: Stack(
        children: [
          SingleChildScrollView(
            key: const ValueKey('mapa-discoveries-scroll'),
            padding: EdgeInsets.fromLTRB(20, topInset + 56, 20, media.padding.bottom + 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  copy.t('allDiscoveriesTitle'),
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.urbanist,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    height: 1.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  copy.t('allDiscoveriesSub', {
                    'n': '$confirmed',
                    'm': '$testing',
                    'd': '$days',
                  }),
                  style: const TextStyle(fontSize: 13.5, height: 1.5, color: Color(0x99F4F5F7)),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    for (final entry in <(String, String)>[
                      ('todas', 'chipTodas'),
                      ('help', 'chipAjudam'),
                      ('weigh', 'chipPesam'),
                      ('testing', 'chipEmTeste'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: Key('mapa-filter-${entry.$1}'),
                          label: Text(copy.t(entry.$2)),
                          selected: _filter == entry.$1,
                          onSelected: (_) => setState(() => _filter = entry.$1),
                          selectedColor: const Color(0xFFF4F5F7),
                          backgroundColor: const Color(0x0DFFFFFF),
                          side: BorderSide(
                            color: _filter == entry.$1
                                ? Colors.transparent
                                : const Color(0x33FFFFFF),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            color: _filter == entry.$1
                                ? const Color(0xFF121418)
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                for (final group in const ['help', 'weigh', 'testing', 'neutral'])
                  _DiscoveryGroup(
                    copy: copy,
                    group: group,
                    items: _filter == 'todas' || group == _filter
                        ? _itemsForGroup(group)
                        : const <MapaDiscoveryCard>[],
                    onOpen: (item) => _openDetail(context, copy, data, item),
                  ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: topInset + 56,
              padding: EdgeInsets.only(top: topInset),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    copy.t('discoveriesV2'),
                    style: const TextStyle(fontSize: 17, color: AppColors.textPrimary),
                  ),
                  Positioned(
                    left: 8,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<MapaDiscoveryCard> _itemsForGroup(String group) => _itemsForGroupSorted(group);

  List<MapaDiscoveryCard> _itemsForGroupSorted(String group) {
    final items = dataItems.where((item) => item.group == group).toList()
      ..sort((a, b) => b.strength.compareTo(a.strength));
    return items;
  }

  List<MapaDiscoveryCard> get dataItems => widget.data.discoveries;

  void _openDetail(
    BuildContext context,
    MapaCopy copy,
    MapaContent data,
    MapaDiscoveryCard item,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151A20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _DiscoverySheet(
        copy: copy,
        item: item,
        reminderTime: data.reminderTime,
        onReminder: widget.onReminder,
      ),
    );
  }
}

class _DiscoveryGroup extends StatelessWidget {
  const _DiscoveryGroup({
    required this.copy,
    required this.group,
    required this.items,
    required this.onOpen,
  });

  final MapaCopy copy;
  final String group;
  final List<MapaDiscoveryCard> items;
  final ValueChanged<MapaDiscoveryCard> onOpen;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final titleKey = switch (group) {
      'help' => 'groupHelp',
      'weigh' => 'groupWeigh',
      'testing' => 'groupTesting',
      _ => 'groupNeutral',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy.t(titleKey),
            style: const TextStyle(fontSize: 11.5, letterSpacing: 1.2, color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          for (final item in items)
            _DiscoveryRow(item: item, copy: copy, onOpen: () => onOpen(item)),
        ],
      ),
    );
  }
}

class _DiscoveryRow extends StatelessWidget {
  const _DiscoveryRow({
    required this.item,
    required this.copy,
    required this.onOpen,
  });

  final MapaDiscoveryCard item;
  final MapaCopy copy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final color = item.isHelpful
        ? const Color(0xFF8FD6AB)
        : const Color(0xFFE8C07A);
    String status;
    if (item.isTesting) {
      status = copy.t('statusTesting');
    } else if (item.group == 'neutral') {
      status = copy.t('statusNeutral');
    } else if (item.strength >= 0.8) {
      status = item.isHelpful ? copy.t('statusHelpVery') : copy.t('statusWeighVery');
    } else if (item.strength <= 0.35) {
      status = copy.t('statusWeighLittle');
    } else {
      status = copy.t('statusWeigh');
    }
    final dashes = (item.strength * 3).round().clamp(1, 3);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('mapa-discovery-${item.id}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              Icon(_iconFor(item.icon), size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(status, style: TextStyle(fontSize: 12, color: color)),
                        const SizedBox(width: 6),
                        for (var i = 0; i < 3; i++)
                          Container(
                            width: 12,
                            height: 3,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              color: i < dashes ? color : const Color(0x2AFFFFFF),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitle(copy, item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0x8CF4F5F7)),
                    ),
                    if (item.isTesting) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (var i = 0; i < 12; i++)
                            Container(
                              width: 9,
                              height: 3,
                              margin: const EdgeInsets.only(right: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                color: i < item.matching
                                    ? const Color(0xFFE8C07A)
                                    : const Color(0x2AFFFFFF),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        copy.t('testingDay', {
                          'a': '${item.matching}',
                          'b': '${item.total}',
                          'n': '${item.remaining}',
                        }),
                        style: const TextStyle(fontSize: 11.5, color: Color(0x8CF4F5F7)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (item.value.isNotEmpty)
                    Text(
                      item.value,
                      style: const TextStyle(
                        fontFamily: AppFontFamilies.urbanist,
                        fontSize: 17,
                        fontWeight: FontWeight.w300,
                        color: AppColors.textPrimary,
                      ),
                    )
                  else if (item.group != 'neutral')
                    Text(
                      '${item.score} ${copy.t('scoreOut')}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                    ),
                  if (item.unit.isNotEmpty)
                    Text(
                      item.unit,
                      style: const TextStyle(fontSize: 11, color: Color(0x8CF4F5F7)),
                    ),
                ],
              ),
              const Icon(Icons.chevron_right, size: 16, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  static String _subtitle(MapaCopy copy, MapaDiscoveryCard item) {
    final parts = <String>[
      copy.t(item.metricKey.isEmpty ? 'metricRecovery' : item.metricKey),
      if (item.since.isNotEmpty) copy.t('sinceShort', {'d': item.since}),
    ];
    if (item.isTesting) {
      parts.add(copy.t('testingDay', {
        'a': '${item.matching}',
        'b': '${item.total}',
        'n': '${item.remaining}',
      }));
    }
    return parts.join(' · ');
  }

  static IconData _iconFor(String key) => switch (key) {
    'lua' => Icons.nightlight_round,
    'cafe' => Icons.local_cafe_outlined,
    'taca' => Icons.wine_bar,
    'ciclo' => Icons.female,
    'pes' => Icons.fitness_center,
    'relo' => Icons.schedule,
    _ => Icons.auto_awesome,
  };
}

class _DiscoverySheet extends StatelessWidget {
  const _DiscoverySheet({
    required this.copy,
    required this.item,
    required this.reminderTime,
    required this.onReminder,
  });

  final MapaCopy copy;
  final MapaDiscoveryCard item;
  final String reminderTime;
  final VoidCallback onReminder;

  @override
  Widget build(BuildContext context) {
    final color = item.isHelpful
        ? const Color(0xFF8FD6AB)
        : const Color(0xFFE8C07A);
    final status = item.isTesting
        ? copy.t('statusTesting')
        : item.group == 'neutral'
        ? copy.t('statusNeutral')
        : item.isHelpful
        ? copy.t('statusHelpVery')
        : copy.t('statusWeigh');
    final metric = copy.t(item.metricKey.isEmpty ? 'metricRecovery' : item.metricKey);
    final unmatched = (item.total - item.matching).clamp(0, 9999);
    final buttonLabel = reminderTime.isNotEmpty
        ? copy.t('detailReminder', {'time': reminderTime})
        : copy.t('abrirDiario');

    return FractionallySizedBox(
      heightFactor: 0.86,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF151A20),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                children: [
                  Text(status, style: TextStyle(fontSize: 12, letterSpacing: 1.2, color: color)),
                  const SizedBox(height: 10),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontFamily: AppFontFamilies.urbanist,
                      fontSize: 26,
                      fontWeight: FontWeight.w300,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    copy.t('detailNoDifferenceCompare', {
                      'a': '${item.matching}',
                      'b': '${item.total}',
                    }),
                    style: const TextStyle(fontSize: 14, height: 1.6, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    copy.t('detailGoodBad'),
                    style: const TextStyle(fontSize: 12, letterSpacing: 1, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  _EvidenceBar(label: item.title, value: item.matching, color: const Color(0xFF8FD6AB)),
                  _EvidenceBar(
                    label: copy.t('detailBad'),
                    value: unmatched,
                    color: const Color(0x2AFFFFFF),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    copy.t('detailPartial', {
                      'a': '${item.matching}',
                      'b': '${item.total}',
                    }),
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    copy.t('detailWhatToDo'),
                    style: const TextStyle(fontSize: 12, letterSpacing: 1, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  if (item.helpText.isNotEmpty)
                    _Advice(text: item.helpText, detail: metric),
                  _Advice(
                    text: copy.t('moreYouLog'),
                    detail: copy.t('lessThanMinute'),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    item.since.isEmpty
                        ? copy.t('testingCard')
                        : item.isTesting
                        ? copy.t('testingCard')
                        : copy.t('confirmedCard'),
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(22, 8, 22, 14 + MediaQuery.of(context).padding.bottom),
              child: Row(
                children: [
                  Expanded(
                    child: _PillButton(
                      label: copy.t('verTodas'),
                      primary: false,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PillButton(
                      label: buttonLabel,
                      primary: true,
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (reminderTime.isEmpty) {
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const DiaryPage(openRecord: true),
                            ),
                          );
                        } else {
                          onReminder();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EvidenceBar extends StatelessWidget {
  const _EvidenceBar({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ),
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < 10; i++)
                Expanded(
                  child: Container(
                    height: 6,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i < value ? color : const Color(0x1FFFFFFF),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text('$value/10', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    ),
  );
}

class _Advice extends StatelessWidget {
  const _Advice({required this.text, required this.detail});

  final String text;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.lightbulb_outline, size: 18, color: Color(0xFFE8C07A)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ],
    ),
  );
}

// ── 健康面板入口卡 ───────────────────────────────────────────────────────────

class MapaEntryCard extends StatefulWidget {
  const MapaEntryCard({super.key, this.content, this.useDemoData = false});

  final MapaContent? content;
  final bool useDemoData;

  @override
  State<MapaEntryCard> createState() => _MapaEntryCardState();
}

class _MapaEntryCardState extends State<MapaEntryCard> {
  MapaContent? _remote;
  AtlasRepository? _repository;
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    membershipRevision.addListener(_onMembershipChanged);
  }

  @override
  void dispose() {
    membershipRevision.removeListener(_onMembershipChanged);
    super.dispose();
  }

  void _onMembershipChanged() {
    final repository = _repository;
    if (!mounted || widget.content != null || widget.useDemoData) return;
    if (repository == null) return;
    unawaited(_fetch(repository));
  }

  Future<void> _fetch(AtlasRepository repository) async {
    try {
      final overview = await repository.fetchMapaOverview();
      if (mounted) {
        setState(() => _remote = MapaContent.fromOverview(overview));
      }
    } catch (_) {
      // 入口卡保留上一帧内容，下次进入页面时再读。
    }
  }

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
    _repository = repository;
    unawaited(_fetch(repository));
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
                    const Icon(Icons.chevron_right, size: 16, color: AppColors.textDim),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  copy.t('panelSubtitle'),
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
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
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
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
