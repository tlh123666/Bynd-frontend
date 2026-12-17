part of 'activity_share_sheet.dart';

class _ShareCard extends StatelessWidget {
  const _ShareCard({
    required this.data,
    required this.transparent,
    required this.template,
  });
  final ActivityShareData data;
  final bool transparent;
  final int template;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final distance = data.distanceKm;
    final load = num.tryParse(data.load ?? '');
    final level = load == null
        ? '—'
        : load < 35
        ? s.registrationLight
        : load < 55
        ? s.registrationModerate
        : s.registrationHigh;
    final shadow = transparent
        ? const [Shadow(blurRadius: 6, color: Colors.black54)]
        : null;
    TextStyle style(double size, {bool muted = false}) =>
        AppTypography.page.copyWith(
          fontSize: size,
          color: muted ? AppColors.textSecondary : AppColors.textPrimary,
          shadows: shadow,
          fontWeight: muted ? FontWeight.w400 : FontWeight.w300,
        );
    Widget line(String text, TextStyle font) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, style: font),
    );
    // A fixed design surface keeps the 3x PNG independent of screen size.
    return ClipRRect(
      borderRadius: BorderRadius.circular(56 / 3),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!transparent) ...[
            if (template == 0)
              Image.asset(
                'assets/images/activity-track.webp',
                alignment: Alignment.topCenter,
                fit: BoxFit.cover,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: switch (template) {
                    0 => [
                      AppColors.canvas.withValues(alpha: .35),
                      AppColors.canvas.withValues(alpha: .1),
                      AppColors.canvas.withValues(alpha: .92),
                    ],
                    1 => const [
                      Color(0xff24426e),
                      Color(0xff152338),
                      AppColors.canvas,
                    ],
                    _ => const [AppColors.surfaceRaised, AppColors.homeCanvas],
                  },
                ),
              ),
            ),
            if (template == 1)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -.64),
                    radius: .65,
                    colors: [
                      AppColors.sky.withValues(alpha: .22),
                      AppColors.sky.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.sheetGlassBorder),
                borderRadius: BorderRadius.circular(56 / 3),
              ),
            ),
          ],
          Positioned(
            top: 32,
            left: 0,
            right: 0,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/site/logo-bynd.svg',
                height: 46 / 3,
                semanticsLabel: 'BYND',
              ),
            ),
          ),
          if (data.demo)
            Positioned(
              top: 54,
              left: 12,
              right: 12,
              child: line(s.activityShareDemo, style(12, muted: true)),
            ),
          if (template == 1) ...[
            Positioned(
              top: 110,
              left: 40,
              right: 40,
              height: 380 / 3,
              child: data.heartRates.length < 2
                  ? Center(
                      child: line(
                        s.activityHeartUnavailable,
                        style(14, muted: true),
                      ),
                    )
                  : CustomPaint(
                      key: const ValueKey('share-heart-trace'),
                      painter: _ShareTrace(data.heartRates),
                    ),
            ),
            Positioned(
              top: 251,
              left: 16,
              right: 16,
              child: line(
                '${s.activityDetailAverageHeartRate} ${data.averageHeartRate ?? '—'} · ${s.liveMaximum} ${data.maximumHeartRate ?? '—'}',
                style(34 / 3, muted: true),
              ),
            ),
          ],
          if (template == 2) ...[
            Positioned(
              top: 100,
              left: 20,
              right: 20,
              height: 140,
              child: line(data.load ?? '—', style(120)),
            ),
            Positioned(
              top: 234,
              left: 20,
              right: 20,
              child: line(
                level.toUpperCase(),
                style(13).copyWith(
                  color: AppColors.sage,
                  letterSpacing: 2.6,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          Positioned(
            top: template == 0 ? 301 : 287,
            left: 14,
            right: 14,
            child: Column(
              children: [
                line(data.name, style(76 / 3)),
                const SizedBox(height: 5),
                line('${data.date} · ${data.time}', style(34 / 3, muted: true)),
              ],
            ),
          ),
          Positioned(
            top: 390,
            left: 20,
            right: 20,
            child: Row(
              children: [
                if (distance != null)
                  _CardMetric(
                    label: s.activityDistance,
                    value: distance,
                    unit: 'km',
                  )
                else
                  _CardMetric(label: s.liveLoadShort, value: data.load ?? '—'),
                _CardMetric(
                  label: s.activityDetailDuration,
                  value: data.duration,
                ),
                if (distance != null)
                  _CardMetric(
                    label: s.livePace,
                    value: data.pace ?? '—',
                    unit: data.pace == null ? '' : '/km',
                  )
                else
                  _CardMetric(
                    label: s.activityDetailAverageHeartRate,
                    value:
                        data.averageHeartRate?.replaceFirst(' bpm', '') ?? '—',
                    unit: data.averageHeartRate == null ? '' : 'bpm',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareTrace extends CustomPainter {
  const _ShareTrace(this.values);
  final List<int> values;
  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(math.min) - 6, high = values.reduce(math.max) + 6;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y = (high - values[i]) * size.height / (high - low);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffff7a2e)
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ShareTrace oldDelegate) => oldDelegate.values != values;
}

class _CardMetric extends StatelessWidget {
  const _CardMetric({required this.label, required this.value, this.unit = ''});
  final String label, value, unit;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        SizedBox(
          height: 34,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: AppTypography.page.copyWith(
                    fontSize: 88 / 3,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (unit.isNotEmpty)
                  Text(
                    ' $unit',
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: AppTypography.page.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter();
  @override
  void paint(Canvas canvas, Size size) {
    const step = 10.0;
    for (var y = 0; y * step < size.height; y++) {
      for (var x = 0; x * step < size.width; x++) {
        canvas.drawRect(
          Rect.fromLTWH(x * step, y * step, step, step),
          Paint()
            ..color = (x + y).isEven
                ? const Color(0xff24262b)
                : const Color(0xff181b20),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
