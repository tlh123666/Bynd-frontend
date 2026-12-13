import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../design_system/design_system.dart';

class ActivityCumulativePoint {
  const ActivityCumulativePoint(this.minute, this.total);
  final int minute;
  final int total;
}

/// Shared chart for cumulative activity metrics. Each point is an observed
/// total at a known minute; no future or missing interval is extrapolated.
class ActivityCumulativeChart extends StatefulWidget {
  const ActivityCumulativeChart({
    required this.points,
    required this.unit,
    required this.locale,
    this.goal,
    this.stepped = true,
    this.zoomToLatest = false,
    super.key,
  });

  final List<ActivityCumulativePoint> points;
  final int? goal;
  final String unit;
  final String locale;
  final bool stepped;
  final bool zoomToLatest;

  @override
  State<ActivityCumulativeChart> createState() =>
      _ActivityCumulativeChartState();
}

class _ActivityCumulativeChartState extends State<ActivityCumulativeChart> {
  late int _selected = widget.points.length - 1;

  @override
  void didUpdateWidget(ActivityCumulativeChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) _selected = widget.points.length - 1;
  }

  void _select(double x, double width, int start, int end) {
    final minute = start + (x / width * (end - start)).clamp(0, end - start);
    var nearest = 0;
    var distance = double.infinity;
    for (var i = 0; i < widget.points.length; i++) {
      if (widget.points[i].minute < start || widget.points[i].minute > end) {
        continue;
      }
      final delta = (widget.points[i].minute - minute).abs();
      if (delta < distance) {
        nearest = i;
        distance = delta.toDouble();
      }
    }
    if (_selected != nearest) setState(() => _selected = nearest);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) return const SizedBox.shrink();
    final selected = _selected.clamp(0, widget.points.length - 1);
    final latest = widget.points.last.minute;
    final start = widget.zoomToLatest ? math.max(0, latest - 240) : 0;
    final end = widget.zoomToLatest
        ? math.min(1440, math.max(start + 360, latest + 120))
        : 1440;
    final maxValue = math.max(widget.goal ?? 0, widget.points.last.total);
    final rawTick = math.max(1, (maxValue / 5).ceil());
    final magnitude = math
        .pow(10, (math.log(rawTick) / math.ln10).floor())
        .toInt();
    final tick = ((rawTick / magnitude).ceil() * magnitude).clamp(1, 100000);
    final maxY = tick * 5;
    final point = widget.points[selected];
    final number = NumberFormat.decimalPattern(widget.locale);
    return SizedBox(
      height: 320,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.max(1.0, box.maxWidth - 38);
          final x = ((point.minute - start) / (end - start) * width).clamp(
            0.0,
            width,
          );
          final tooltipWidth = math.min(162.0, math.max(1.0, width - 8));
          final tooltipLeft =
              (x + 8 + tooltipWidth <= width ? x + 8 : x - tooltipWidth - 8)
                  .clamp(4.0, math.max(4.0, width - tooltipWidth - 4))
                  .toDouble();
          return Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) =>
                    _select(details.localPosition.dx, width, start, end),
                onHorizontalDragUpdate: (details) =>
                    _select(details.localPosition.dx, width, start, end),
                child: CustomPaint(
                  size: Size(width, 320),
                  painter: _CumulativePainter(
                    widget.points,
                    maxY,
                    selected,
                    start,
                    end,
                    widget.stepped,
                  ),
                ),
              ),
              Positioned(
                top: 27,
                left: tooltipLeft,
                child: IgnorePointer(
                  child: SizedBox(
                    width: tooltipWidth,
                    child: Text(
                      '${(point.minute ~/ 60).toString().padLeft(2, '0')}:${(point.minute % 60).toString().padLeft(2, '0')}\n${number.format(point.total)} ${widget.unit}',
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
                    for (var i = 5; i >= 0; i--)
                      Text(
                        number.format(tick * i),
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

class _CumulativePainter extends CustomPainter {
  const _CumulativePainter(
    this.points,
    this.maxY,
    this.selected,
    this.start,
    this.end,
    this.stepped,
  );
  final List<ActivityCumulativePoint> points;
  final int maxY;
  final int selected;
  final int start;
  final int end;
  final bool stepped;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 30.0, bottom = 300.0;
    final grid = Paint()
      ..color = const Color(0x20FFFFFF)
      ..strokeWidth = 1;
    for (var i = 0; i <= 5; i++) {
      final y = bottom - (bottom - top) * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final firstHour = (start / 60).ceil();
    for (var hour = firstHour; hour * 60 <= end; hour += 2) {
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
    Offset offset(ActivityCumulativePoint point) => Offset(
      size.width * (point.minute - start) / (end - start),
      bottom - (bottom - top) * point.total / maxY,
    );
    // Include the last known value before the visible window. It is observed,
    // rather than a fabricated zero at the left edge.
    final visible = <ActivityCumulativePoint>[];
    ActivityCumulativePoint? preceding;
    for (final point in points) {
      if (point.minute < start) {
        preceding = point;
      } else if (point.minute <= end) {
        visible.add(point);
      }
    }
    if (preceding != null) {
      visible.insert(0, ActivityCumulativePoint(start, preceding.total));
    }
    if (visible.isEmpty) return;
    final first = offset(visible.first);
    final line = Path()..moveTo(first.dx, first.dy);
    var previous = first;
    for (final point in visible.skip(1)) {
      final next = offset(point);
      if (stepped) line.lineTo(next.dx, previous.dy);
      line.lineTo(next.dx, next.dy);
      previous = next;
    }
    final last = offset(visible.last);
    final area = Path.from(line)
      ..lineTo(last.dx, bottom)
      ..lineTo(first.dx, bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = const Color(0x16FFFFFF));
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final marker = offset(points[selected]);
    if (marker.dx >= 0 && marker.dx <= size.width) {
      canvas.drawLine(
        Offset(marker.dx, top),
        Offset(marker.dx, bottom),
        Paint()
          ..color = AppColors.textPrimary
          ..strokeWidth = 1,
      );
      canvas.drawCircle(marker, 5, Paint()..color = const Color(0xFF95C3FF));
      canvas.drawCircle(
        marker,
        5,
        Paint()
          ..color = AppColors.textPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CumulativePainter old) =>
      old.points != points ||
      old.maxY != maxY ||
      old.selected != selected ||
      old.start != start ||
      old.end != end ||
      old.stepped != stepped;
}
