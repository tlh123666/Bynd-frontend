import 'package:flutter/material.dart';
import '../tokens/app_motion.dart';

/// Quiet, bounded press feedback for settings rows, without a Material splash.
class AppPressFeedback extends StatefulWidget {
  const AppPressFeedback({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 12,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  @override
  State<AppPressFeedback> createState() => _AppPressFeedbackState();
}

class _AppPressFeedbackState extends State<AppPressFeedback> {
  bool _pressed = false;
  void _press(bool pressed) {
    if (mounted && _pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: widget.onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => _press(true),
      onTapUp: (_) => _press(false),
      onTapCancel: () => _press(false),
      child: AnimatedContainer(
        duration: AppMotion.enabled(context)
            ? const Duration(milliseconds: 140)
            : Duration.zero,
        decoration: BoxDecoration(
          color: _pressed ? const Color(0x0DFFFFFF) : Colors.transparent,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
        child: widget.child,
      ),
    ),
  );
}
