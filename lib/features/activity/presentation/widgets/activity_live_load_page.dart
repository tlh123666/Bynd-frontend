part of 'activity_live_dashboard.dart';

class _LoadPage extends StatelessWidget {
  const _LoadPage({required this.time});
  final String time;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.liveLoad.toUpperCase(),
                  style: AppTypography.kicker.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Text('—', style: AppTypography.page.copyWith(fontSize: 42)),
                Text(
                  s.liveNoLoad,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 36),
                SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: const _GridPainter(),
                    child: Center(
                      child: Text(
                        s.liveNoChart,
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _InfoRow(s.liveLoad, '—'),
                _InfoRow(s.liveHeart, '—'),
                _InfoRow(s.liveTime, time),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x18ffffff)
      ..strokeWidth = 1;
    for (var i = 0; i <= 5; i++) {
      canvas.drawLine(
        Offset(0, size.height * i / 5),
        Offset(size.width, size.height * i / 5),
        p,
      );
      canvas.drawLine(
        Offset(size.width * i / 5, 0),
        Offset(size.width * i / 5, size.height),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => false;
}
