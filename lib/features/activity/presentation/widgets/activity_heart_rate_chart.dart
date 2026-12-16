import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 带采样时间的心率；无效值不参与绘制。
class ActivityHeartRateSample {
  const ActivityHeartRateSample(this.time, this.bpm);
  final DateTime time;
  final double bpm;
}

/// 最近十分钟心率图。调用方提供实际采样；空数据不会产生曲线。
class ActivityHeartRateChart extends StatelessWidget {
  const ActivityHeartRateChart({
    required this.samples,
    required this.now,
    this.historyStart,
    this.maxGap = const Duration(seconds: 30),
    super.key,
  });
  final List<ActivityHeartRateSample> samples;
  final DateTime now;
  final DateTime? historyStart;
  final Duration maxGap;
  static const window = Duration(minutes: 10);

  @override
  Widget build(BuildContext context) {
    final start = historyStart ?? now.subtract(window);
    final span = now.difference(start);
    String stamp(DateTime t) =>
        TimeOfDay.fromDateTime(t.toLocal()).format(context);
    final points =
        samples
            .where(
              (point) =>
                  !point.time.isBefore(start) && !point.time.isAfter(now),
            )
            .toList()
          ..sort((a, b) => a.time.compareTo(b.time));
    final valid = points
        .where((point) => point.bpm.isFinite && point.bpm > 0)
        .toList();
    final minBpm = valid.isEmpty
        ? 0.0
        : valid.map((p) => p.bpm).reduce(math.min);
    final maxBpm = valid.isEmpty
        ? 0.0
        : valid.map((p) => p.bpm).reduce(math.max);
    final lower = valid.isEmpty
        ? 0.0
        : math.max(0, (minBpm / 10).floor() * 10 - 10).toDouble();
    final upper = valid.isEmpty
        ? 100.0
        : math.max(lower + 20, (maxBpm / 10).ceil() * 10 + 10).toDouble();
    final axisWidth = math.min(
      80.0,
      30 * MediaQuery.textScalerOf(context).scale(1),
    );
    final labelStyle = AppTypography.caption.copyWith(
      fontSize: 10,
      color: AppColors.textMuted,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 170,
          child: Row(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      key: const ValueKey('heart-chart-grid'),
                      painter: _HeartGridPainter(),
                    ),
                    if (valid.isEmpty)
                      Center(
                        child: Text(
                          context.l10n.liveNoChart,
                          textAlign: TextAlign.center,
                          style: labelStyle,
                        ),
                      )
                    else
                      CustomPaint(
                        key: const ValueKey('heart-chart-trace'),
                        painter: _HeartTracePainter(
                          points,
                          valid.last,
                          start,
                          lower,
                          upper,
                          maxGap,
                          span,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: axisWidth,
                child: valid.isEmpty
                    ? null
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i <= 4; i++)
                            SizedBox(
                              height: 24,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '${(upper - (upper - lower) * i / 4).round()}',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: labelStyle,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: EdgeInsets.only(right: axisWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                historyStart == null
                    ? context.l10n.liveTenMinutesAgo
                    : stamp(start),
                style: labelStyle,
              ),
              Text(
                historyStart == null ? context.l10n.liveChartNow : stamp(now),
                style: labelStyle.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeartGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x303f4a50)
      ..strokeWidth = 1;
    // 只绘制内部网格，避免产生明显的矩形外框。
    for (var i = 0; i <= 4; i++) {
      canvas.drawLine(
        Offset(0, 12 + math.max(0, size.height - 24) * i / 4),
        Offset(size.width, 12 + math.max(0, size.height - 24) * i / 4),
        p,
      );
    }
    for (var i = 1; i < 5; i++) {
      canvas.drawLine(
        Offset(size.width * i / 5, 0),
        Offset(size.width * i / 5, size.height),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeartGridPainter oldDelegate) => false;
}

class _HeartTracePainter extends CustomPainter {
  _HeartTracePainter(
    this.points,
    this.latest,
    this.start,
    this.lower,
    this.upper,
    this.maxGap,
    this.span,
  );
  final List<ActivityHeartRateSample> points;
  final ActivityHeartRateSample latest;
  final DateTime start;
  final Duration span;
  final double lower, upper;
  final Duration maxGap;
  @override
  void paint(Canvas canvas, Size size) {
    Offset position(ActivityHeartRateSample p) => Offset(
      p.time.difference(start).inMicroseconds /
              math.max(1, span.inMicroseconds) *
              math.max(0, size.width - 10) +
          5,
      (1 - (p.bpm - lower) / (upper - lower)) * math.max(0, size.height - 24) +
          12,
    );
    final line = Paint()
      ..color = const Color(0xffeeece8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: .10), Colors.transparent],
      ).createShader(Offset.zero & size);
    // 单个孤立样本也要可见，断连区间不插值。
    final dot = Paint()..color = const Color(0xffeeece8);
    for (var i = 0; i < points.length - 1; i++) {
      final p = points[i];
      if (p.bpm.isFinite &&
          p.bpm > 0 &&
          (i == 0 || p.time.difference(points[i - 1].time) > maxGap) &&
          points[i + 1].time.difference(p.time) > maxGap) {
        canvas.drawCircle(position(p), 2, dot);
      }
    }
    // 保留采样点的真实变化，时间间隔过大时断开，避免虚构缺失数据。
    for (var i = 1; i < points.length; i++) {
      if (!points[i].bpm.isFinite ||
          points[i].bpm <= 0 ||
          !points[i - 1].bpm.isFinite ||
          points[i - 1].bpm <= 0 ||
          points[i].time.difference(points[i - 1].time) > maxGap) {
        continue;
      }
      final a = position(points[i - 1]), b = position(points[i]);
      final dx = (b.dx - a.dx) / 3;
      // 控制点的纵坐标不超出相邻采样，平滑时不会制造虚假峰值。
      final curve = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx + dx, a.dy, b.dx - dx, b.dy, b.dx, b.dy);
      final fill = Path()
        ..moveTo(a.dx, size.height)
        ..lineTo(a.dx, a.dy)
        ..cubicTo(a.dx + dx, a.dy, b.dx - dx, b.dy, b.dx, b.dy)
        ..lineTo(b.dx, size.height)
        ..close();
      canvas.drawPath(fill, fillPaint);
      canvas.drawPath(curve, line);
    }
    final last = position(latest);
    canvas.drawCircle(last, 4, Paint()..color = const Color(0xff9bbef5));
    canvas.drawCircle(
      last,
      4,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant _HeartTracePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.latest != latest ||
      oldDelegate.start != start ||
      oldDelegate.lower != lower ||
      oldDelegate.upper != upper ||
      oldDelegate.span != span ||
      oldDelegate.maxGap != maxGap;
}
