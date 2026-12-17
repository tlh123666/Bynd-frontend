import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppAuthStyle {
  static const maxWidth = 520.0;
  static const headline = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 40,
    letterSpacing: -1,
    fontWeight: FontWeight.w600,
    height: 1.12,
    color: AppColors.textPrimary,
  );
  static const title = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.18,
    color: AppColors.textPrimary,
  );
  static final backdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.homeCanvas.withValues(alpha: .28),
      AppColors.homeCanvas.withValues(alpha: .08),
      AppColors.homeCanvas.withValues(alpha: .82),
      AppColors.homeCanvas,
    ],
    stops: const [0, .25, .61, .94],
  );
}
