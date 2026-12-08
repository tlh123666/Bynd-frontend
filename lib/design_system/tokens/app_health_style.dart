import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Design tokens from the November health pages and shared chart legend.
abstract final class AppHealthStyle {
  static const canvas = Color(0xFF111519);
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF263440), Color(0xFF182026), canvas],
    stops: [0, .34, 1],
  );
  static const surface = Color(0x0BFFFFFF);
  static const divider = Color(0x12FFFFFF);
  static const glass = Color(0x8C14181E);
  static const positive = Color(0xFF86D4A3);
  static const attention = Color(0xFFECD27C);
  static const low = Color(0xFFEE9A94);
  static const pulse = Color(0xFFFF8A7A);
  static const awake = Color(0xFFEFECE4);
  static const rem = Color(0xFFA99BE6);
  static const light = Color(0xFFD4CDF3);
  static const deep = Color(0xFF6A6EC6);
  static const edge = 16.0;
  static const gap = 14.0;
  static const sectionGap = 36.0;
  static const radius = 18.0;
  static const trendHeight = 293.0;
  static const body = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 15,
    height: 1.5,
    color: AppColors.textSecondary,
  );
  static const small = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 13,
    height: 1.3,
    color: AppColors.textMuted,
  );
  static final rowValue = body.copyWith(fontWeight: FontWeight.w300);
  static const legend = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 11,
    height: 14 / 11,
    color: Color(0x73FFFFFF),
  );
  static const title = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 26,
    height: 1.2,
    color: AppColors.textPrimary,
  );
  static const section = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 20,
    fontWeight: FontWeight.w300,
    color: AppColors.textPrimary,
  );
  static const value = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 30,
    fontWeight: FontWeight.w300,
    letterSpacing: -.5,
    height: 1.1,
    color: AppColors.textPrimary,
  );
  static final hero = value.copyWith(fontSize: 44);
}

abstract final class AppHealthPanelStyle {
  static const base = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF182026), Color(0xFF151B20), AppHealthStyle.canvas],
    stops: [0, .45, 1],
  );
  static const topLight = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xB32C3C4A),
      Color(0x6B24313C),
      Color(0x261C262E),
      Color(0x001C262E),
    ],
    stops: [0, 140 / 380, 260 / 380, 1],
  );
  static const headerHeight = 108.0;
  static const cardHeight = 170.0;
  static const edge = 6.0;
  static const cardGap = 6.0;
  static const titleGap = 14.0;
  static const sectionGap = 36.0;
  static const radius = BorderRadius.all(Radius.circular(18));
  static const cardPadding = EdgeInsets.fromLTRB(14, 16, 14, 15);
  static const surface = Color(0x0BFFFFFF);
  static const pageTitle = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 17,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 24,
    fontWeight: FontWeight.w300,
    letterSpacing: -.24,
    height: 1.2,
    color: AppColors.textPrimary,
  );
  static const label = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 15,
    height: 1.25,
    color: AppColors.textSecondary,
  );
  static const value = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 30,
    fontWeight: FontWeight.w300,
    letterSpacing: -.6,
    height: 1,
    color: AppColors.textPrimary,
  );
  static const unit = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 11,
    color: AppColors.textHalf,
  );
}
