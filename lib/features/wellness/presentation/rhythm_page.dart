import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/config/app_config.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../sleep/presentation/pages/sleep_page.dart';
import '../data/wellness_repository.dart';
import 'wellness_page.dart';

class RhythmPage extends StatefulWidget {
  const RhythmPage({
    required this.date,
    this.demo = false,
    this.config,
    super.key,
  });
  final DateTime date;
  final bool demo;
  final AppConfig? config;

  @override
  State<RhythmPage> createState() => _RhythmPageState();
}

class _RhythmPageState extends State<RhythmPage> {
  late final _repo = WellnessRepository(
    config: widget.config,
    demo: widget.demo,
  );

  @override
  void dispose() {
    _repo.dispose();
    super.dispose();
  }

  Future<void> _sleepSettings(Future<void> Function() reload) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SleepPage(
          date: widget.date,
          config: widget.config,
          demo: widget.demo,
          openPreferences: true,
        ),
      ),
    );
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return WellnessPage<RhythmData>(
      title: l.rhythmTitle,
      initialDate: widget.date,
      demo: widget.demo,
      load: _repo.rhythm,
      trailing: (_, reload) => IconButton(
        icon: const Icon(Icons.tune),
        tooltip: l.settings,
        onPressed: () => _sleepSettings(reload),
      ),
      sections: (c, data, date, reload) => [
        _RhythmOverview(data),
        WellnessSection(l.rhythmMainMetrics, [
          AppGradientCard(
            child: Column(
              children: [
                WellnessValue(
                  l.rhythmBedtime,
                  wellnessTime(c, data.night?.bedtime),
                ),
                WellnessValue(
                  l.rhythmMidpoint,
                  wellnessTime(c, data.night?.midpoint),
                ),
                WellnessValue(l.rhythmWake, wellnessTime(c, data.night?.wake)),
                if (data.bedtimeTarget != null)
                  WellnessValue(
                    l.rhythmBedtimeTarget,
                    wellnessTime(c, data.bedtimeTarget),
                  ),
                WellnessValue(
                  data.usualWake ? l.rhythmUsualWake : l.rhythmWakeTarget,
                  wellnessTime(c, data.wake),
                ),
                WellnessValue(
                  l.rhythmRegularity,
                  wellnessNumber(c, data.variability, unit: 'min'),
                ),
              ],
            ),
          ),
        ]),
        if (DateUtils.isSameDay(date, DateTime.now()))
          WellnessDirectionCard(data.direction),
        WellnessSection(l.rhythmRecentNights, [
          if (data.nights.isEmpty)
            Text(l.rhythmNoNight, style: AppHealthStyle.body)
          else
            AppGradientCard(
              child: Column(
                children: [
                  for (final night in data.nights.reversed)
                    _NightRow(
                      night,
                      selected: DateUtils.isSameDay(night.date, date),
                    ),
                ],
              ),
            ),
        ]),
        const SizedBox(height: 18),
        Text(l.rhythmMethod, style: AppHealthStyle.small),
      ],
    );
  }
}

class _RhythmOverview extends StatelessWidget {
  const _RhythmOverview(this.data);
  final RhythmData data;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shift = data.shift;
    final String label = switch (shift) {
      null => l.rhythmShift,
      > 0 => l.rhythmLater,
      < 0 => l.rhythmEarlier,
      _ => l.rhythmStable,
    };
    return AppGradientCard(
      child: Column(
        children: [
          SizedBox(
            height: 210,
            width: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RhythmClock(
                      bedtime: data.night?.bedtime,
                      wake: data.night?.wake,
                      midpoint: data.night?.midpoint,
                      baseline: data.midpoint,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(37),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        wellnessNumber(
                          context,
                          shift,
                          signed: true,
                          unit: 'min',
                        ),
                        textAlign: TextAlign.center,
                        style: AppHealthStyle.value,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppHealthStyle.small,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (data.night == null)
            Text(l.rhythmNoNight, style: AppHealthStyle.body)
          else if (data.night!.partial)
            Text(l.rhythmPartialNight, style: AppHealthStyle.body)
          else if (data.midpoint == null)
            Text(l.rhythmNeedsBaseline, style: AppHealthStyle.body)
          else
            WellnessValue(
              l.rhythmUsualMidpoint,
              wellnessTime(context, data.midpoint),
            ),
          WellnessValue(
            l.rhythmBaselineCount,
            wellnessNumber(context, data.referenceNights),
          ),
        ],
      ),
    );
  }
}

class _NightRow extends StatelessWidget {
  const _NightRow(this.night, {required this.selected});
  final RhythmNight night;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hours = night.asleep ~/ 60, minutes = night.asleep % 60;
    final elapsed = '${hours}h ${minutes.toString().padLeft(2, '0')}';
    final date = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(night.date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(date, style: AppHealthStyle.body)),
              Text(
                elapsed,
                style: AppHealthStyle.body.copyWith(
                  color: selected
                      ? AppHealthStyle.positive
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          Text(
            '${wellnessTime(context, night.bedtime)} – ${wellnessTime(context, night.wake)} · ${night.timezone}',
            style: AppHealthStyle.small,
          ),
          const SizedBox(height: 6),
          _NightTimingBar(night),
          if (night.partial)
            Text(l.rhythmPartialNight, style: AppHealthStyle.small),
        ],
      ),
    );
  }
}

class _NightTimingBar extends StatelessWidget {
  const _NightTimingBar(this.night);
  final RhythmNight night;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const minutesPerDay = 1440;
      const origin = 720;
      final start = (night.bedtime - origin) % minutesPerDay;
      final end = start + (night.wake - night.bedtime) % minutesPerDay;
      final scale = bounds.maxWidth / minutesPerDay;
      final color = night.partial ? AppColors.textMuted : AppHealthStyle.light;
      Widget segment(int left, int duration) => Positioned(
        left: left * scale,
        width: duration * scale,
        height: 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
      return ExcludeSemantics(
        child: SizedBox(
          height: 4,
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: AppHealthStyle.divider),
              ),
              segment(start, math.min(end, minutesPerDay) - start),
              if (end > minutesPerDay) segment(0, end - minutesPerDay),
            ],
          ),
        ),
      );
    },
  );
}

class _RhythmClock extends CustomPainter {
  const _RhythmClock({this.bedtime, this.wake, this.midpoint, this.baseline});
  final int? bedtime, wake, midpoint, baseline;

  double _angle(int minutes) => minutes / 1440 * math.pi * 2 - math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 13;
    final thin = Paint()
      ..color = AppHealthStyle.divider
      ..strokeWidth = 1;
    final band = Paint()
      ..color = AppColors.divider
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    canvas.drawCircle(center, radius, band);
    Offset point(double a, double r) =>
        center + Offset(math.cos(a) * r, math.sin(a) * r);
    for (var h = 0; h < 24; h++) {
      final a = _angle(h * 60);
      canvas.drawLine(
        point(a, radius - 8),
        point(a, radius - (h % 6 == 0 ? 15 : 11)),
        thin,
      );
    }
    if (bedtime case final int start) {
      if (wake case final int end) {
        final elapsed = (end - start) % 1440;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          _angle(start),
          elapsed / 1440 * math.pi * 2,
          false,
          Paint()
            ..color = AppHealthStyle.light
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    if (baseline case final baseline?) {
      canvas.drawCircle(
        point(_angle(baseline), radius),
        4,
        Paint()..color = AppHealthStyle.attention,
      );
    }
    if (midpoint case final midpoint?) {
      canvas.drawCircle(
        point(_angle(midpoint), radius),
        4,
        Paint()..color = AppColors.textPrimary,
      );
    }
  }

  @override
  bool shouldRepaint(_RhythmClock oldDelegate) =>
      bedtime != oldDelegate.bedtime ||
      wake != oldDelegate.wake ||
      midpoint != oldDelegate.midpoint ||
      baseline != oldDelegate.baseline;
}
