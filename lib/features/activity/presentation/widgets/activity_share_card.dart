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
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!transparent) ...[
            if (template == 0)
              Image.asset(
                'assets/images/activity-track.webp',
                fit: BoxFit.cover,
              )
            else
              ColoredBox(
                color: template == 1
                    ? const Color(0xff1c3549)
                    : const Color(0xff252a30),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x22000000),
                    Color(0x11000000),
                    Color(0xee080b10),
                  ],
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Text(
                  'BYND',
                  style: AppTypography.body.copyWith(
                    letterSpacing: 3,
                    color: Colors.white,
                  ),
                ),
                if (data.demo)
                  Text(
                    s.activityShareDemo,
                    style: AppTypography.caption.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 200,
                        child: Text(
                          data.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: AppTypography.title.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  '${data.date} · ${data.time}',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _CardMetric(label: s.liveLoad, value: data.load ?? '—'),
                    _CardMetric(
                      label: s.activityDetailDuration,
                      value: data.duration,
                    ),
                    _CardMetric(
                      label: s.activityDetailAverageHeartRate,
                      value: data.averageHeartRate ?? '—',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardMetric extends StatelessWidget {
  const _CardMetric({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppTypography.body.copyWith(color: Colors.white),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(
            color: Colors.white70,
            fontSize: 8,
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
