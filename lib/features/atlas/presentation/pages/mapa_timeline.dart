import 'package:flutter/material.dart';
import '../../application/atlas_scope.dart';

class MapaTimeline extends StatefulWidget {
  const MapaTimeline({
    super.key,
    required this.id,
    required this.label,
    required this.emptyLabel,
  });
  final String id, label, emptyLabel;
  @override
  State<MapaTimeline> createState() => _MapaTimelineState();
}

class _MapaTimelineState extends State<MapaTimeline> {
  Future<Map<String, dynamic>>? request;
  bool initialized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    try {
      request = AtlasScope.of(context).fetchMapaTimeline(widget.id);
    } catch (_) {
      request = null;
    }
  }

  Widget message(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white54, fontSize: 13),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (request == null) return message(widget.emptyLabel);
    return FutureBuilder<Map<String, dynamic>>(
      future: request,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return message(switch (Localizations.localeOf(context).languageCode) {
            'zh' => '图表加载失败，请稍后重试',
            'en' => 'Could not load the chart. Please try again.',
            _ => 'Não foi possível carregar o gráfico. Tente novamente.',
          });
        }
        final raw = snapshot.data?['points'];
        final points = raw is List
            ? raw
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : <Map<String, dynamic>>[];
        if (!points.any((p) => p['target_value'] is num)) {
          return message(widget.emptyLabel);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              key: const Key('mapa-detail-chart'),
              height: 230,
              width: double.infinity,
              child: CustomPaint(painter: _TimelinePainter(points)),
            ),
            const SizedBox(height: 12),
            Text(
              widget.label,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
            Text(switch (Localizations.localeOf(context).languageCode) {
              'zh' => '虚线表示期间缺少记录',
              'en' => 'Dashed lines indicate missing records',
              _ => 'Linha tracejada indica dias sem registro',
            }, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ],
        );
      },
    );
  }
}

class _TimelinePainter extends CustomPainter {
  const _TimelinePainter(this.points);
  final List<Map<String, dynamic>> points;
  @override
  void paint(Canvas canvas, Size size) {
    final values = points
        .map((p) => p['target_value'])
        .whereType<num>()
        .map((n) => n.toDouble())
        .toList();
    if (values.isEmpty) return;
    var maxValue = values.reduce((a, b) => a > b ? a : b);
    if (maxValue <= 0) maxValue = 1;
    maxValue *= 1.15;
    final grid = Paint()
      ..color = const Color(0x20FFFFFF)
      ..strokeWidth = .7;
    for (var i = 0; i <= 5; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      final label = TextPainter(
        text: TextSpan(
          text: (maxValue * (1 - i / 5)).round().toString(),
          style: const TextStyle(fontSize: 10, color: Color(0x88FFFFFF)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(
          size.width - label.width,
          (y - label.height).clamp(0, size.height - label.height),
        ),
      );
    }
    for (var i = 1; i < 6; i++) {
      final x = (size.width - 26) * i / 6;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    final step = points.length > 1
        ? (size.width - 26) / (points.length - 1)
        : 0.0;
    final segments = <List<Offset>>[];
    var segment = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final value = points[i]['target_value'];
      if (value is! num) {
        if (segment.isNotEmpty) segments.add(segment);
        segment = <Offset>[];
        continue;
      }
      segment.add(
        Offset(
          i * step,
          size.height * (1 - (value.toDouble() / maxValue).clamp(0, 1)),
        ),
      );
    }
    if (segment.isNotEmpty) segments.add(segment);
    // Dashed bridges show the interval between recorded measurements without
    // suggesting that the missing days have measured values.
    final bridge = Paint()
      ..color = const Color(0x88F4F5F7)
      ..strokeWidth = 1;
    for (var i = 1; i < segments.length; i++) {
      final a = segments[i - 1].last, b = segments[i].first;
      final distance = (b - a).distance;
      if (distance == 0) continue;
      for (double d = 0; d < distance; d += 7) {
        canvas.drawLine(
          Offset.lerp(a, b, d / distance)!,
          Offset.lerp(a, b, ((d + 4) / distance).clamp(0, 1))!,
          bridge,
        );
      }
    }
    for (final line in segments) {
      if (line.length == 1) {
        canvas.drawCircle(
          line.first,
          2,
          Paint()..color = const Color(0xFFF4F5F7),
        );
        continue;
      }
      final path = Path()..moveTo(line.first.dx, line.first.dy);
      for (final point in line.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      final fill = Path.from(path)
        ..lineTo(line.last.dx, size.height)
        ..lineTo(line.first.dx, size.height)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x38FFFFFF), Color(0x02FFFFFF)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFF4F5F7)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimelinePainter old) => old.points != points;
}
