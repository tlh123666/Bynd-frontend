import 'package:flutter/material.dart';

import 'app_header_scrim.dart';

/// [body] receives the inset for content to start below the pinned header.
class AppGlassScrollHeader extends StatefulWidget {
  const AppGlassScrollHeader({
    required this.header,
    required this.height,
    required this.body,
    super.key,
  });
  final Widget header;
  final double height;
  final Widget Function(double inset) body;

  @override
  State<AppGlassScrollHeader> createState() => _AppGlassScrollHeaderState();
}

class _AppGlassScrollHeaderState extends State<AppGlassScrollHeader> {
  final _reveal = ValueNotifier<double>(0);

  /// 磨砂层在滚过这段距离后完全显现，和 Web 版 min(1, y / 70) 一致。
  static const double _revealDistance = 70;

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: NotificationListener<ScrollNotification>(
          onNotification: (event) {
            if (event.depth == 0 && event.metrics.axis == Axis.vertical) {
              _reveal.value = (event.metrics.pixels / _revealDistance).clamp(
                0.0,
                1.0,
              );
            }
            return false;
          },
          child: widget.body(widget.height),
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: widget.height,
        // 磨砂层要越过标题线向下延伸，不能被标题栏的高度裁掉。
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _reveal,
                builder: (context, reveal, _) => reveal <= 0
                    ? const SizedBox.shrink()
                    : Opacity(
                        opacity: reveal,
                        child: AppHeaderScrim(headerHeight: widget.height),
                      ),
              ),
            ),
            widget.header,
          ],
        ),
      ),
    ],
  );
}
