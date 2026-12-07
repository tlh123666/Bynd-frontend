import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../wellness/data/wellness_repository.dart';

class HealthPanelSection extends StatelessWidget {
  const HealthPanelSection({
    required this.title,
    required this.icon,
    required this.cards,
    super.key,
  });

  final String title, icon;
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Semantics(
          header: true,
          child: Row(
            children: [
              AppSvgIcon(icon, size: 19, color: AppColors.textSecondary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(title, style: AppHealthPanelStyle.sectionTitle),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppHealthPanelStyle.titleGap),
      if (cards.length == 1)
        cards.single
      else
        LayoutBuilder(
          builder: (context, bounds) =>
              bounds.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(15) > 21
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppHealthPanelStyle.cardGap,
                  children: cards,
                )
              : Row(
                  spacing: AppHealthPanelStyle.cardGap,
                  children: [for (final card in cards) Expanded(child: card)],
                ),
        ),
    ],
  );
}

class HealthPanelCard extends StatelessWidget {
  const HealthPanelCard({
    required this.label,
    required this.value,
    this.status,
    this.hasValue = true,
    this.unit = '',
    this.art,
    this.onTap,
    super.key,
  });

  final String label, value, unit;
  final String? status;
  final bool hasValue;
  final Widget? art;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppHealthPanelStyle.surface,
    borderRadius: AppHealthPanelStyle.radius,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height:
            AppHealthPanelStyle.cardHeight +
            (MediaQuery.textScalerOf(context).scale(15) - 15).clamp(0, 25) *
                3.5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (art != null) ExcludeSemantics(child: IgnorePointer(child: art)),
            Padding(
              padding: AppHealthPanelStyle.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(label, style: AppHealthPanelStyle.label),
                      ),
                      if (onTap != null)
                        const Padding(
                          padding: EdgeInsets.only(left: 3, top: 2),
                          child: AppSvgIcon(
                            AppSvgAssets.menuNext,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  if (status != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      status!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppHealthPanelStyle.label.copyWith(
                        color: hasValue
                            ? AppHealthStyle.positive
                            : AppColors.textHalf,
                      ),
                    ),
                  ],
                  const Spacer(),
                  FittedBox(
                    alignment: AlignmentDirectional.centerStart,
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        text: value,
                        children: [
                          if (unit.isNotEmpty && hasValue)
                            TextSpan(
                              text: '  $unit',
                              style: AppHealthPanelStyle.unit,
                            ),
                        ],
                      ),
                      style: AppHealthPanelStyle.value,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class HealthPanelRecoveryArt extends StatelessWidget {
  const HealthPanelRecoveryArt(this.score, {super.key});
  final double? score;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RecoveryRings(score));
}

class _RecoveryRings extends CustomPainter {
  const _RecoveryRings(this.score);
  final double? score;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.height, AppHealthPanelStyle.cardHeight) / 165;
    final center = size.bottomRight(Offset.zero);
    final lit = ((score ?? 0) / 10).ceil();
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale;
    for (var i = 0; i < 10; i++) {
      paint.color = i < lit
          ? AppHealthStyle.attention
          : const Color(0x14FFFFFF);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: (20 + 15 * i) * scale),
        math.pi,
        math.pi / 2,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RecoveryRings oldDelegate) => oldDelegate.score != score;
}

class HealthPanelRhythmArt extends StatelessWidget {
  const HealthPanelRhythmArt(this.rhythm, {super.key});
  final RhythmData? rhythm;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RhythmArc(rhythm));
}

class _RhythmArc extends CustomPainter {
  const _RhythmArc(this.rhythm);
  final RhythmData? rhythm;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = 230 * size.width / 171;
    final center = Offset(size.width / 2, radius + size.height * .54);
    final paint = Paint()..style = PaintingStyle.stroke;
    void arc(double r, double start, double end, Color color, double width) {
      paint.color = color;
      paint.strokeWidth = width;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        start,
        end - start,
        false,
        paint,
      );
    }

    Offset point(double angle, double r) =>
        center + Offset.fromDirection(angle, r);

    const top = -math.pi / 2;
    const left = top - .59, right = top + .59;
    final night = rhythm?.night;
    final centerMinute = (rhythm?.midpoint ?? night?.midpoint ?? 165) + 15;
    double angleFor(int minutes) =>
        top + (((minutes - centerMinute + 720) % 1440) - 720) * .7 / 720;
    final midnight = angleFor(0);
    arc(radius, left, right, const Color(0x14FFFFFF), 1);
    final step = 7 / radius;
    for (
      var angle = midnight - ((midnight - left) / step).floor() * step;
      angle <= right;
      angle += step
    ) {
      final major = (angle - midnight).abs() < step / 2;
      paint.color = major ? AppColors.textHalf : const Color(0x2EF4F5F7);
      paint.strokeWidth = major ? 1.4 : 1;
      canvas.drawLine(
        point(angle, radius + 7),
        point(angle, radius + (major ? 14 : 11)),
        paint,
      );
    }

    if (night == null) return;
    final duration = (night.wake - night.bedtime) % 1440;
    if (duration == 0) return;
    final shift = rhythm?.shift;
    final start = angleFor(night.bedtime);
    final end = start + duration * .7 / 720;
    if (shift != null) {
      final usualStart = start - shift * .7 / 720;
      final usualEnd = end - shift * .7 / 720;
      for (var dash = usualStart; dash < usualEnd; dash += 6 / radius) {
        arc(
          radius - 9,
          dash,
          math.min(dash + 2 / radius, usualEnd),
          AppColors.textHalf,
          1.5,
        );
      }
      canvas.drawCircle(
        point(usualEnd, radius - 9),
        2.5,
        Paint()..color = AppColors.textSecondary,
      );
    }
    arc(radius, start, end, AppColors.textPrimary, 3);
    canvas.drawCircle(
      point(end, radius),
      5,
      Paint()..color = AppColors.textPrimary,
    );
    canvas.drawCircle(
      point(end, radius),
      3.5,
      Paint()..color = AppHealthStyle.attention,
    );
  }

  @override
  bool shouldRepaint(_RhythmArc oldDelegate) => oldDelegate.rhythm != rhythm;
}

class HealthPanelMindArt extends StatelessWidget {
  const HealthPanelMindArt({super.key});

  @override
  Widget build(BuildContext context) => const Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        right: -92.5,
        bottom: -161.5,
        width: 289,
        height: 289,
        child: Image(image: AssetImage('assets/images/health-panel-mind.webp')),
      ),
    ],
  );
}

class HealthPanelMetabolismArt extends StatelessWidget {
  const HealthPanelMetabolismArt({this.balance, this.expenditure, super.key});
  final num? balance, expenditure;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _MetabolismArc(balance, expenditure));
}

class _MetabolismArc extends CustomPainter {
  const _MetabolismArc(this.balance, this.expenditure);
  final num? balance, expenditure;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .8, size.height + 4);
    const radius = 148.0;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    paint.color = const Color(0x12FFFFFF);
    paint.strokeWidth = 8;
    canvas.drawArc(rect, math.pi, math.pi, false, paint);
    paint.color = const Color(0x59F4F5F7);
    paint.strokeWidth = 1;
    for (var i = 0; i <= 30; i++) {
      final angle = math.pi * (1 + i / 30);
      canvas.drawLine(
        center + Offset.fromDirection(angle, radius - 26),
        center + Offset.fromDirection(angle, radius - 18),
        paint,
      );
    }
    final gap = balance;
    final total = expenditure;
    if (gap == null || total == null || total <= 0) return;
    paint.color = AppHealthStyle.attention;
    paint.strokeWidth = 8;
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * (gap.abs() / total).clamp(0, 1),
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_MetabolismArc oldDelegate) =>
      oldDelegate.balance != balance || oldDelegate.expenditure != expenditure;
}

class HealthPanelCycleArt extends StatelessWidget {
  const HealthPanelCycleArt(this.day, this.length, {super.key});
  final int day, length;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _CycleArc(day, length));
}

class _CycleArc extends CustomPainter {
  const _CycleArc(this.day, this.length);
  final int day, length;

  @override
  void paint(Canvas canvas, Size size) {
    if (day > length || length < 1 || length > 90) return;
    final center = Offset(size.width, size.height * .55);
    final radius = size.height * .42;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = .6 * math.pi, span = .8 * math.pi;
    final angle = start + span * (day - .5) / length;
    final paint = Paint()..color = const Color(0xFF9CC4FF);
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 5;
    paint.strokeCap = StrokeCap.round;
    canvas.drawArc(rect, start, angle - start, false, paint);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(center + Offset.fromDirection(angle, radius), 4, paint);
    paint.color = const Color(0x509CC4FF);
    for (var dot = angle + .045; dot < start + span; dot += .045) {
      canvas.drawCircle(center + Offset.fromDirection(dot, radius), 1.3, paint);
    }
  }

  @override
  bool shouldRepaint(_CycleArc oldDelegate) =>
      oldDelegate.day != day || oldDelegate.length != length;
}
