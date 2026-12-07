import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_health_style.dart';

/// Values shared by the step-count overview and its intraday chart.
abstract final class AppStepsStyle {
  static const canvas = Color(0xFF1C1F24);
  static const chartLine = Color(0xFFF2EDE8);
  static const chartFill = Color(0x12F2EDE8);
  static const chartMarker = Color(0xFF9CC4FF);
  static const chartGrid = Color(0x12FFFFFF);
  static const chartBaseline = Color(0x33FFFFFF);
  static const targetPending = Color(0xFFF1D98C);
  static const chartHeight = 340.0;
  static final hero = AppHealthStyle.hero.copyWith(
    height: 1.05,
    fontFeatures: [const FontFeature.tabularFigures()],
  );
  static final unit = AppHealthStyle.small.copyWith(color: AppColors.textMuted);
  static final status = AppHealthStyle.legend.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: 1.45,
  );
}
