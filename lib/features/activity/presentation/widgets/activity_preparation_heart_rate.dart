import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 心率尚未接入设备读数时显示的缺数状态。
class ActivityPreparationHeartRate extends StatelessWidget {
  const ActivityPreparationHeartRate({
    this.compactUnavailable = false,
    super.key,
  });

  final bool compactUnavailable;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Semantics(
      label: s.activityHeartUnavailable,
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
                  painter: const _HeartRateRingPainter(),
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
                              if (!compactUnavailable) const SizedBox(width: 6),
                              if (!compactUnavailable)
                                Text(
                                  s.activityHeartUnavailable,
                                  style: AppTypography.kicker.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            '—',
                            style: AppTypography.signalValue.copyWith(
                              fontSize: compactUnavailable ? 72 : 104,
                              letterSpacing: -3.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.activityHeartUnavailable,
                            style: AppTypography.caption.copyWith(
                              fontSize: 13,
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
  const _HeartRateRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Keep the ring as presentation only; do not place a marker without a reading.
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
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeartRateRingPainter oldDelegate) => false;
}
