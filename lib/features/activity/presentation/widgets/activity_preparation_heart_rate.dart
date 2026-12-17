import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/models/activity_workout_heart_rate_sample.dart';

/// Recent synced reading only. The live workout owns the BLE measurement.
class ActivityPreparationHeartRate extends StatefulWidget {
  const ActivityPreparationHeartRate({
    this.compactUnavailable = false,
    this.deviceSerial,
    this.client,
    super.key,
  });

  final bool compactUnavailable;
  final String? deviceSerial;
  final ApiClient? client;

  @override
  State<ActivityPreparationHeartRate> createState() => _PreviewState();
}

class _PreviewState extends State<ActivityPreparationHeartRate> {
  ActivityWorkoutHeartRateSample? _reading;
  Timer? _expiry;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(ActivityPreparationHeartRate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.deviceSerial != oldWidget.deviceSerial) {
      _expiry?.cancel();
      _reading = null;
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final serial = widget.deviceSerial;
    if (serial == null || serial.isEmpty) return;
    try {
      final data = await (widget.client ?? ApiClient.configured()).request(
        'GET',
        ApiEndpoints.latestHeartRate,
        responseTimeout: const Duration(seconds: 5),
      );
      if (!mounted || generation != _generation) return;
      final raw = data['sample'];
      if (raw is! Map ||
          raw['deviceSerial'] != serial ||
          raw['context'] != 'continuous') {
        return;
      }
      final sample = ActivityWorkoutHeartRateSample.fromJson(raw);
      if (sample == null) return;
      final age = DateTime.now().toUtc().difference(sample.measuredAt);
      const window = Duration(minutes: 5);
      if (age.isNegative || age >= window) return;
      setState(() => _reading = sample);
      _expiry = Timer(window - age, () => setState(() => _reading = null));
    } catch (_) {
      // A missing preview never blocks starting a workout.
    }
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final compactUnavailable = widget.compactUnavailable;
    final sample = _reading;
    final label = sample == null
        ? s.activityHeartUnavailable
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(sample.measuredAt.toLocal()),
          );
    return Semantics(
      label: sample == null
          ? label
          : '${s.liveHeart} ${sample.bpm} bpm · $label',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(
              compactUnavailable ? 340.0 : 290.0,
              math.min(constraints.maxWidth, constraints.maxHeight * 320 / 300),
            );
            return Center(
              child: SizedBox(
                key: const ValueKey('preparation-heart-rate'),
                width: width,
                height: width * 300 / 320,
                child: CustomPaint(
                  painter: const HeartRateRingPainter(),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.favorite_border,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              if (!compactUnavailable) const SizedBox(width: 6),
                              if (!compactUnavailable)
                                Text(
                                  s.liveHeart,
                                  style: AppTypography.kicker.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            sample?.bpm.toString() ?? '—',
                            style: AppTypography.signalValue.copyWith(
                              fontSize: compactUnavailable ? 72 : 104,
                              letterSpacing: -3.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            sample == null ? label : 'bpm · $label',
                            style: AppTypography.caption.copyWith(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class HeartRateRingPainter extends CustomPainter {
  const HeartRateRingPainter({
    this.progress,
    this.marker = AppColors.textSecondary,
  });
  final double? progress;
  final Color marker;

  @override
  void paint(Canvas canvas, Size size) {
    // Keep the ring as presentation only; do not place a marker without a reading.
    canvas.save();
    canvas.scale(size.width / 320, size.height / 300);
    const center = Offset(160, 160);
    const radius = 132.0;
    final ring = Paint()
      ..color = const Color(0x1fffffff)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      135 * math.pi / 180,
      270 * math.pi / 180,
      false,
      ring,
    );
    if (progress != null) {
      final angle = (135 + 270 * progress!.clamp(0, 1)) * math.pi / 180;
      final point = center + Offset.fromDirection(angle, radius);
      canvas.drawCircle(point, 5.5, Paint()..color = AppColors.textPrimary);
      canvas.drawCircle(point, 4, Paint()..color = marker);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant HeartRateRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.marker != marker;
}
