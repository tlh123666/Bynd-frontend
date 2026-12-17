part of 'activity_live_dashboard.dart';

/// Only the handle consumes vertical drags. Map gestures and card actions
/// remain independent, and leaving the page resets the expanded state.
class _LivePanel extends StatefulWidget {
  const _LivePanel({
    required this.label,
    required this.handleKey,
    required this.child,
  });
  final String label;
  final Key handleKey;
  final Widget child;

  @override
  State<_LivePanel> createState() => _LivePanelState();
}

class _LivePanelState extends State<_LivePanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _expansion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );

  @override
  void dispose() {
    _expansion.dispose();
    super.dispose();
  }

  double _drag = 0;

  void _settle(bool expanded) {
    _expansion.animateTo(expanded ? 1 : 0, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _expansion,
          builder: (context, child) => Semantics(
            expanded: _expansion.value >= .5,
            button: true,
            label: widget.label,
            onTap: () => _settle(_expansion.value < .5),
            child: child,
          ),
          child: GestureDetector(
            key: widget.handleKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => _settle(_expansion.value < .5),
            onVerticalDragStart: (_) => _drag = 0,
            onVerticalDragUpdate: (details) {
              _drag += details.delta.dy;
              _expansion.value = (_expansion.value - details.delta.dy / 140)
                  .clamp(0, 1);
            },
            onVerticalDragCancel: () => _settle(_expansion.value >= .5),
            onVerticalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              _settle(
                _drag.abs() > 20
                    ? _drag < 0
                    : velocity.abs() > 150
                    ? velocity < 0
                    : _expansion.value >= .5,
              );
            },
            child: SizedBox(
              height: 32,
              width: double.infinity,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _expansion,
          child: widget.child,
          builder: (context, child) => _expansion.value == 0
              ? const SizedBox.shrink()
              : ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: _expansion.value,
                    child: child,
                  ),
                ),
        ),
      ],
    );
  }
}
