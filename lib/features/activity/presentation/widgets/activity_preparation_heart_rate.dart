import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 非 GPS 运动的示例心率环；示例数值不代表设备测量或个人分区。
class ActivityPreparationHeartRate extends StatelessWidget {
  const ActivityPreparationHeartRate({
    this.demo = false,
    this.compactUnavailable = false,
    super.key,
  });

  final bool demo;
  final bool compactUnavailable;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Semantics(
      label: demo
          ? s.preparationHeartRateSemantics
          : s.activityHeartUnavailable,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(
              compactUnavailable ? 340.0 : 290.0,
              math.min(constraints.maxWidth, constraints.maxHeight * 320 / 300),
            );
            return Center(
              child: SizedBox(
                key: const ValueKey('preparation-heart-rate'),
                width: width,
                height: width * 300 / 320,
                child: CustomPaint(
                  painter: _HeartRateRingPainter(showMarker: demo),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.favorite_border,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              if (demo || !compactUnavailable)
                                const SizedBox(width: 6),
                              if (demo || !compactUnavailable)
                                Text(
                                  demo
                                      ? s.preparationHeartRateZone
                                      : s.activityHeartUnavailable,
                                  style: AppTypography.kicker.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            demo ? '74' : '—',
                            style: AppTypography.signalValue.copyWith(
                              fontSize: !demo && compactUnavailable ? 72 : 104,
                              letterSpacing: -3.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            demo
                                ? s.preparationHeartRateRest
                                : s.activityHeartUnavailable,
                            style: AppTypography.caption.copyWith(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                          if (demo)
                            Text(
                              s.preparationHeartRateDemo,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeartRateRingPainter extends CustomPainter {
  const _HeartRateRingPainter({required this.showMarker});

  final bool showMarker;

  @override
  void paint(Canvas canvas, Size size) {
    // 使用网页原型的 320×300 视图、270 度弧线和 50–186 示例范围。
    canvas.save();
    canvas.scale(size.width / 320, size.height / 300);
    const center = Offset(160, 160);
    const radius = 132.0;
    final ring = Paint()
      ..color = const Color(0x1fffffff)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      135 * math.pi / 180,
      270 * math.pi / 180,
      false,
      ring,
    );
    if (showMarker) {
      final angle = (135 + (74 - 50) / (186 - 50) * 270) * math.pi / 180;
      final dot =
          center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      canvas.drawCircle(dot, 4.75, Paint()..color = const Color(0xffa7aeb7));
      canvas.drawCircle(
        dot,
        4.75,
        Paint()
          ..color = AppColors.textPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeartRateRingPainter oldDelegate) =>
      oldDelegate.showMarker != showMarker;
}
