import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 可通过触摸、拖动、键盘和无障碍操作的十级主观努力程度刻度。
class ActivityEffortScale extends StatelessWidget {
  const ActivityEffortScale({
    required this.value,
    required this.onChanged,
    this.uniformColor = false,
    this.scaleHeight,
    super.key,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final bool uniformColor;
  final double? scaleHeight;
  static const colors = [
    Color(0xff8fc4f0),
    Color(0xff8fc4f0),
    Color(0xff8fd6ab),
    Color(0xff8fd6ab),
    Color(0xff9cc4ff),
    Color(0xff9cc4ff),
    Color(0xfff3b98b),
    Color(0xfff3b98b),
    Color(0xffef9a98),
    Color(0xffef9a98),
  ];
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      void update(double x) {
        if (constraints.maxWidth <= 0) return;
        onChanged((x / constraints.maxWidth * 10).ceil().clamp(1, 10));
      }

      return Semantics(
        slider: true,
        label: context.l10n.registrationEffortDescription,
        value: '$value / 10',
        increasedValue: '${math.min(10, value + 1)} / 10',
        decreasedValue: '${math.max(1, value - 1)} / 10',
        onIncrease: () => onChanged(math.min(10, value + 1)),
        onDecrease: () => onChanged(math.max(1, value - 1)),
        child: Focus(
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                    event.logicalKey == LogicalKeyboardKey.arrowRight)) {
              onChanged(
                (value +
                        (event.logicalKey == LogicalKeyboardKey.arrowRight
                            ? 1
                            : -1))
                    .clamp(1, 10),
              );
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => update(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => update(d.localPosition.dx),
            child: SizedBox(
              height: scaleHeight ?? 62,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 10; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: i == 9 ? 0 : 6),
                        child: Container(
                          height: scaleHeight == null
                              ? 14 + i * 4.2
                              : scaleHeight! * (.34 + i * .073),
                          decoration: BoxDecoration(
                            color: i < value
                                ? colors[uniformColor ? value - 1 : i]
                                : const Color(0x14ffffff),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
