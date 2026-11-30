import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import 'mapa_content.dart';

/// 健康面板 Mapa 摘要卡里的迷你散点预览（原型的趋势散点 + 终点高亮）。
class MapaScatterPreview extends StatelessWidget {
  const MapaScatterPreview({required this.points, super.key});

  final List<Offset> points;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    width: double.infinity,
    child: CustomPaint(painter: _ScatterPainter(points)),
  );
}

class _ScatterPainter extends CustomPainter {
  const _ScatterPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final w = size.width;
    final h = size.height;
    Offset project(Offset p) => Offset(p.dx * w, (1 - p.dy) * (h - 8) + 4);

    final guide = Paint()
      ..color = AppColors.glassBorderStrong
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, h - 2), Offset(w, h - 2), guide);

    final line = Paint()
      ..color = AppColors.sage.withValues(alpha: 0.38)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final p = project(points[i]);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, line);

    final dot = Paint()..color = AppColors.textHalf;
    for (final p in points) {
      canvas.drawCircle(project(p), 2.2, dot);
    }

    final last = project(points.last);
    canvas.drawCircle(
      last,
      7,
      Paint()..color = AppColors.sage.withValues(alpha: 0.22),
    );
    canvas.drawCircle(last, 3.4, Paint()..color = AppColors.sage);
  }

  @override
  bool shouldRepaint(_ScatterPainter old) => old.points != points;
}

/// 「Só a pulseira vê」的双轴折线图：呼吸率 + 皮温，带个人正常范围与
/// 症状前/症状中的高亮区间（原型 z6 组件）。
class MapaDualAxisChart extends StatelessWidget {
  const MapaDualAxisChart({required this.signal, required this.copy, super.key});

  final MapaEarlySignal signal;
  final MapaCopy copy;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 168,
        width: double.infinity,
        child: CustomPaint(painter: _DualAxisPainter(signal, copy)),
      ),
      const SizedBox(height: AppSpacing.xs),
      Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _LegendDot(color: AppColors.sage, label: copy.t('earlyLegendResp')),
                _LegendDot(
                  color: AppColors.signalAttention,
                  label: copy.t('earlyLegendTemp'),
                ),
                _LegendDot(color: AppColors.rose, label: copy.t('earlySymptom')),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
      ),
    ],
  );
}

class _DualAxisPainter extends CustomPainter {
  const _DualAxisPainter(this.signal, this.copy);

  final MapaEarlySignal signal;
  final MapaCopy copy;

  @override
  void paint(Canvas canvas, Size size) {
    final points = signal.points;
    if (points.length < 2) return;
    const left = 8.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 22.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;

    double xAt(int i) => left + (i / (points.length - 1)) * w;
    double yResp(double v) {
      const lo = 13.0;
      const hi = 18.5;
      return top + h - ((v - lo) / (hi - lo)).clamp(0.0, 1.0) * h;
    }

    double yTemp(double v) {
      const lo = 33.4;
      const hi = 35.6;
      return top + h - ((v - lo) / (hi - lo)).clamp(0.0, 1.0) * h;
    }

    // 呼吸率个人正常范围带。
    final band = Paint()..color = AppColors.sage.withValues(alpha: 0.08);
    canvas.drawRect(
      Rect.fromLTRB(
        left,
        yResp(signal.respirationRange.$2),
        left + w,
        yResp(signal.respirationRange.$1),
      ),
      band,
    );

    // 症状前 → 症状中的窗口。
    final window = Paint()..color = AppColors.rose.withValues(alpha: 0.07);
    canvas.drawRect(
      Rect.fromLTRB(
        xAt(signal.onsetIndex),
        top,
        xAt(signal.symptomIndex),
        top + h,
      ),
      window,
    );

    final grid = Paint()
      ..color = AppColors.glassBorderStrong
      ..strokeWidth = 1;
    canvas.drawLine(Offset(left, top + h), Offset(left + w, top + h), grid);

    Path curve(double Function(MapaSignalPoint) value, double Function(double) y) {
      final path = Path();
      for (var i = 0; i < points.length; i++) {
        final p = Offset(xAt(i), y(value(points[i])));
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      return path;
    }

    final respPaint = Paint()
      ..color = AppColors.sage
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final tempPaint = Paint()
      ..color = AppColors.signalAttention
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(curve((p) => p.respiration, yResp), respPaint);
    canvas.drawPath(curve((p) => p.skinTemp, yTemp), tempPaint);

    // 症状起点标记。
    final symptom = Offset(xAt(signal.symptomIndex), top + h);
    canvas.drawCircle(
      Offset(xAt(signal.symptomIndex), yResp(points[signal.symptomIndex].respiration)),
      4.5,
      Paint()..color = AppColors.rose,
    );
    canvas.drawCircle(
      Offset(xAt(signal.onsetIndex), yResp(points[signal.onsetIndex].respiration)),
      4,
      Paint()..color = AppColors.sage,
    );

    // 隔点日期标签。
    for (var i = 0; i < points.length; i += 3) {
      final painter = TextPainter(
        text: TextSpan(
          text: points[i].day,
          style: const TextStyle(fontSize: 9, color: AppColors.textDim),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(xAt(i) - painter.width / 2, top + h + 5));
    }
    final marker = TextPainter(
      text: TextSpan(
        text: '↑',
        style: TextStyle(fontSize: 11, color: AppColors.rose),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    marker.paint(canvas, Offset(symptom.dx - marker.width / 2, top + h - 14));
  }

  @override
  bool shouldRepaint(_DualAxisPainter old) =>
      old.signal.points != signal.points || old.copy.lang != copy.lang;
}
