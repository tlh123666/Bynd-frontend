import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations_context.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_typography.dart';

/// 下拉刷新状态；刷新结果与回弹是独立阶段。
enum ElasticRefreshState {
  idle,
  pulling,
  armed,
  refreshing,
  success,
  failure,
  settling,
}

typedef ElasticRefreshIndicatorBuilder =
    Widget Function(
      BuildContext context,
      ElasticRefreshState state,
      double progress,
      DateTime? lastUpdated,
    );

/// 拉伸尚未收回时阻止滚动位置前进，避免内容和列表同时位移。
class _ElasticScrollPhysics extends ClampingScrollPhysics {
  const _ElasticScrollPhysics({required this.isPulling, super.parent});
  final bool Function() isPulling;

  @override
  _ElasticScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _ElasticScrollPhysics(
        isPulling: isPulling,
        parent: buildParent(ancestor),
      );

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (isPulling() &&
        position.pixels <= position.minScrollExtent &&
        value > position.pixels) {
      return value - position.pixels;
    }
    return super.applyBoundaryConditions(position, value);
  }
}

/// 可由页面主动请求刷新；同一个控制器同时只能绑定一个容器。
class ElasticRefreshController {
  Future<void> Function()? _refresh;
  ElasticRefreshState Function()? _state;
  ElasticRefreshState get state => _state?.call() ?? ElasticRefreshState.idle;
  Future<void> refresh() async => _refresh?.call();
}

/// 公共弹性下拉容器。已有滚动视图时设置 [childIsScrollable]；
/// 固定导航栏由调用方放在容器外；已有滚动视图自行持有 ScrollController。
class ElasticRefreshContainer extends StatefulWidget {
  const ElasticRefreshContainer({
    required this.child,
    required this.onRefresh,
    this.footer,
    this.enabled = true,
    this.childIsScrollable = false,
    this.triggerDistance = 80,
    this.maxPullDistance = 140,
    this.refreshHoldDistance = 56,
    this.dragFactor = .5,
    this.reboundDuration = const Duration(milliseconds: 350),
    this.successDuration = const Duration(milliseconds: 1200),
    this.failureDuration = const Duration(milliseconds: 1500),
    this.enableHapticFeedback = true,
    this.showUpdateTime = true,
    this.successLabel,
    this.indicatorBuilder,
    this.controller,
    this.scrollController,
    super.key,
  }) : assert(triggerDistance > 0),
       assert(maxPullDistance > triggerDistance),
       assert(
         refreshHoldDistance >= 0 && refreshHoldDistance <= maxPullDistance,
       ),
       assert(dragFactor > 0);

  final Widget child;
  final Widget? footer;
  final Future<void> Function() onRefresh;
  final bool enabled, childIsScrollable;
  final double triggerDistance,
      maxPullDistance,
      refreshHoldDistance,
      dragFactor;
  final Duration reboundDuration, successDuration, failureDuration;
  final bool enableHapticFeedback, showUpdateTime;
  final String? successLabel;
  final ElasticRefreshIndicatorBuilder? indicatorBuilder;
  final ElasticRefreshController? controller;
  final ScrollController? scrollController;
  @override
  State<ElasticRefreshContainer> createState() =>
      _ElasticRefreshContainerState();
}

class _ElasticRefreshContainerState extends State<ElasticRefreshContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
  );
  ElasticRefreshState _state = ElasticRefreshState.idle;
  ElasticRefreshState _settlingFrom = ElasticRefreshState.idle;
  double _drag = 0;
  bool _hapticSent = false;
  int _generation = 0;
  DateTime? _lastUpdated;
  Timer? _resultTimer;
  Future<void>? _running;

  @override
  void initState() {
    super.initState();
    _bind(widget.controller);
  }

  void _bind(ElasticRefreshController? controller) {
    if (controller == null) return;
    if (controller._refresh != null) {
      throw StateError('ElasticRefreshController 只能绑定一个容器');
    }
    controller._refresh = _refresh;
    controller._state = () => _state;
  }

  void _unbind(ElasticRefreshController? controller) {
    if (controller == null) return;
    controller._refresh = null;
    controller._state = null;
  }

  @override
  void didUpdateWidget(covariant ElasticRefreshContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _unbind(oldWidget.controller);
      _bind(widget.controller);
    }
    if (!widget.enabled &&
        oldWidget.enabled &&
        (_state == ElasticRefreshState.pulling ||
            _state == ElasticRefreshState.armed)) {
      _settle();
    }
  }

  void _change(ElasticRefreshState state) {
    if (!mounted || _state == state) return;
    setState(() => _state = state);
  }

  void _setDrag(double delta) {
    _drag = math.max(0, _drag + delta);
    _offset.value =
        widget.maxPullDistance *
        (1 - math.exp(-_drag * widget.dragFactor / widget.maxPullDistance));
    final armed = _offset.value >= widget.triggerDistance;
    _change(armed ? ElasticRefreshState.armed : ElasticRefreshState.pulling);
    if (armed && !_hapticSent && widget.enableHapticFeedback) {
      _hapticSent = true;
      unawaited(HapticFeedback.lightImpact());
    }
  }

  bool _notification(ScrollNotification notification) {
    if (!widget.enabled ||
        notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (_state != ElasticRefreshState.idle &&
        _state != ElasticRefreshState.pulling &&
        _state != ElasticRefreshState.armed) {
      return false;
    }
    if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        notification.overscroll < 0 &&
        notification.metrics.extentBefore == 0) {
      _offset.stop();
      _setDrag(-notification.overscroll);
    } else if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        notification.overscroll > 0 &&
        _drag > 0) {
      _setDrag(-notification.overscroll);
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        _drag > 0) {
      final delta = notification.dragDetails!.delta.dy;
      if (delta < 0) _setDrag(delta);
    } else if (notification is ScrollEndNotification &&
        (_state == ElasticRefreshState.pulling ||
            _state == ElasticRefreshState.armed)) {
      if (_state == ElasticRefreshState.armed) {
        unawaited(_refresh());
      } else {
        unawaited(_settle());
      }
    }
    return false;
  }

  Future<void> _animate(double target) async {
    if (!mounted) return;
    final duration = AppMotion.enabled(context)
        ? widget.reboundDuration
        : Duration.zero;
    await _offset
        .animateTo(target, duration: duration, curve: Curves.easeOutCubic)
        .orCancel;
  }

  Future<void> _settle() async {
    final generation = ++_generation;
    _resultTimer?.cancel();
    _settlingFrom = _state;
    _change(ElasticRefreshState.settling);
    try {
      await _animate(0);
    } on TickerCanceled {
      return;
    }
    if (!mounted || generation != _generation) return;
    _drag = 0;
    _hapticSent = false;
    _change(ElasticRefreshState.idle);
  }

  Future<void> _refresh() {
    if (!widget.enabled) return Future.value();
    if (_running != null) return _running!;
    if (_state == ElasticRefreshState.success ||
        _state == ElasticRefreshState.failure ||
        _state == ElasticRefreshState.settling) {
      return Future.value();
    }
    final completer = Completer<void>();
    _running = completer.future;
    unawaited(
      _performRefresh().whenComplete(() {
        _running = null;
        completer.complete();
      }),
    );
    return completer.future;
  }

  Future<void> _performRefresh() async {
    final generation = ++_generation;
    _change(ElasticRefreshState.refreshing);
    // 请求和停留动画并发，回调完成后才允许显示结果。
    final settle = _animate(
      widget.refreshHoldDistance,
    ).then((_) => true, onError: (Object error) => false);
    Object? failure;
    try {
      await widget.onRefresh();
    } catch (error) {
      failure = error;
    }
    final animationFinished = await settle;
    if (!animationFinished || !mounted || generation != _generation) return;
    if (failure == null) {
      _lastUpdated = DateTime.now();
      _change(ElasticRefreshState.success);
    } else {
      _change(ElasticRefreshState.failure);
    }
    _resultTimer = Timer(
      failure == null ? widget.successDuration : widget.failureDuration,
      () {
        if (mounted && generation == _generation) unawaited(_settle());
      },
    );
  }

  @override
  void dispose() {
    ++_generation;
    _resultTimer?.cancel();
    _unbind(widget.controller);
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scrollable = widget.childIsScrollable
        ? widget.child
        : SingleChildScrollView(
            controller: widget.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            child: widget.child,
          );
    return Listener(
      onPointerCancel: (_) {
        if (_state == ElasticRefreshState.pulling ||
            _state == ElasticRefreshState.armed) {
          unawaited(_settle());
        }
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _notification,
        child: ScrollConfiguration(
          behavior: widget.enabled
              ? ScrollConfiguration.of(context).copyWith(
                  physics: _ElasticScrollPhysics(
                    isPulling: () =>
                        _drag > 0 &&
                        (_state == ElasticRefreshState.pulling ||
                            _state == ElasticRefreshState.armed),
                    parent: const AlwaysScrollableScrollPhysics(),
                  ),
                  overscroll: false,
                )
              : ScrollConfiguration.of(context),
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.hardEdge,
              children: [
                AnimatedBuilder(
                  animation: _offset,
                  child: scrollable,
                  builder: (context, child) {
                    // 为标题下方的指示器留出空间，避免覆盖第一行内容。
                    final displacement = _offset.value;
                    final indicatorSpace = math.min(displacement, 40.0);
                    return Column(
                      children: [
                        Expanded(
                          child: Transform.translate(
                            offset: Offset(0, displacement + indicatorSpace),
                            child: child,
                          ),
                        ),
                        if (widget.footer != null)
                          Transform.translate(
                            offset: Offset(0, displacement + indicatorSpace),
                            child: widget.footer!,
                          ),
                      ],
                    );
                  },
                ),
                AnimatedBuilder(
                  animation: _offset,
                  builder: (context, _) {
                    if (_state == ElasticRefreshState.idle) {
                      return const SizedBox.shrink();
                    }
                    final progress = (_offset.value / widget.triggerDistance)
                        .clamp(0.0, 1.0);
                    final visualState = _state == ElasticRefreshState.settling
                        ? _settlingFrom
                        : _state;
                    final resultVisible =
                        visualState == ElasticRefreshState.success ||
                        visualState == ElasticRefreshState.failure;
                    final opacity = resultVisible
                        ? (_state == ElasticRefreshState.settling
                              ? (_offset.value /
                                        math.max(1, widget.refreshHoldDistance))
                                    .clamp(0.0, 1.0)
                              : 1.0)
                        : progress;
                    final indicator =
                        widget.indicatorBuilder?.call(
                          context,
                          _state,
                          progress,
                          _lastUpdated,
                        ) ??
                        _DefaultIndicator(
                          state: visualState,
                          updatedAt: _lastUpdated,
                          showTime: widget.showUpdateTime,
                          successLabel: widget.successLabel,
                        );
                    return Positioned(
                      top: _offset.value,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: opacity,
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: AppMotion.enabled(context)
                                  ? const Duration(milliseconds: 180)
                                  : Duration.zero,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, -.1),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  ),
                              child: KeyedSubtree(
                                key: ValueKey(visualState),
                                child: indicator,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DefaultIndicator extends StatelessWidget {
  const _DefaultIndicator({
    required this.state,
    required this.updatedAt,
    required this.showTime,
    this.successLabel,
  });
  final ElasticRefreshState state;
  final DateTime? updatedAt;
  final bool showTime;
  final String? successLabel;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final result =
        state == ElasticRefreshState.success ||
        state == ElasticRefreshState.failure;
    if (result) {
      final failed = state == ElasticRefreshState.failure;
      final time = updatedAt == null
          ? ''
          : DateFormat.Hm(
              Localizations.localeOf(context).toString(),
            ).format(updatedAt!.toLocal());
      return Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: .92),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: .35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                failed ? Icons.error_outline : Icons.check_circle,
                size: 18,
                color: failed
                    ? colors.onSurfaceVariant
                    : const Color(0xff86d4a3),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  failed ? s.refreshFailed : successLabel ?? s.refreshUpdated,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              if (!failed && showTime && updatedAt != null) ...[
                const SizedBox(width: 8),
                Text(
                  s.refreshTime(time),
                  style: AppTypography.caption.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (state == ElasticRefreshState.refreshing) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 1.5,
          color: colors.onSurfaceVariant,
        ),
      );
    }
    return AnimatedRotation(
      turns: state == ElasticRefreshState.armed ? .5 : 0,
      duration: const Duration(milliseconds: 180),
      child: Icon(
        Icons.arrow_downward,
        color: colors.onSurfaceVariant,
        size: 20,
      ),
    );
  }
}
