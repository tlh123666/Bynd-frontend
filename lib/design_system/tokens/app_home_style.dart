import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Home's editorial typography and surfaces are shared by the feed sections.
abstract final class AppHomeStyle {
  static const canvas = Color(0xFF111519);
  static const headerScrim = Color(0xE6182026);
  static const feedGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF182026), Color(0xFF151B20), canvas],
    stops: [0, .45, 1],
  );
  static const panel = Color(0x0BFFFFFF);
  static const divider = Color(0x17F4F5F7);
  static const premiumAccent = Color(0xFFFF6900);
  static const menstruation = Color(0xFF724A56);
  static const follicular = Color(0xFF735C52);
  static const ovulation = Color(0xFF656A7A);
  static const luteal = Color(0xFF62588D);
  static const gutter = 22.0;
  static const edge = 8.0;
  static const radius = 18.0;
  static const sectionGap = 32.0;
  static const heroImage = 'assets/images/home-canion.webp';
  static const heroVeil = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x26151B20),
      Colors.transparent,
      Colors.transparent,
      Color(0x4D13181D),
      Color(0xA6111519),
      Color(0xFF151B20),
    ],
    stops: [0, .25, .66, .80, .92, 1],
  );
  static const noticeBorder = BorderSide(color: Color(0x1FFFFFFF));
  static const noticeBlur = 18.0;
  static const noticeGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x6614181E), Color(0x1814181E)],
  );

  static const title = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 30,
    fontWeight: FontWeight.w400,
    letterSpacing: -.3,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  static const section = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 20,
    fontWeight: FontWeight.w400,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 15,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  static final directionBody = body.copyWith(
    fontSize: 17,
    height: 1.55,
    color: const Color(0xB8F4F5F7),
  );
  static final directionTitle = title.copyWith(fontWeight: FontWeight.w300);
  static final directionAction = label.copyWith(
    color: AppColors.textPrimary,
    fontWeight: FontWeight.w500,
  );
  static final noticeTitle = section.copyWith(fontWeight: FontWeight.w300);

  static const label = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 13,
    height: 1.3,
    color: AppColors.textSecondary,
  );

  static const kicker = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.35,
    color: AppColors.textSecondary,
  );
}
