import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Side menu measurements from the reference's .ml rules.
abstract final class AppSideMenuStyle {
  static const widthFactor = .7;
  static const blurSigma = 14.0;
  static const saturation = 1.5;
  static const panelRadius = BorderRadius.only(
    topRight: Radius.circular(28),
    bottomRight: Radius.circular(28),
  );
  static const cardRadius = BorderRadius.all(Radius.circular(18));

  static const label = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.2,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );
  static const groupTitle = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 13 / 11,
    letterSpacing: 1.54,
    color: AppColors.textSecondary,
  );
  static const deviceCaption = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 15 / 13,
    letterSpacing: 0,
    color: AppColors.textHalf,
  );
}
