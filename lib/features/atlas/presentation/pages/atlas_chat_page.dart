import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../core/localization/speech_recognition_locale.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/atlas_chat_controller.dart';
import '../../application/atlas_greeting_store.dart';
import '../../application/atlas_scope.dart';
import '../../data/atlas_attachment_picker.dart';
import '../../data/atlas_repository.dart';
import '../../data/models/attachment.dart';
import '../../data/models/conversation.dart';
import 'atlas_conversations_sheet.dart';
import 'atlas_memory_page.dart';
import 'system_gesture_zone.dart';

/// ATLAS 对话浮层 —— 按 BYND UI 源码复刻（src/screens/Assistente.jsx +
/// src/styles/atlas-caixa.css 的 folha 模式）：
///
/// * 底部 Tab 的 Atlas 不切页，而是从底部滑出一张浮层卡片
///   （`.page.chat.folha`）：顶部与安全区之间留 34px 间距、圆角 28、
///   底后景被 `.atlas-embaca` 毛玻璃遮罩盖住（含首页 tabbar）；
/// * 头部：X 关闭（左）/ Atlas（中）/ Memória 记事本图标（右），可下滑关闭；
/// * 背景 `.page.chat`：linear-gradient(#222C38 → #1A2029 → #121418)；
/// * AI 回复无卡片（正文 #F4F5F7 92%、15.5 行高 1.6），流式末尾蓝点光标；
/// * 用户气泡 `.bubble-me`：#2B2E33、圆角 16/16/5/16；
/// * 建议条 `.at-sug`：玻璃胶囊，流式中淡出、完成后浮现；
/// * 输入区 `.gx-caixa`：圆角 26、两团蓝光叠深底；动作钮 `.gx-acao`：
///   白圆 38 —— 空文案=麦克风、有文案=上箭头、流式=停止方块；
/// * 反应 `.reac`：复制/赞/踩，灰 45%，选中变白。
/// Opens Atlas in the authenticated app shell instead of a transparent route.
/// That keeps the source page and its blur in one composited widget tree.
class AtlasOverlayScope extends InheritedWidget {
  const AtlasOverlayScope({
    required this.open,
    this.openQuestion,
    this.openPage,
    required super.child,
    super.key,
  });

  final ValueChanged<String> open;
  final void Function(
    String origin,
    String key, {
    String? question,
    String? statDate,
  })?
  openPage;
  final void Function(String origin, String question, {String? statDate})?
  openQuestion;

  static bool ask(
    BuildContext context,
    String question, {
    String? statDate,
    String origin = 'home',
    String? pageKey,
  }) {
    final scope = context.getInheritedWidgetOfExactType<AtlasOverlayScope>();
    if (scope?.openPage != null) {
      scope!.openPage!(
        origin,
        pageKey ?? origin,
        question: question,
        statDate: statDate,
      );
      return true;
    }
    if (scope?.openQuestion == null) return false;
    scope!.openQuestion!(origin, question, statDate: statDate);
    return true;
  }

  static void show(
    BuildContext context, {
    String origin = 'home',
    String? pageKey,
  }) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AtlasOverlayScope>();
    if (scope == null) {
      throw StateError('AtlasOverlayScope not found above this context.');
    }
    if (scope.openPage != null) {
      scope.openPage!(origin, pageKey ?? origin);
    } else {
      scope.open(origin);
    }
  }

  @override
  bool updateShouldNotify(AtlasOverlayScope oldWidget) => false;
}

/// 客户源码里的定稿色值（atlas-caixa.css），集中放这里避免散落的魔法数。
class _AtlasCss {
  /// Android 上禁用 BackdropFilter：Impeller Vulkan（Flutter 3.47 已无法
  /// 通过 manifest opt-out）对「透明路由跨层背景采样」有黑帧 bug——真机
  /// (2510DRK44C / Android 16 / Adreno Vulkan) 实测全屏与露出条两种范围
  /// 均复现黑屏（应用仍在前台、无异常）。iOS/macOS/web 保留真毛玻璃。
  static final bool canBlur = kIsWeb || !Platform.isAndroid;

  // Slightly denser than the 10/11 source glass so content keeps enough
  // contrast while the parent page's color can still tint Atlas.
  static const glassSurface = Color(0xCC14181E);
  static const text = Color(0xF2F4F5F7); // rgba(244,245,247,.92)
  static const textFull = Color(0xFFF4F5F7);
  static const textDim = Color(0x73F4F5F7); // rgba(244,245,247,.45)
  static const bubbleMe = Color(0xFF2B2E33);
  static const whiteLine = Color(0x14FFFFFF); // rgba(255,255,255,.08)
  static const chipBg = Color(0x8C282C34); // rgba(40,44,52,.55)
  static const inputBase = Color(0x8C1C1F24); // rgba(28,31,36,.55)
  static const inputGlow = Color(0x00000000);
  static const cursorBlue = Color(0xFF8FBCF0);
  static const handle = Color(0x47FFFFFF); // rgba(255,255,255,.28)
}

class _AtlasGlassSurface extends StatelessWidget {
  const _AtlasGlassSurface({required this.blur, required this.child});

  final bool blur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final surface = ColoredBox(
      color: _AtlasCss.glassSurface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          const IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0x1AFFFFFF))),
                ),
                child: SizedBox(width: double.infinity, height: 1),
              ),
            ),
          ),
        ],
      ),
    );

    if (!blur) return surface;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: surface,
    );
  }
}

class AtlasChatPage extends StatefulWidget {
  const AtlasChatPage({
    this.origin = 'home',
    this.sessionKey,
    this.initialQuestion,
    this.initialStatDate,
    this.onClose,
    this.onBackgroundBlurChanged,
    this.pickAttachment = pickAtlasAttachment,
    super.key,
  });

  /// 打开来源：决定开场白按哪个页面的上下文生成。
  final String origin;
  final String? sessionKey;
  final String? initialQuestion;
  final String? initialStatDate;
  final VoidCallback? onClose;
  final ValueChanged<double>? onBackgroundBlurChanged;
  final Future<AtlasDraftAttachment?> Function(AtlasAttachmentSource)
  pickAttachment;

  @override
  State<AtlasChatPage> createState() => _AtlasChatPageState();
}

class _AtlasChatPageState extends State<AtlasChatPage> {
  late final AtlasChatController _controller;
  late final AtlasRepository _repository;
  bool _controllerReady = false;
  bool _ownsController = true;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _speech = SpeechToText();
  bool _pickingAttachment = false;
  AtlasDraftAttachment? _attachment;
  int _speechSession = 0;
  Completer<void>? _voiceDone;
  bool _closing = false;
  bool _atBottom = true;
  bool _listAtTop = true;

  /// 「继续上次对话」入口的数据源：打开浮层时拉一次会话列表，
  /// 取最近更新的一段；没有历史时该入口不渲染。
  Future<List<AtlasConversation>>? _recentConversations;

  /// Memória 子层是否展开（记事本图标切换；‹/下滑收回）。
  bool _memoryOpen = false;

  /// Conversas anteriores uses the same in-place sub-screen treatment as
  /// Memória, rather than creating a second half-height modal route.
  bool _conversationsOpen = false;

  // ── 整卡跟手下滑关闭（源码 useFolha：头部或列表在顶部时可拖）──────
  double _dragDy = 0;
  bool _dragging = false;
  bool _dragArmed = false;
  double _velocity = 0;
  Duration? _lastMoveAt;
  double? _lastMoveDy;

  double get _backgroundBlurFactor => (1 - _dragDy / 300).clamp(0.0, 1.0);

  void _updateBackgroundBlur() =>
      widget.onBackgroundBlurChanged?.call(_backgroundBlurFactor);

  void _onSheetPointerDown(PointerDownEvent event) {
    _dragDy = 0;
    _dragging = false;
    _velocity = 0;
    _lastMoveAt = null;
    _lastMoveDy = null;
    // 系统手势区（左右边缘/底部）内不起手：同一次滑动会被系统判定为
    // 返回/回桌面，卡片刚关掉应用就被退到后台（黑屏之谜的真相）。
    final inGestureZone = pointerStartsInSystemGestureZone(event, context);
    // 从头部（含把手）按下即可拖；列表区域只有在顶部才可拖
    _dragArmed =
        !_memoryOpen && !_conversationsOpen && !inGestureZone && _listAtTop;
  }

  void _onSheetPointerMove(PointerMoveEvent event) {
    if (_memoryOpen || _conversationsOpen || !_dragArmed) return;
    final delta = event.delta.dy;
    if (delta <= 0 && _dragDy <= 0) return;
    final dt = _lastMoveAt == null
        ? null
        : (event.timeStamp - _lastMoveAt!).inMicroseconds / 1e6;
    if (dt != null && dt > 0 && _lastMoveDy != null) {
      _velocity = (delta - _lastMoveDy!) / dt;
    }
    _lastMoveAt = event.timeStamp;
    _lastMoveDy = delta;
    if (delta > 0 || _dragDy > 0) {
      setState(() {
        _dragging = true;
        _dragDy = (_dragDy + delta).clamp(0.0, double.infinity);
      });
      _updateBackgroundBlur();
    }
  }

  /// Memória 子层的拖拽量上移：宿主平移整张卡（含子层），滑动过程中
  /// 露出的就是上一页背景（暗纱随 _veilFade 渐隐）。
  void _memoryDragMove(double dy) {
    setState(() {
      _dragging = true;
      _dragDy = dy.clamp(0.0, double.infinity);
    });
    _updateBackgroundBlur();
  }

  /// Memória 子层松手结算：关闭=整卡滑出；否则整卡弹回原位。
  void _memoryDragEnd(bool close) {
    if (close) {
      _closeSheet();
    } else {
      setState(() {
        _dragging = false;
        _dragDy = 0;
      });
      _updateBackgroundBlur();
    }
  }

  /// 整卡下滑关闭：卡片先滑出屏幕（跟手动画的延续），再关路由（路由
  /// 自身的下滑退场动画此刻作用在已离屏的卡片上，不可见，不会双重动画）。
  /// 主卡片的下滑与 Memória 子层的下滑关闭共用。
  ///
  /// 注意不要动 _memoryOpen：从 Memória 下滑时若把它置回 false，子层会
  /// 往右滑走、露出对话页——用户要的是整张卡片（带着 Memória）直接
  /// 下滑、露出上一页背景。pop 本身会丢弃一切状态，无需复位。
  void _closeSheet() {
    if (_closing) return;
    _closing = true;
    unawaited(_stopVoice(cancel: true));
    setState(() {
      _dragging = false;
      _dragDy = 1400;
    });
    _updateBackgroundBlur();
    Future.delayed(const Duration(milliseconds: 240), () {
      if (!mounted) return;
      if (widget.onClose != null) {
        widget.onClose!();
      } else {
        Navigator.of(context).pop();
      }
    });
  }

  void _onSheetPointerUp() {
    if (_memoryOpen || _conversationsOpen || !_dragging) return;
    // 阈值故意调低（源码 useFolha 更宽松）：滑动起手若落在屏幕底部系统
    // 手势条（约 27 逻辑 px）会被 MIUI 整个吃掉、卡片纹丝不动，用户会
    // 反复重试并触发「上滑清理」杀进程（黑屏真因，logcat 五次实锤），
    // 因此让第一次有效滑动尽量容易成功。
    final close = _dragDy > 110 || _velocity > 700;
    if (close) {
      _closeSheet();
    } else {
      setState(() {
        _dragging = false;
        _dragDy = 0;
      });
      _updateBackgroundBlur();
    }
  }

  bool _voiceTyping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 取 InheritedWidget 只能在这里，不能在 initState：那时祖先还没挂稳。
    // AtlasScope.repository 由 auth_gate 创建、应用生命周期内不变，这里只取一次。
    if (!_controllerReady) {
      _repository = AtlasScope.of(context);
      final sessions = AtlasScope.sessionsOf(context);
      _ownsController = sessions == null;
      _controller =
          sessions?.forPage(
            widget.sessionKey ?? widget.origin,
            origin: widget.origin,
          ) ??
          AtlasChatController(_repository, origin: widget.origin);
      _controllerReady = true;
      _controller.addListener(_onChatChanged);
      if (_controller.messages.isNotEmpty) _jumpToBottom(smooth: false);
      final question = widget.initialQuestion;
      if (question != null && question.trim().isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _sendText(question, statDate: widget.initialStatDate);
        });
      }
      // 「继续上次对话」：打开浮层时取一次最近会话（轻量 GET，失败静默）。
      _recentConversations = _controller.loadHistory().catchError((_) {
        return const <AtlasConversation>[];
      });
      // 开场白已在宿主页面预取（AtlasGreetingStore）；万一还没就绪，这里
      // 兜底触发一次 prepare。
      AtlasGreetingStore.instance.prepare(
        widget.origin,
        AtlasScope.of(context),
      );
    }
  }

  @override
  void dispose() {
    _closing = true;
    unawaited(_stopVoice(cancel: true));
    if (_controllerReady) {
      _controller.removeListener(_onChatChanged);
      if (_ownsController) _controller.dispose();
    }
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChatChanged() {
    if (_atBottom) _jumpToBottom(smooth: !_controller.isStreaming);
  }

  void _jumpToBottom({bool smooth = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (!smooth) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: Duration(milliseconds: smooth ? 180 : 60),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    if (_closing ||
        _controller.isStreaming ||
        _controller.loadingHistory ||
        _pickingAttachment ||
        _voiceTyping) {
      return;
    }
    final text = _input.text;
    final file = _attachment;
    if (text.trim().isEmpty && file == null) return;
    final strings = context.l10n;
    if (text.trim().runes.length > 4000) {
      AppNotice.error(context, strings.chatMessageTooLong);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final sent = await _controller.send(
      text.trim().isEmpty ? strings.chatReadAttachment : text,
      attachment: file,
      locale: strings.localeName,
    );
    if (!mounted || _closing) return;
    if (sent) {
      _input.clear();
      setState(() => _attachment = null);
    }
    _jumpToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final media = MediaQuery.of(context);
    // .page.chat.folha：顶部 = max(安全区, 47) + 间距（源码 --folha-topo
    // 为 34；按反馈两轮收窄到 12，卡片更高）。
    final sheetTop = (media.padding.top > 47 ? media.padding.top : 47.0) + 24;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Listener(
        onPointerDown: _onSheetPointerDown,
        onPointerMove: _onSheetPointerMove,
        onPointerUp: (_) => _onSheetPointerUp(),
        onPointerCancel: (_) => _onSheetPointerUp(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // .atlas-embaca：盖住底后景的暗纱（含首页 tabbar），随卡片下滑
            // 衰减，露出上一个页面（源码 .atlas-embaca { opacity:0 }）。
            // Android 无真模糊（黑帧 bug，见 _AtlasCss.canBlur），暗纱加深
            // 到 0.85 补偿——亮色页面（如日记）下 0.72 会明显透底。
            Padding(
              padding: EdgeInsets.only(top: sheetTop),
              child: AnimatedSlide(
                duration: _dragging
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: Curves.easeOut,
                offset: Offset(0, _dragDy / media.size.height),
                child: DecoratedBox(
                  // 注意：这里刻意不加 BoxShadow/模糊——大半径模糊阴影在
                  // 拖动与退场动画期间每帧重画，是 Android Impeller 黑屏
                  // 的触发源（真机踩过两次）；层次感由遮罩层提供。
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    child: _AtlasGlassSurface(
                      blur: _AtlasCss.canBlur,
                      child: Stack(
                        children: [
                          // 主对话 tela：子页面打开时左移淡出
                          IgnorePointer(
                            ignoring: _memoryOpen || _conversationsOpen,
                            child: AnimatedOpacity(
                              opacity: _memoryOpen || _conversationsOpen
                                  ? 0
                                  : 1,
                              duration: const Duration(milliseconds: 300),
                              child: AnimatedSlide(
                                offset: _memoryOpen || _conversationsOpen
                                    ? const Offset(-0.22, 0)
                                    : Offset.zero,
                                duration: const Duration(milliseconds: 420),
                                curve: const Cubic(0.32, 0.72, 0, 1),
                                child: Column(
                                  children: [
                                    _buildHeader(strings),
                                    Expanded(
                                      child: AnimatedBuilder(
                                        // 开场白打字机在 AtlasGreetingStore
                                        // 里跑，列表要随它一起重建。
                                        animation: Listenable.merge([
                                          _controller,
                                          AtlasGreetingStore.instance,
                                        ]),
                                        builder: (context, _) =>
                                            _buildList(strings),
                                      ),
                                    ),
                                    ListenableBuilder(
                                      listenable: _controller,
                                      builder: (context, _) => Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _buildSuggestions(strings),
                                          _buildComposer(strings),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Memória 子 tela：从右滑入盖住对话
                          AnimatedSlide(
                            offset: _memoryOpen
                                ? Offset.zero
                                : const Offset(1, 0),
                            duration: const Duration(milliseconds: 420),
                            curve: const Cubic(0.32, 0.72, 0, 1),
                            child: IgnorePointer(
                              ignoring: !_memoryOpen,
                              child: AtlasMemoryLayer(
                                onClose: () =>
                                    setState(() => _memoryOpen = false),
                                onDragMove: _memoryDragMove,
                                onDragEnd: _memoryDragEnd,
                                repository: AtlasScope.of(context),
                                onShare: () =>
                                    setState(() => _memoryOpen = false),
                                onOpenConversation: (id) async {
                                  setState(() => _memoryOpen = false);
                                  await _controller.openConversation(id);
                                },
                              ),
                            ),
                          ),
                          // Conversas anteriores: full Atlas sub-screen, as in
                          // the source UI; it inherits the existing glass layer.
                          AnimatedSlide(
                            key: const Key('atlas-conversations-slide'),
                            offset: _conversationsOpen
                                ? Offset.zero
                                : const Offset(1, 0),
                            duration: const Duration(milliseconds: 420),
                            curve: const Cubic(0.32, 0.72, 0, 1),
                            child: IgnorePointer(
                              ignoring: !_conversationsOpen,
                              child: AtlasConversationsLayer(
                                loader: _controller.loadHistory,
                                onClose: () =>
                                    setState(() => _conversationsOpen = false),
                                onSelected: _openConversation,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: sheetTop,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeSheet,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// `.atlas-embaca`：静止时毛玻璃 sigma 与暗色 tint 都取满值；拖动中随
  /// 位移衰减（>300px 全清），卡片滑走时直接露出清晰的上一个页面。

  /// 头部拖拽起手是否被系统手势区拦下（X 按钮贴着左边缘，易误触系统返回）。
  bool _headerDragBlocked = false;

  /// `.at-cab`：把手居中、X 左、Atlas 中、Memória 右；头部支持下滑关闭
  /// （useFolha：alça/头部拖拽，往下甩出即关）。
  ///
  /// 布局用 Row 三段等宽（44/1fr/44）：不能用 Stack 收缩布局——Stack 会
  /// 收缩到标题宽度，Positioned 的 X/脑图标就全挤到标题周围（真机踩过）。
  Widget _buildHeader(AppLocalizations strings) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (details) => _headerDragBlocked =
          offsetInSystemGestureZone(details.globalPosition, context),
      onVerticalDragUpdate: (details) {
        if (_headerDragBlocked || _memoryOpen || _conversationsOpen) return;
        final delta = details.primaryDelta ?? 0;
        if (delta > 0 || _dragDy > 0) {
          setState(() {
            _dragging = true;
            _dragDy = (_dragDy + delta).clamp(0.0, double.infinity);
          });
          _updateBackgroundBlur();
        }
      },
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (_headerDragBlocked || _memoryOpen || _conversationsOpen) {
          _headerDragBlocked = false;
          return;
        }
        final close = _dragDy > 110 || velocity > 700;
        if (close) {
          _closeSheet();
        } else {
          setState(() {
            _dragging = false;
            _dragDy = 0;
          });
          _updateBackgroundBlur();
        }
      },
      child: Column(
        children: [
          // .at-alca：把手
          Container(
            width: 38,
            height: 5,
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: _AtlasCss.handle,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          SizedBox(
            height: 48,
            child: Row(
              children: [
                // .at-x：左上关闭
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close, size: 24),
                  color: _AtlasCss.textFull.withValues(alpha: .85),
                  onPressed: _closeSheet,
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _closeSheet,
                    child: Text(
                      strings.chatTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _AtlasCss.textFull,
                        fontSize: 19,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.01,
                      ),
                    ),
                  ),
                ),
                // .at-mem：Memória 子层开关（与源码一致：setTela(['mem'])，
                // 子层在浮层内从右滑入）
                IconButton(
                  key: const ValueKey('atlas-memory-button'),
                  tooltip: strings.memoriaTitle,
                  onPressed: () => setState(() => _memoryOpen = true),
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  padding: const EdgeInsets.all(12),
                  icon: const AppSvgIcon(
                    'assets/icons/site/atlas-memory.svg',
                    size: 20,
                    color: Color(0xD9F4F5F7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(AppLocalizations strings) {
    final greeting = AtlasGreetingStore.instance.greetingFor(widget.origin);
    final controller = _controller;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        final far = metrics.maxScrollExtent - metrics.pixels > 160;
        if (far != _atBottom) setState(() => _atBottom = !far);
        final atTop = metrics.pixels <= 0.5;
        if (atTop != _listAtTop) setState(() => _listAtTop = atTop);
        return false;
      },
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        children: [
          // 页面上下文开场白：宿主页面预取（AtlasGreetingStore），点开时
          // 已存在/已在打字；用户发出第一条消息时并入对话历史成为第一条
          // 助手消息。空态默认文本（chatEmptyHint）随开场白移除。
          if (greeting != null &&
              controller.messages.isEmpty &&
              !controller.loadingHistory)
            _GreetingBlock(origin: widget.origin),
          // 继续上次对话：准新对话模型的回补入口——从别的模块回来或想
          // 接续上一段时，一键回到最近更新的会话（历史列表仍走附件钮）。
          if (controller.messages.isEmpty &&
              !controller.hasConversation &&
              !controller.loadingHistory &&
              !controller.isStreaming &&
              _recentConversations != null)
            _ContinueLastChip(
              future: _recentConversations!,
              onOpen: (conversation) async {
                await _controller.openConversation(conversation.id);
                _jumpToBottom(smooth: false);
              },
            ),
          if (controller.error != null)
            _ErrorBanner(message: controller.error!),
          if (controller.loadingHistory)
            const Center(child: _TypingDots())
          else if (controller.messages.isEmpty &&
              controller.streamingText.isEmpty &&
              !controller.isStreaming)
            const SizedBox.shrink()
          else ...[
            for (final message in controller.messages) ...[
              if (message.isUser)
                _UserBubble(message: message)
              else ...[
                _BotReply(content: message.content),
                // 完成态的回复才有反应行（流式中不显示）
                if (message == controller.messages.last &&
                    !controller.isStreaming)
                  _ReactionRow(content: message.content),
              ],
            ],
            if (controller.streamingText.isNotEmpty)
              _BotReply(content: controller.streamingText, streaming: true)
            else if (controller.isStreaming)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _TypingDots(),
                ),
              ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSuggestions(AppLocalizations strings) {
    final showChips =
        !_controller.isStreaming &&
        !_voiceTyping &&
        !_pickingAttachment &&
        _attachment == null &&
        _atBottom;
    // .at-sug：流式进行中淡出，完成后浮现（opacity 0 → 1 + 位移）
    return AnimatedOpacity(
      opacity: showChips ? 1 : 0,
      duration: const Duration(milliseconds: 350),
      child: SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final suggestion in [
              strings.chatSug1,
              strings.chatSug2,
              strings.chatSug3,
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _SuggestionChip(
                  label: suggestion,
                  onTap: showChips ? () async => _sendText(suggestion) : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendText(String text, {String? statDate}) async {
    if (_voiceTyping || _pickingAttachment || _closing) return;
    await _controller.send(
      text,
      statDate: statDate,
      locale: context.l10n.localeName,
    );
    _jumpToBottom();
  }

  Future<void> _voiceAsk(AppLocalizations strings) async {
    if (_voiceTyping ||
        _controller.isStreaming ||
        _pickingAttachment ||
        _closing) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final session = ++_speechSession;
    final done = Completer<void>();
    _voiceDone = done;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final initialText = _input.text.trimRight();
    setState(() => _voiceTyping = true);
    bool current() =>
        mounted && !_closing && _voiceTyping && _speechSession == session;
    void finish([String? message]) {
      if (!current()) return;
      if (!done.isCompleted) done.complete();
      setState(() => _voiceTyping = false);
      unawaited(_speech.cancel().catchError((Object _) {}));
      if (message != null) AppNotice.error(context, message);
    }

    try {
      if (!await _speech.initialize()) {
        finish(strings.chatVoiceUnavailable);
        return;
      }
      if (!current()) return;
      final locales = await _speech.locales();
      if (!current()) return;
      final speechLocale =
          speechRecognitionLocale(
            locale,
            locales.map((entry) => entry.localeId),
          ) ??
          locale;
      _speech.statusListener = (status) {
        if (status == SpeechToText.doneStatus) finish();
      };
      _speech.errorListener = (error) {
        finish(
          error.errorMsg.startsWith('error_language_')
              ? strings.diarySpeechLanguageUnavailable
              : strings.chatVoiceUnrecognized,
        );
      };
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: speechLocale,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 4),
        ),
        onResult: (result) {
          if (!current()) return;
          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;
          final text = String.fromCharCodes(
            '${initialText.isEmpty ? '' : '$initialText '}$words'.runes.take(
              4000,
            ),
          );
          _input.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        },
      );
    } catch (_) {
      finish(strings.chatVoiceUnavailable);
    }
  }

  Future<void> _stopVoice({bool cancel = false}) async {
    if (!_voiceTyping) return;
    final session = _speechSession;
    final done = _voiceDone;
    if (cancel) _speechSession++;
    try {
      if (cancel) {
        await _speech.cancel();
      } else {
        await _speech.stop();
        await done?.future.timeout(
          const Duration(milliseconds: 1200),
          onTimeout: () {},
        );
      }
    } catch (_) {
      // The draft already contains the last recognised text.
    } finally {
      if (done != null && !done.isCompleted) done.complete();
      if (mounted && !_closing && (cancel || session == _speechSession)) {
        setState(() => _voiceTyping = false);
      }
    }
  }

  Future<void> _pickAttachment(AtlasAttachmentSource source) async {
    if (_pickingAttachment ||
        _controller.isStreaming ||
        _voiceTyping ||
        _closing) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final strings = context.l10n;
    setState(() => _pickingAttachment = true);
    try {
      final capabilities = await _repository.fetchCapabilities();
      if (!mounted || _closing) return;
      if (source == AtlasAttachmentSource.pdf
          ? !capabilities.pdfAttachments
          : !capabilities.imageAttachments) {
        AppNotice.error(context, strings.chatAttachmentUnavailable);
        return;
      }
      final file = await widget.pickAttachment(source);
      if (mounted && !_closing && file != null) {
        setState(() => _attachment = file);
      }
    } on AtlasFileProblem catch (error) {
      if (!mounted || _closing) return;
      AppNotice.error(context, switch (error) {
        AtlasFileProblem.tooLarge => strings.chatAttachmentTooLarge,
        AtlasFileProblem.unsupported => strings.chatAttachmentType,
        AtlasFileProblem.unreadable => strings.chatAttachmentFailed,
      });
    } catch (_) {
      if (mounted && !_closing) {
        AppNotice.error(
          context,
          source == AtlasAttachmentSource.camera
              ? strings.chatCameraUnavailable
              : strings.chatAttachmentFailed,
        );
      }
    } finally {
      if (mounted && !_closing) setState(() => _pickingAttachment = false);
    }
  }

  Widget _buildComposer(AppLocalizations strings) {
    return Padding(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      child: _ComposerBox(
        controller: _input,
        streaming: _controller.isStreaming,
        voiceTyping: _voiceTyping,
        picking: _pickingAttachment,
        readingAttachment: _controller.phase == 'reading_attachment',
        attachment: _attachment,
        onRemoveAttachment: () => setState(() => _attachment = null),
        onSend: _send,
        onStop: () => _controller.stop(),
        onMic: () => _voiceAsk(strings),
        onStopVoice: _stopVoice,
        onNewConversation: _startNewConversation,
        onHistory: () => setState(() => _conversationsOpen = true),
        onImage: () => _pickAttachment(AtlasAttachmentSource.gallery),
        onCamera: () => _pickAttachment(AtlasAttachmentSource.camera),
        onPdf: () => _pickAttachment(AtlasAttachmentSource.pdf),
      ),
    );
  }

  void _startNewConversation() {
    if (_controller.isStreaming || _pickingAttachment || _voiceTyping) return;
    _controller.startNewConversation();
    _input.clear();
    setState(() => _attachment = null);
    _jumpToBottom(smooth: false);
  }

  Future<void> _openConversation(AtlasConversation conversation) async {
    if (_controller.isStreaming || _pickingAttachment || _voiceTyping) return;
    _input.clear();
    try {
      await _controller.openConversation(conversation.id);
    } catch (_) {
      // Loading a chat can fail (e.g. malformed history). The controller
      // reports its own errors; never let it strand the history sub-screen.
    }
    // Always close the history layer, success or failure, or it keeps
    // covering the composer and looks frozen.
    if (!mounted) return;
    setState(() {
      _attachment = null;
      _conversationsOpen = false;
    });
    _jumpToBottom(smooth: false);
  }
}

/// 页面上下文开场白：标题 + 打字机正文（_AtlasCss 同款排版），完成后
/// 出现反应行。渲染数据全部来自 controller（外层 AnimatedBuilder 已随
/// 打字机 tick 重建）。
class _GreetingBlock extends StatelessWidget {
  const _GreetingBlock({required this.origin});

  final String origin;

  @override
  Widget build(BuildContext context) {
    final store = AtlasGreetingStore.instance;
    final greeting = store.greetingFor(origin)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (greeting.title.isNotEmpty)
              SelectableText(
                greeting.title,
                style: const TextStyle(
                  color: _AtlasCss.text,
                  fontSize: 15.5,
                  height: 1.6,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (store.revealedSummaryFor(origin).isNotEmpty)
              SelectableText(
                store.revealedSummaryFor(origin),
                style: const TextStyle(
                  color: _AtlasCss.text,
                  fontSize: 15.5,
                  height: 1.6,
                ),
              ),
            if (store.isReady(origin))
              _ReactionRow(content: greeting.asMessageText)
            else
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: _CursorDot(),
              ),
          ],
        ),
      ),
    );
  }
}

/// 「继续上次对话」胶囊：FutureBuilder 拉最近会话，取最近更新的一段；
/// 没有历史或加载失败时整体不渲染（与空态共存不抢戏）。
class _ContinueLastChip extends StatelessWidget {
  const _ContinueLastChip({required this.future, required this.onOpen});

  final Future<List<AtlasConversation>> future;
  final ValueChanged<AtlasConversation> onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FutureBuilder<List<AtlasConversation>>(
          future: future,
          builder: (context, snapshot) {
            final items = snapshot.data ?? const <AtlasConversation>[];
            if (items.isEmpty) return const SizedBox.shrink();
            // 最近更新优先（忽略置顶：入口语义就是「上次聊到哪了」）。
            var latest = items.first;
            for (final conversation in items) {
              if (conversation.updatedAt.compareTo(latest.updatedAt) > 0) {
                latest = conversation;
              }
            }
            final label = latest.title.isEmpty
                ? strings.chatHistoryUntitled
                : latest.title;
            return GestureDetector(
              onTap: () => onOpen(latest),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.86,
                ),
                decoration: BoxDecoration(
                  color: _AtlasCss.chipBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _AtlasCss.whiteLine),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.history,
                      size: 15,
                      color: _AtlasCss.textDim,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${strings.chatContinueLast} · $label',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _AtlasCss.textFull,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// AI 回复：无卡片、纯文本（`.chat-list .bubble-bot`），流式时末尾带蓝点光标
/// （`.at-cursor`）。
class _BotReply extends StatelessWidget {
  const _BotReply({required this.content, this.streaming = false});

  final String content;
  final bool streaming;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              content,
              style: const TextStyle(
                color: _AtlasCss.text,
                fontSize: 15.5,
                height: 1.6,
              ),
            ),
            if (streaming)
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: _CursorDot(),
              ),
          ],
        ),
      ),
    );
  }
}

/// `.at-cursor > :last-child::after`：7px 蓝点，1s 闪烁。
class _CursorDot extends StatefulWidget {
  const _CursorDot();

  @override
  State<_CursorDot> createState() => _CursorDotState();
}

class _CursorDotState extends State<_CursorDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: .25, end: 1.0).animate(_pulse),
    child: Container(
      width: 7,
      height: 7,
      decoration: const BoxDecoration(
        color: _AtlasCss.cursorBlue,
        shape: BoxShape.circle,
      ),
    ),
  );
}

/// `.bubble-me`：#2B2E33、圆角 16/16/5/16、右边贴齐，最宽 78%。
class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.message});

  final AtlasMessage message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          decoration: BoxDecoration(
            color: _AtlasCss.bubbleMe,
            border: Border.all(color: _AtlasCss.whiteLine),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.attachment case final attachment?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _AtlasFileTile(info: attachment),
                ),
              Text(
                message.content,
                style: const TextStyle(color: _AtlasCss.textFull, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.reac`：复制 / 赞 / 踩，灰色小图标，选中变白。视觉反馈本地保存——
/// 后端目前没有反馈端点，不伪装上报。
class _ReactionRow extends StatefulWidget {
  const _ReactionRow({required this.content});

  final String content;

  @override
  State<_ReactionRow> createState() => _ReactionRowState();
}

class _ReactionRowState extends State<_ReactionRow> {
  int _vote = 0;
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, left: 2),
      child: Row(
        children: [
          _ReactionButton(
            icon: _copied ? Icons.check : Icons.copy_outlined,
            active: _copied,
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: widget.content));
              setState(() => _copied = true);
              await Future<void>.delayed(const Duration(milliseconds: 1400));
              if (mounted) setState(() => _copied = false);
            },
          ),
          const SizedBox(width: 6),
          _ReactionButton(
            icon: Icons.thumb_up_alt_outlined,
            active: _vote == 1,
            onTap: () => setState(() => _vote = _vote == 1 ? 0 : 1),
          ),
          const SizedBox(width: 6),
          _ReactionButton(
            icon: Icons.thumb_down_alt_outlined,
            active: _vote == -1,
            onTap: () => setState(() => _vote = _vote == -1 ? 0 : -1),
          ),
        ],
      ),
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    visualDensity: VisualDensity.compact,
    constraints: const BoxConstraints(minWidth: 32, minHeight: 28),
    padding: EdgeInsets.zero,
    iconSize: 15,
    icon: Icon(icon),
    color: active ? _AtlasCss.textFull : _AtlasCss.textDim,
    onPressed: onTap,
  );
}

/// `.at-sug button`：玻璃胶囊，横排。
class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _AtlasCss.chipBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _AtlasCss.whiteLine),
          ),
          child: Text(
            label,
            style: const TextStyle(color: _AtlasCss.textFull, fontSize: 13.5),
          ),
        ),
      ),
    );
  }
}

/// `.gx-caixa`：圆角 26 深底 + 两团蓝光（右上 / 左下）+ 细白边。
class _ComposerBox extends StatefulWidget {
  const _ComposerBox({
    required this.controller,
    required this.streaming,
    required this.voiceTyping,
    required this.picking,
    required this.readingAttachment,
    required this.attachment,
    required this.onRemoveAttachment,
    required this.onSend,
    required this.onStop,
    required this.onMic,
    required this.onStopVoice,
    required this.onNewConversation,
    required this.onHistory,
    required this.onImage,
    required this.onCamera,
    required this.onPdf,
  });

  final TextEditingController controller;
  final bool streaming;
  final bool voiceTyping;
  final bool picking, readingAttachment;
  final AtlasDraftAttachment? attachment;
  final VoidCallback onRemoveAttachment;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final VoidCallback onMic;
  final VoidCallback onStopVoice;
  final VoidCallback onNewConversation;
  final VoidCallback onHistory;
  final VoidCallback onImage;
  final VoidCallback onCamera;
  final VoidCallback onPdf;

  @override
  State<_ComposerBox> createState() => _ComposerBoxState();
}

class _ComposerBoxState extends State<_ComposerBox> {
  var _menuOpen = false;
  final LayerLink _menuLink = LayerLink();
  OverlayEntry? _menuEntry;

  void _choose(VoidCallback action) {
    _dismissMenu();
    action();
  }

  void _toggleMenu() => _menuOpen ? _dismissMenu() : _showMenu();

  void _showMenu() {
    final overlay = Overlay.of(context, rootOverlay: true);
    setState(() => _menuOpen = true);
    _menuEntry = OverlayEntry(
      builder: (_) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _dismissMenu,
            ),
          ),
          CompositedTransformFollower(
            link: _menuLink,
            targetAnchor: Alignment.topLeft,
            followerAnchor: Alignment.bottomLeft,
            offset: const Offset(0, -8),
            child: _ComposerAttachmentMenu(
              onNewConversation: () => _choose(widget.onNewConversation),
              onHistory: () => _choose(widget.onHistory),
              onImage: () => _choose(widget.onImage),
              onCamera: () => _choose(widget.onCamera),
              onPdf: () => _choose(widget.onPdf),
            ),
          ),
        ],
      ),
    );
    overlay.insert(_menuEntry!);
  }

  void _dismissMenu() {
    _menuEntry?.remove();
    _menuEntry = null;
    if (mounted && _menuOpen) setState(() => _menuOpen = false);
  }

  @override
  void dispose() {
    _menuEntry?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              Positioned.fill(child: Container(color: _AtlasCss.inputBase)),
              // 两团蓝光：radial(90% 120% at 100% 0) 与 radial(90% 120% at 0% 100%)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topRight,
                      radius: 1.2,
                      colors: [
                        _AtlasCss.inputGlow,
                        _AtlasCss.inputGlow.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.bottomLeft,
                      radius: 1.2,
                      colors: [
                        _AtlasCss.inputGlow.withValues(alpha: .86),
                        _AtlasCss.inputGlow.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: const Color(0x1AFFFFFF)),
                ),
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.attachment case final draft?)
                      if (!widget.streaming)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _AtlasFileTile(
                            info: draft.info,
                            draft: draft,
                            onRemove: widget.onRemoveAttachment,
                          ),
                        ),
                    if (widget.picking ||
                        widget.voiceTyping ||
                        widget.readingAttachment)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          widget.voiceTyping
                              ? strings.chatListening
                              : widget.readingAttachment
                              ? strings.chatReadingAttachment
                              : strings.chatOpeningAttachment,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    TextField(
                      controller: widget.controller,
                      readOnly:
                          widget.streaming ||
                          widget.voiceTyping ||
                          widget.picking,
                      inputFormatters: [LengthLimitingTextInputFormatter(4000)],
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => widget.onSend(),
                      style: const TextStyle(
                        color: _AtlasCss.textFull,
                        fontSize: 16,
                        height: 1.45,
                      ),
                      cursorColor: _AtlasCss.cursorBlue,
                      decoration: InputDecoration(
                        hintText: strings.chatInputHint,
                        hintStyle: const TextStyle(color: _AtlasCss.textDim),
                        border: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CompositedTransformTarget(
                          link: _menuLink,
                          child: _ComposerIcon(
                            icon: _menuOpen ? Icons.close : Icons.attach_file,
                            tooltip: strings.chatAttachments,
                            onTap:
                                widget.streaming ||
                                    widget.voiceTyping ||
                                    widget.picking
                                ? null
                                : _toggleMenu,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Spacer(),
                        _SendButton(
                          controller: widget.controller,
                          streaming: widget.streaming,
                          voiceTyping: widget.voiceTyping,
                          hasAttachment: widget.attachment != null,
                          disabled: widget.picking,
                          onSend: widget.onSend,
                          onStop: widget.onStop,
                          onMic: widget.onMic,
                          onStopVoice: widget.onStopVoice,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AtlasFileTile extends StatelessWidget {
  const _AtlasFileTile({required this.info, this.draft, this.onRemove});

  final AtlasAttachment info;
  final AtlasDraftAttachment? draft;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: _AtlasCss.inputBase,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.only(left: 8, top: 4, bottom: 4, right: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (draft != null && !info.isPdf)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(
                draft!.bytes,
                width: 34,
                height: 34,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.image_outlined, size: 22),
              ),
            )
          else
            Icon(
              info.isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              info.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (onRemove != null)
            IconButton(
              tooltip: context.l10n.chatRemoveAttachment,
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 17),
            ),
        ],
      ),
    ),
  );
}

/// `.gx-red`：无底色的 34 图标钮。
class _ComposerIcon extends StatelessWidget {
  const _ComposerIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    iconSize: 19,
    icon: Icon(icon),
    color: _AtlasCss.textFull.withValues(alpha: .85),
  );
}

/// `.gx-acao`：38 白圆——四态（源码 `{escrevendo || ouvindo ? parar : text ?
/// enviar : mic}`）：真实流式/语音打字中=停止方块、有文案=上箭头、
/// 空文案=麦克风。
/// Source UI's `.at-clip`: a compact menu anchored immediately above the
/// attachment control, rather than a separate bottom sheet.
class _ComposerAttachmentMenu extends StatelessWidget {
  const _ComposerAttachmentMenu({
    required this.onNewConversation,
    required this.onHistory,
    required this.onImage,
    required this.onCamera,
    required this.onPdf,
  });

  final VoidCallback onNewConversation;
  final VoidCallback onHistory;
  final VoidCallback onImage;
  final VoidCallback onCamera;
  final VoidCallback onPdf;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 236,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xEB242830),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x1AFFFFFF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x73000000),
              blurRadius: 40,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AttachmentMenuItem(
              icon: Icons.add_to_queue_outlined,
              label: l.chatNew,
              onTap: onNewConversation,
            ),
            _AttachmentMenuItem(
              icon: Icons.history,
              label: l.chatPreviousConversations,
              onTap: onHistory,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: Divider(height: 1, color: Color(0x12FFFFFF)),
            ),
            _AttachmentMenuItem(
              icon: Icons.image_outlined,
              label: l.chatChooseImage,
              onTap: onImage,
            ),
            _AttachmentMenuItem(
              icon: Icons.camera_alt_outlined,
              label: l.chatTakePhoto,
              onTap: onCamera,
            ),
            _AttachmentMenuItem(
              icon: Icons.picture_as_pdf_outlined,
              label: l.chatChoosePdf,
              onTap: onPdf,
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentMenuItem extends StatelessWidget {
  const _AttachmentMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xBFF4F5F7)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFF4F5F7),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SendButton extends StatefulWidget {
  const _SendButton({
    required this.controller,
    required this.streaming,
    required this.voiceTyping,
    required this.hasAttachment,
    required this.disabled,
    required this.onSend,
    required this.onStop,
    required this.onMic,
    required this.onStopVoice,
  });

  final TextEditingController controller;
  final bool streaming;
  final bool voiceTyping;
  final bool hasAttachment, disabled;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final VoidCallback onMic;
  final VoidCallback onStopVoice;

  @override
  State<_SendButton> createState() => _SendButtonState();
}

class _SendButtonState extends State<_SendButton> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(_SendButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.streaming || widget.voiceTyping;
    final canSend =
        widget.hasAttachment || widget.controller.text.trim().isNotEmpty;
    final l = context.l10n;
    return Tooltip(
      message: widget.streaming
          ? l.chatStopGeneration
          : widget.voiceTyping
          ? l.chatStopVoice
          : canSend
          ? l.chatSend
          : l.chatVoiceInput,
      child: SizedBox(
        width: 38,
        height: 38,
        child: Material(
          color: _AtlasCss.textFull,
          borderRadius: BorderRadius.circular(19),
          child: InkWell(
            borderRadius: BorderRadius.circular(19),
            onTap: widget.disabled
                ? null
                : widget.streaming
                ? widget.onStop
                : widget.voiceTyping
                ? widget.onStopVoice
                : canSend
                ? widget.onSend
                : widget.onMic,
            child: Center(
              child: busy
                  ? Container(
                      // .gx-quad：12x12 圆角 3 的深色方块
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF14181D),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    )
                  : Icon(
                      canSend ? Icons.arrow_upward : Icons.mic_none,
                      size: 18,
                      color: canSend
                          ? const Color(0xFF14181D)
                          : const Color(0x5A14181D),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `.typing`：三个跳动的小点。
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          FadeTransition(
            opacity: CurveTween(
              curve: Interval(i * .2, .55 + i * .2, curve: Curves.easeInOut),
            ).animate(_pulse),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: _AtlasCss.textDim,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _AtlasCss.bubbleMe,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.error),
    ),
    child: Text(
      message,
      style: const TextStyle(color: _AtlasCss.textFull, fontSize: 14),
    ),
  );
}
