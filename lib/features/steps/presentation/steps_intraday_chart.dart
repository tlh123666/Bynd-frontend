import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../design_system/tokens/app_colors.dart';
import '../../../design_system/tokens/app_health_style.dart';
import '../../../design_system/tokens/app_steps_style.dart';
import '../../../l10n/app_localizations_context.dart';

class StepsIntradayChart extends StatefulWidget {
  const StepsIntradayChart({required this.points, super.key});

  /// Cumulative values keyed by the end minute of a measured bucket.
  final Map<int, int> points;

  @override
  State<StepsIntradayChart> createState() => _StepsIntradayChartState();
}

class _StepsIntradayChartState extends State<StepsIntradayChart> {
  static const _widthPerBucket = 9.0;
  late final ScrollController _scroll;
  late int _minute;

  int get _end => widget.points.keys.reduce(math.max);

  @override
  void initState() {
    super.initState();
    _minute = _end;
    _scroll = ScrollController(initialScrollOffset: _end / 10 * _widthPerBucket)
      ..addListener(_updateMinute);
  }

  void _updateMinute() {
    final minute = ((_scroll.offset / _widthPerBucket).round() * 10).clamp(
      0,
      _end,
    );
    if (minute != _minute) setState(() => _minute = minute);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat.decimalPattern(locale);
    ({String time, String label}) describe(int minute) {
      final hour = minute ~/ 60;
      final time = hour == 24
          ? '24:00'
          : MaterialLocalizations.of(context).formatTimeOfDay(
              TimeOfDay(hour: hour, minute: minute % 60),
              alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                context,
              ),
            );
      final count = widget.points[minute];
      return (
        time: time,
        label: count == null
            ? l.stepsNoInterval
            : l.stepsUpToHere(number.format(count)),
      );
    }

    String semanticsValue(int minute) {
      final point = describe(minute);
      return '${point.time} · ${point.label}';
    }

    final (:time, :label) = describe(_minute);
    final value = widget.points[_minute];
    final graphMax = widget.points.values.reduce(math.max);
    final divided = math.max(1, graphMax / 4);
    final magnitude = math
        .pow(10, (math.log(divided) / math.ln10).floor())
        .toDouble();
    final spacing = [1, 2, 2.5, 5, 10]
        .map((value) => value * magnitude)
        .firstWhere((value) => value >= divided)
        .ceil();
    final ceiling = spacing * 4;

    return Semantics(
      slider: true,
      excludeSemantics: true,
      label: l.stepsChart,
      value: '$time · $label',
      onIncrease: _minute < _end ? () => _move(1) : null,
      increasedValue: _minute < _end ? semanticsValue(_minute + 10) : null,
      onDecrease: _minute > 0 ? () => _move(-1) : null,
      decreasedValue: _minute > 0 ? semanticsValue(_minute - 10) : null,
      child: SizedBox(
        height: AppStepsStyle.chartHeight,
        child: Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    CustomPaint(
                      size: Size(box.maxWidth, AppStepsStyle.chartHeight),
                      painter: const _StepGrid(),
                    ),
                    SingleChildScrollView(
                      controller: _scroll,
                      scrollDirection: Axis.horizontal,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (tap) {
                          final offset =
                              (tap.localPosition.dx - box.maxWidth / 2).clamp(
                                0.0,
                                _scroll.position.maxScrollExtent,
                              );
                          _scroll.jumpTo(offset);
                        },
                        child: CustomPaint(
                          size: Size(
                            box.maxWidth + _end / 10 * _widthPerBucket,
                            AppStepsStyle.chartHeight,
                          ),
                          painter: _StepTrack(
                            points: widget.points,
                            center: box.maxWidth / 2,
                            max: ceiling,
                            end: _end,
                          ),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: CustomPaint(
                        size: Size(box.maxWidth, AppStepsStyle.chartHeight),
                        painter: _StepCursor(value, ceiling),
                      ),
                    ),
                    Positioned(
                      top: 71,
                      left: 12,
                      width: math.max(0, box.maxWidth / 2 - 22),
                      child: IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(time, style: AppHealthStyle.small),
                            Text(
                              label,
                              textAlign: TextAlign.end,
                              style: AppHealthStyle.small,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 45,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (var tick = 0; tick <= 4; tick++)
                    Positioned(
                      top: _plotTop + tick * (_plotBottom - _plotTop) / 4 - 14,
                      right: 2,
                      child: Text(
                        number.format((4 - tick) * spacing),
                        style: AppHealthStyle.legend,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _move(int by) {
    final next = (_minute + 10 * by).clamp(0, _end);
    if (_scroll.hasClients) _scroll.jumpTo(next / 10 * _widthPerBucket);
  }
}

const _plotTop = 64.0;
const _plotBottom = AppStepsStyle.chartHeight - 18;

double _stepY(int value, int max) =>
    _plotBottom - value / max * (_plotBottom - _plotTop);

class _StepGrid extends CustomPainter {
  const _StepGrid();

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index <= 4; index++) {
      final y = _plotTop + index * (_plotBottom - _plotTop) / 4;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = index == 4
              ? AppStepsStyle.chartBaseline
              : AppStepsStyle.chartGrid,
      );
    }
  }

  @override
  bool shouldRepaint(_StepGrid oldDelegate) => false;
}

class _StepTrack extends CustomPainter {
  const _StepTrack({
    required this.points,
    required this.center,
    required this.max,
    required this.end,
  });

  final Map<int, int> points;
  final double center;
  final int max, end;
  double _x(int minute) =>
      center + minute / 10 * _StepsIntradayChartState._widthPerBucket;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = AppStepsStyle.chartGrid;
    for (var hour = 0; hour <= end ~/ 60; hour++) {
      final x = _x(hour * 60);
      canvas.drawLine(Offset(x, 42), Offset(x, _plotBottom), grid);
      if (hour.isOdd) continue;
      final label = TextPainter(
        text: TextSpan(
          text: '${hour.toString().padLeft(2, '0')}h',
          style: AppHealthStyle.legend,
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(x - label.width / 2, 19));
      label.dispose();
    }

    final line = Paint()
      ..color = AppStepsStyle.chartLine
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = AppStepsStyle.chartFill;
    Offset? previous;
    int? previousMinute;
    for (final minute in points.keys.toList()..sort()) {
      final point = Offset(_x(minute), _stepY(points[minute]!, max));
      final last = previous;
      if (last != null && minute - previousMinute! == 10) {
        final area = Path()
          ..moveTo(last.dx, _plotBottom)
          ..lineTo(last.dx, last.dy)
          ..lineTo(point.dx, point.dy)
          ..lineTo(point.dx, _plotBottom)
          ..close();
        canvas.drawPath(area, fill);
        canvas.drawLine(last, point, line);
      } else {
        canvas.drawCircle(point, 1.8, Paint()..color = AppStepsStyle.chartLine);
      }
      previous = point;
      previousMinute = minute;
    }
  }

  @override
  bool shouldRepaint(_StepTrack oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.max != max ||
      oldDelegate.center != center;
}

class _StepCursor extends CustomPainter {
  const _StepCursor(this.value, this.max);
  final int? value;
  final int max;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    canvas.drawLine(
      Offset(x, 59),
      Offset(x, _plotBottom),
      Paint()..color = AppColors.textPrimary,
    );
    if (value case final count?) {
      final center = Offset(x, _stepY(count, max));
      canvas.drawCircle(center, 5.3, Paint()..color = AppColors.textPrimary);
      canvas.drawCircle(center, 4, Paint()..color = AppStepsStyle.chartMarker);
    }
  }

  @override
  bool shouldRepaint(_StepCursor oldDelegate) =>
      oldDelegate.value != value || oldDelegate.max != max;
}
