import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../data/activity_sedentary_service.dart';

/// Fifteen-minute, non-cumulative sedentary observations. Gaps stay gaps.
class ActivitySedentaryChart extends StatefulWidget {
  const ActivitySedentaryChart({
    required this.buckets,
    required this.unit,
    super.key,
  });
  final List<SedentaryBucket> buckets;
  final String unit;

  @override
  State<ActivitySedentaryChart> createState() => _ActivitySedentaryChartState();
}

class _ActivitySedentaryChartState extends State<ActivitySedentaryChart> {
  late int _selected = widget.buckets.length - 1;

  @override
  void didUpdateWidget(ActivitySedentaryChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.buckets != widget.buckets) {
      _selected = widget.buckets.length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.buckets.isEmpty) return const SizedBox.shrink();
    final selected = _selected.clamp(0, widget.buckets.length - 1);
    final point = widget.buckets[selected];
    final latest = widget.buckets.last.minute;
    final start = math.max(0, latest - 240);
    final end = math.min(1440, math.max(start + 360, latest + 120));
    void select(double x, double width) {
      final minute = start + x.clamp(0, width) / width * (end - start);
      var nearest = selected;
      var distance = double.infinity;
      for (var i = 0; i < widget.buckets.length; i++) {
        final current = widget.buckets[i].minute;
        if (current < start || current > end) continue;
        final delta = (current - minute).abs().toDouble();
        if (delta < distance) {
          nearest = i;
          distance = delta;
        }
      }
      if (nearest != _selected) setState(() => _selected = nearest);
    }

    return SizedBox(
      height: 320,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.max(1.0, box.maxWidth - 38);
          final x = (point.minute - start) / (end - start) * width;
          final tooltipWidth = math.min(160.0, math.max(1.0, width - 8));
          final tooltipLeft =
              (x + tooltipWidth + 8 <= width ? x + 8 : x - tooltipWidth - 8)
                  .clamp(4.0, math.max(4.0, width - tooltipWidth - 4))
                  .toDouble();
          return Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => select(details.localPosition.dx, width),
                onHorizontalDragUpdate: (details) =>
                    select(details.localPosition.dx, width),
                child: CustomPaint(
                  size: Size(width, 320),
                  painter: _SedentaryPainter(
                    widget.buckets,
                    selected,
                    start,
                    end,
                  ),
                ),
              ),
              Positioned(
                left: tooltipLeft,
                top: 27,
                child: IgnorePointer(
                  child: SizedBox(
                    width: tooltipWidth,
                    child: Text(
                      '${(point.minute ~/ 60).toString().padLeft(2, '0')}:${(point.minute % 60).toString().padLeft(2, '0')}\n${point.minutes} ${widget.unit}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 20,
                bottom: 20,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var value = 15; value >= 0; value -= 3)
                      Text(
                        '$value',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SedentaryPainter extends CustomPainter {
  const _SedentaryPainter(this.buckets, this.selected, this.start, this.end);
  final List<SedentaryBucket> buckets;
  final int selected, start, end;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 30.0, bottom = 300.0;
    final grid = Paint()
      ..color = const Color(0x20FFFFFF)
      ..strokeWidth = 1;
    for (var i = 0; i <= 5; i++) {
      final y = bottom - (bottom - top) * i / 5;
      canvas.drawLine(Offset.zero.translate(0, y), Offset(size.width, y), grid);
    }
    for (var hour = (start / 60).ceil(); hour * 60 <= end; hour += 2) {
      final x = size.width * (hour * 60 - start) / (end - start);
      canvas.drawLine(Offset(x, top), Offset(x, bottom), grid);
      final label = TextPainter(
        text: TextSpan(
          text: '${hour}h',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(x + 3, 2));
    }
    Offset at(SedentaryBucket p) => Offset(
      size.width * (p.minute - start) / (end - start),
      bottom - (bottom - top) * p.minutes / 15,
    );
    final linePaint = Paint()
      ..color = const Color(0xFFF1F1EF)
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke;
    for (var i = 1; i < buckets.length; i++) {
      final a = buckets[i - 1], b = buckets[i];
      if (b.minute - a.minute != 15 || a.minute < start || b.minute > end) {
        continue;
      }
      final first = at(a), last = at(b);
      final area = Path()
        ..moveTo(first.dx, bottom)
        ..lineTo(first.dx, first.dy)
        ..lineTo(last.dx, last.dy)
        ..lineTo(last.dx, bottom)
        ..close();
      canvas.drawPath(area, Paint()..color = const Color(0x16FFFFFF));
      canvas.drawLine(first, last, linePaint);
    }
    final p = buckets[selected];
    if (p.minute >= start && p.minute <= end) {
      final selectedOffset = at(p);
      canvas.drawLine(
        Offset(selectedOffset.dx, top),
        Offset(selectedOffset.dx, bottom),
        Paint()
          ..color = const Color(0xFFEFEFEE)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(selectedOffset, 5, Paint()..color = Colors.white);
      canvas.drawCircle(
        selectedOffset,
        3.5,
        Paint()..color = const Color(0xFF9BC4FF),
      );
    }
  }

  @override
  bool shouldRepaint(_SedentaryPainter old) =>
      old.buckets != buckets ||
      old.selected != selected ||
      old.start != start ||
      old.end != end;
}
