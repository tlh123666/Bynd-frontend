import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../domain/community_story.dart';
import 'community_avatar.dart';

const storyWhite = Color(0xFFF4F5F7),
    storyMuted = Color(0xB8F4F5F7),
    storyOrange = Color(0xFFFF6900);
TextStyle storyFont(
  double size, {
  Color color = storyWhite,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: 'Urbanist',
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: 1.3,
);
String storyNumber(num value) =>
    NumberFormat.decimalPattern('pt_BR').format(value.round());
String storySleep(num minutes) =>
    '${minutes.toInt() ~/ 60}h${(minutes.toInt() % 60).toString().padLeft(2, '0')}';
String storyValue(num value, String metric, String unit) =>
    metric.contains('sleep') || unit == 'min' && metric.contains('sono')
    ? storySleep(value)
    : '${storyNumber(value)}${unit.isEmpty ? '' : ' $unit'}';

class StoryVisual extends StatelessWidget {
  const StoryVisual({
    super.key,
    required this.story,
    this.progress = 1,
    this.preview = false,
    this.photoBytes,
    this.onChallenge,
  });
  final CommunityStory story;
  final double progress;
  final bool preview;
  final Uint8List? photoBytes;
  final VoidCallback? onChallenge;
  @override
  Widget build(BuildContext context) {
    final photo =
        photoBytes != null ||
        story.mediaUrl != null ||
        story.kind == 'steps' ||
        story.kind == 'photo';
    final background = story.kind == 'sleep'
        ? const [Color(0xFF1D2C45), Color(0xFF131B29), Color(0xFF0C1016)]
        : const [Color(0xFF262B33), Color(0xFF16191E), Color(0xFF111317)];
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, .6, 1],
              colors: background,
            ),
          ),
        ),
        if (photo && !story.removeBackground) ...[
          if (photoBytes != null)
            Image.memory(photoBytes!, fit: BoxFit.cover)
          else if (story.mediaUrl != null)
            Image.network(
              story.mediaUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(),
            )
          else
            Image.asset(
              'assets/images/community/story-track.webp',
              fit: BoxFit.cover,
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x11000000),
                  Color(0x33000000),
                  Color(0xE6000000),
                ],
                stops: [0, .4, 1],
              ),
            ),
          ),
        ],
        if (preview)
          _preview()
        else
          Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.paddingOf(context).top + 90,
              24,
              102 + MediaQuery.paddingOf(context).bottom,
            ),
            child: story.kind == 'ranking'
                ? _ranking(context)
                : story.kind == 'comparison'
                ? _comparison()
                : story.kind == 'sleep'
                ? _sleep()
                : _steps(),
          ),
      ],
    );
  }

  double get _p => Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
  Widget _k(IconData icon, String label) => Row(
    children: [
      Icon(icon, size: 16, color: storyMuted),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          label.toUpperCase(),
          style: storyFont(
            11,
            color: storyMuted,
            weight: FontWeight.w500,
          ).copyWith(letterSpacing: 1.3),
        ),
      ),
    ],
  );
  Widget _number(String label, String suffix) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Text.rich(
      TextSpan(
        text: label,
        style: storyFont(
          48,
          weight: FontWeight.w300,
        ).copyWith(height: 1.08, letterSpacing: -1),
        children: [
          TextSpan(
            text: suffix.isEmpty ? '' : ' $suffix',
            style: storyFont(15, color: storyMuted),
          ),
        ],
      ),
    ),
  );
  List<Map> get _week =>
      (story.payload['week'] as List? ?? []).whereType<Map>().toList();
  Widget _caption() => story.caption.isEmpty
      ? const SizedBox()
      : Text(
          story.caption,
          style: storyFont(20, weight: FontWeight.w300).copyWith(height: 1.3),
        );
  Widget _sleep() {
    final minutes = story.payload['sleepMinutes'] as num?;
    final stages = (story.payload['stages'] as List? ?? [])
        .whereType<Map>()
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _k(Icons.nightlight_outlined, 'Noite · ${story.payload['date'] ?? ''}'),
        if (!story.hideNumbers)
          _number(minutes == null ? '—' : storySleep(minutes * _p), 'dormidas'),
        const Spacer(),
        SizedBox(
          height: 170,
          width: double.infinity,
          child: stages.isEmpty
              ? Center(
                  child: Text(
                    'Fases do sono indisponíveis',
                    style: storyFont(13, color: storyMuted),
                  ),
                )
              : CustomPaint(
                  painter: StorySleepPainter(
                    stages: stages,
                    progress: progress,
                  ),
                ),
        ),
        const Spacer(),
        _caption(),
        if (!story.hideNumbers)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Row(
              children: [
                _stat('${story.payload['sleepScore'] ?? '—'}', 'Nota da noite'),
                _stat('${story.payload['wakeCount'] ?? '—'}', 'Despertares'),
                _stat('${story.payload['bedtime'] ?? '—'}', 'Deitou'),
              ],
            ),
          ),
      ],
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: storyFont(26, weight: FontWeight.w300)),
        Text(label, style: storyFont(13, color: const Color(0x80F4F5F7))),
      ],
    ),
  );
  Widget _steps() {
    final steps = story.payload['steps'] as num?;
    final goal = story.payload['stepGoal'] as num?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text('BYND', style: storyFont(13).copyWith(letterSpacing: 4)),
        ),
        const Spacer(),
        if (story.kind != 'photo') ...[
          _k(Icons.directions_walk_outlined, 'Passos hoje'),
          if (story.template == 'ring')
            Center(
              child: SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(220, 220),
                      painter: StoryRingChart(
                        value: goal != null && goal > 0 && steps != null
                            ? steps / goal * _p
                            : 0,
                      ),
                    ),
                    if (!story.hideNumbers)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            steps == null ? '—' : storyNumber(steps * _p),
                            style: storyFont(48, weight: FontWeight.w300),
                          ),
                          Text(
                            goal != null && goal > 0 && steps != null
                                ? '${(100 * steps / goal).round()}% da meta'
                                : 'Meta indisponível',
                            style: storyFont(13, color: storyMuted),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          if (story.template != 'ring' && !story.hideNumbers)
            _number(steps == null ? '—' : storyNumber(steps * _p), ''),
          if (story.template == 'week')
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: SizedBox(
                height: 140,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: StoryBarsPainter(
                    values: _week
                        .map((e) => (e['steps'] as num?)?.toDouble())
                        .toList(),
                    progress: progress,
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 16),
        _caption(),
      ],
    );
  }

  Widget _ranking(BuildContext context) {
    final rows = (story.payload['rows'] as List? ?? [])
        .whereType<Map>()
        .toList();
    final maxValue = rows.fold<double>(
      0,
      (v, r) => math.max(v, (r['currentValue'] as num?)?.toDouble() ?? 0),
    );
    final metric = '${story.payload['metric'] ?? ''}',
        unit = '${story.payload['unit'] ?? ''}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _k(
          Icons.emoji_events_outlined,
          '${story.payload['title'] ?? 'Resumo do grupo'}',
        ),
        const SizedBox(height: 14),
        Text(
          metric.contains('sleep') ? 'Como ficou a noite' : 'Como está o time',
          style: storyFont(20, weight: FontWeight.w300),
        ),
        const SizedBox(height: 50),
        if (rows.isEmpty)
          Text(
            'Nenhum participante com progresso compartilhado.',
            style: storyFont(14, color: storyMuted),
          ),
        for (var i = 0; i < rows.length && i < 5; i++)
          SizedBox(
            height: 54,
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '${rows[i]['rank'] ?? i + 1}',
                    style: storyFont(14, color: const Color(0x80F4F5F7)),
                  ),
                ),
                CommunityAvatar(
                  name: '${rows[i]['displayName'] ?? ''}',
                  avatarUrl: rows[i]['avatarUrl'] as String?,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    rows[i]['isMe'] == true
                        ? 'Você'
                        : '${rows[i]['displayName'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: storyFont(14, weight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: maxValue > 0
                          ? ((rows[i]['currentValue'] as num? ?? 0) /
                                    maxValue) *
                                ((progress - i * .035) / .65).clamp(0, 1)
                          : 0,
                      minHeight: 3,
                      color:
                          rows[i]['isMe'] != true &&
                              !rows.take(i).any((r) => r['isMe'] != true)
                          ? storyOrange
                          : const Color(0xB8F4F5F7),
                      backgroundColor: const Color(0x14FFFFFF),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 54,
                  child: Text(
                    storyValue(
                      rows[i]['currentValue'] as num? ?? 0,
                      metric,
                      unit,
                    ),
                    textAlign: TextAlign.right,
                    style: storyFont(15),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _comparison() {
    final a = (story.payload['authorSeries'] as List? ?? [])
        .map((v) => (v as num?)?.toDouble())
        .toList();
    final b = (story.payload['viewerSeries'] as List? ?? [])
        .map((v) => (v as num?)?.toDouble())
        .toList();
    final delta = (story.payload['delta'] as num?) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _k(
          Icons.nightlight_outlined,
          story.payload['metric'] == 'steps'
              ? 'Semana · passos'
              : 'Duelo da semana · média de sono',
        ),
        _number(
          storyNumber(delta.abs() * _p),
          '${story.payload['metric'] == 'steps' ? 'passos' : 'min'} ${delta >= 0 ? 'na sua frente' : 'atrás de você'}',
        ),
        const Spacer(),
        SizedBox(
          height: 220,
          child: CustomPaint(
            size: Size.infinite,
            painter: StoryComparisonPainter(
              author: a,
              viewer: b,
              progress: progress,
              authorName: story.authorName,
              dates: (story.payload['dates'] as List? ?? [])
                  .map((v) => DateTime.tryParse('$v'))
                  .toList(),
            ),
          ),
        ),
        const Spacer(),
        if (story.caption.isNotEmpty) _caption(),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: onChallenge,
          style: FilledButton.styleFrom(
            backgroundColor: storyWhite,
            foregroundColor: const Color(0xFF14181C),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          ),
          icon: const Icon(Icons.outlined_flag, color: storyOrange, size: 18),
          label: Text(
            'Revanche · 7 dias',
            style: storyFont(13, color: const Color(0xFF14181C)),
          ),
        ),
      ],
    );
  }

  Widget _preview() {
    final value = story.kind == 'sleep'
        ? story.payload['sleepMinutes'] as num?
        : story.payload['steps'] as num?;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'BYND',
              style: storyFont(12).copyWith(letterSpacing: 4),
            ),
          ),
          const Spacer(),
          if (story.kind != 'photo')
            Text(
              story.kind == 'sleep' ? 'SONO' : 'PASSOS HOJE',
              style: storyFont(
                10,
                color: storyMuted,
              ).copyWith(letterSpacing: 1),
            ),
          if (!story.hideNumbers && story.kind != 'photo')
            Text(
              value == null
                  ? '—'
                  : story.kind == 'sleep'
                  ? storySleep(value * _p)
                  : storyNumber(value * _p),
              style: storyFont(
                44,
                weight: FontWeight.w300,
              ).copyWith(height: 1.05, letterSpacing: -1),
            ),
          if (story.template == 'ring')
            SizedBox(
              height: 48,
              child: CustomPaint(
                size: const Size(48, 48),
                painter: StoryRingChart(
                  value: (story.payload['stepGoal'] as num? ?? 0) > 0
                      ? (story.payload['steps'] as num? ?? 0) /
                            (story.payload['stepGoal'] as num) *
                            _p
                      : 0,
                ),
              ),
            ),
          if (story.template == 'week')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SizedBox(
                height: 50,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: StoryBarsPainter(
                    values: _week
                        .map(
                          (e) =>
                              (e[story.kind == 'sleep'
                                          ? 'sleepMinutes'
                                          : 'steps']
                                      as num?)
                                  ?.toDouble(),
                        )
                        .toList(),
                    progress: progress,
                  ),
                ),
              ),
            ),
          if (story.kind == 'sleep')
            SizedBox(
              height: 55,
              child: CustomPaint(
                size: Size.infinite,
                painter: StorySleepPainter(
                  stages: (story.payload['stages'] as List? ?? [])
                      .whereType<Map>()
                      .toList(),
                  progress: progress,
                  labels: false,
                ),
              ),
            ),
          if (story.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                story.caption,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: storyFont(12),
              ),
            ),
        ],
      ),
    );
  }
}

class StoryRingChart extends CustomPainter {
  const StoryRingChart({required this.value});
  final double value;
  @override
  void paint(Canvas c, Size s) {
    final rect = Rect.fromLTWH(4, 4, s.width - 8, s.height - 8);
    c.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi,
      false,
      Paint()
        ..color = const Color(0x28FFFFFF)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    c.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * value.clamp(0, 1),
      false,
      Paint()
        ..color = storyWhite
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(StoryRingChart old) => old.value != value;
}

class StoryBarsPainter extends CustomPainter {
  const StoryBarsPainter({required this.values, required this.progress});
  final List<double?> values;
  final double progress;
  @override
  void paint(Canvas c, Size s) {
    if (values.isEmpty) return;
    final maxValue = values.fold<double>(1, (a, b) => math.max(a, b ?? 0));
    final dx = s.width / values.length;
    for (var i = 0; i < values.length; i++) {
      if (values[i] == null) continue;
      final h =
          (values[i]! / maxValue * (s.height - 20)) *
          Curves.easeOutCubic.transform(
            ((progress - i * .035) / .7).clamp(0, 1),
          );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(dx * i + dx * .4, s.height - 20 - h, dx * .2, h),
          const Radius.circular(4),
        ),
        Paint()
          ..color = i == values.length - 1
              ? storyWhite
              : const Color(0x55FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(StoryBarsPainter old) =>
      old.progress != progress || old.values.toString() != values.toString();
}

class StorySleepPainter extends CustomPainter {
  const StorySleepPainter({
    required this.stages,
    required this.progress,
    this.labels = true,
  });
  final List<Map> stages;
  final double progress;
  final bool labels;
  @override
  void paint(Canvas c, Size s) {
    final left = labels ? 64.0 : 0.0, w = s.width - left, h = s.height / 4;
    final total = stages.fold<num>(
      0,
      (a, b) =>
          math.max(a, (b['offset'] as num? ?? 0) + (b['minutes'] as num? ?? 0)),
    );
    if (total <= 0) return;
    const keys = ['awake', 'rem', 'light', 'deep'],
        names = ['Acordado', 'REM', 'Leve', 'Profundo'];
    for (var i = 0; i < 4; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, i * h + 3, w, h - 6),
          const Radius.circular(7),
        ),
        Paint()..color = const Color(0x0BFFFFFF),
      );
      if (labels) {
        final tp = TextPainter(
          text: TextSpan(
            text: names[i],
            style: storyFont(10, color: const Color(0x80F4F5F7)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, Offset(0, i * h + h / 2 - tp.height / 2));
      }
    }
    c.save();
    c.clipRect(Rect.fromLTWH(left, 0, w * progress.clamp(0, 1), s.height));
    Offset? last;
    for (final stage in stages) {
      final i = keys.indexOf('${stage['stage']}');
      if (i < 0) continue;
      final x = left + (stage['offset'] as num? ?? 0) / total * w,
          bw = (stage['minutes'] as num? ?? 0) / total * w,
          cy = i * h + h / 2;
      if (last != null) {
        c.drawLine(
          last,
          Offset(x, cy),
          Paint()
            ..color = const Color(0x33FFFFFF)
            ..strokeWidth = 1,
        );
      }
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, cy - h * .25, math.max(2, bw - 1), h * .5),
          const Radius.circular(5),
        ),
        Paint()..color = i == 0 ? storyOrange : storyWhite,
      );
      last = Offset(x + bw, cy);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(StorySleepPainter old) =>
      old.progress != progress || old.stages.toString() != stages.toString();
}

class StoryComparisonPainter extends CustomPainter {
  const StoryComparisonPainter({
    required this.author,
    required this.viewer,
    required this.progress,
    required this.authorName,
    this.dates = const [],
  });
  final List<DateTime?> dates;
  final List<double?> author, viewer;
  final double progress;
  final String authorName;
  @override
  void paint(Canvas c, Size s) {
    final values = [...author, ...viewer].whereType<double>().toList();
    if (values.isEmpty) return;
    final lo = values.reduce(math.min) - 5,
        hi = values.reduce(math.max) + 5,
        w = s.width - 55,
        h = s.height - 35;
    final count = math.max(author.length, viewer.length);
    if (count < 2) return;
    Offset point(int i, double v) => Offset(
      10 + i * (w - 10) / (count - 1),
      10 + (hi - v) / (hi - lo) * (h - 20),
    );
    for (var i = 0; i < 3; i++) {
      c.drawLine(
        Offset(0, 10 + i * (h - 20) / 2),
        Offset(s.width, 10 + i * (h - 20) / 2),
        Paint()..color = const Color(0x10FFFFFF),
      );
    }
    void line(List<double?> series, Color color, String label) {
      final path = Path();
      Offset? last;
      for (var i = 0; i < series.length; i++) {
        final value = series[i];
        if (value == null) {
          last = null;
          continue;
        }
        final p = point(i, value);
        if (last == null) {
          path.moveTo(p.dx, p.dy);
        } else {
          final middle = (last.dx + p.dx) / 2;
          path.cubicTo(middle, last.dy, middle, p.dy, p.dx, p.dy);
        }
        last = p;
      }
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final metric in path.computeMetrics()) {
        c.drawPath(
          metric.extractPath(0, metric.length * progress.clamp(0, 1)),
          paint,
        );
      }
      if (last != null && progress > .8) {
        c.drawCircle(last, 3.5, Paint()..color = color);
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: storyFont(11, color: color),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 52);
        tp.paint(c, Offset(last.dx + 8, last.dy - 8));
      }
    }

    line(viewer, const Color(0x99F4F5F7), 'Você');
    line(author, storyOrange, authorName);
    const days = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
    for (var i = 0; i < count; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: i < dates.length && dates[i] != null
              ? days[dates[i]!.weekday - 1]
              : '',
          style: storyFont(10, color: const Color(0x66FFFFFF)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(10 + i * (w - 10) / (count - 1), h + 12));
    }
  }

  @override
  bool shouldRepaint(StoryComparisonPainter old) =>
      old.progress != progress || old.author.toString() != author.toString();
}
