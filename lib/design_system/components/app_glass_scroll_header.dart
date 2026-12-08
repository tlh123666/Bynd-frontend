import 'package:flutter/material.dart';

import '../tokens/app_motion.dart';
import 'app_header_scrim.dart';

/// [body] receives the inset for content to start below the pinned header.
class AppGlassScrollHeader extends StatefulWidget {
  const AppGlassScrollHeader({
    required this.header,
    required this.height,
    required this.body,
    this.topExtension = 0,
    this.tint = const Color(0xff111519),
    super.key,
  });
  final Widget header;
  final double height;
  final Widget Function(double inset) body;
  final double topExtension;
  final Color tint;

  @override
  State<AppGlassScrollHeader> createState() => _AppGlassScrollHeaderState();
}

class _AppGlassScrollHeaderState extends State<AppGlassScrollHeader> {
  final _scroll = ValueNotifier<(double, bool)>((0, false));
  double _lastOffset = 0;

  bool _updateScroll(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    final offset = (metrics.pixels - metrics.minScrollExtent).clamp(
      0.0,
      double.infinity,
    );
    final delta = offset - _lastOffset;
    final collapsed = offset < 120 || delta < -6
        ? false
        : delta > 6 || _scroll.value.$2;
    if (delta.abs() > 6 || offset < 120) _lastOffset = offset;
    _scroll.value = ((offset / 70).clamp(0.0, 1.0), collapsed);
    return false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (event) => _updateScroll(event.metrics, event.depth),
          child: NotificationListener<ScrollNotification>(
            onNotification: (event) =>
                _updateScroll(event.metrics, event.depth),
            child: widget.body(widget.height),
          ),
        ),
      ),
      Positioned(
        top: -widget.topExtension,
        left: 0,
        right: 0,
        child: IgnorePointer(
          child: ValueListenableBuilder<(double, bool)>(
            valueListenable: _scroll,
            builder: (context, state, _) => TweenAnimationBuilder<double>(
              tween: Tween(begin: 80, end: state.$2 ? 40 : 80),
              duration: AppMotion.enabled(context)
                  ? const Duration(milliseconds: 320)
                  : Duration.zero,
              curve: const Cubic(.4, 0, .2, 1),
              builder: (context, tail, _) => state.$1 == 0
                  ? const SizedBox.shrink()
                  : SizedBox(
                      height: widget.topExtension + widget.height + tail,
                      child: AppHeaderScrim(
                        reveal: state.$1,
                        tint: widget.tint,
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
        height: widget.height,
        child: widget.header,
      ),
    ],
  );
}
