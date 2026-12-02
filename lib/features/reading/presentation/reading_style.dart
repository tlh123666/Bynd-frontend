import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../domain/reading_article.dart';

abstract final class ReadingStyle {
  static const edge = 16.0;
  static const cardInset = 6.0;
  static const cardHeight = 170.0;
  static const cardRadius = BorderRadius.all(Radius.circular(18));
  static const controlSurface = Color(0x0FFFFFFF);
  static const bodyInk = Color(0xD1F4F5F7);

  static const title = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 26,
    height: 32 / 26,
    letterSpacing: -.2,
    color: AppColors.textPrimary,
  );
  static const section = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 24,
    fontWeight: FontWeight.w300,
    letterSpacing: -.24,
    color: AppColors.textPrimary,
  );
  static const heading = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 20,
    height: 1.3,
    color: AppColors.textPrimary,
  );
  static const summary = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 17,
    height: 1.45,
    color: AppColors.textSecondary,
  );
  static const paragraph = TextStyle(
    fontFamily: AppFontFamilies.geist,
    fontSize: 15,
    height: 1.65,
    color: bodyInk,
  );
  static const label = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 15,
    height: 1.25,
    color: AppColors.textSecondary,
  );
  static const small = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 13,
    color: AppColors.textSecondary,
  );
  static const number = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 30,
    fontWeight: FontWeight.w300,
    letterSpacing: -.6,
    height: 1,
    color: AppColors.textPrimary,
  );

  static const bookIcon = 'assets/icons/site/reading-book.svg';
  static String topicIcon(ReadingTopic topic) =>
      'assets/icons/site/reading-${topic.name}.svg';

  static Color topicColor(ReadingTopic topic) => switch (topic) {
    ReadingTopic.sleep => const Color(0xFF9FB4FF),
    ReadingTopic.recovery => const Color(0xFF8FD6AB),
    ReadingTopic.training => const Color(0xFFF0B37E),
    ReadingTopic.strength => const Color(0xFFE8A0A0),
    ReadingTopic.science => const Color(0xFFC3A6FF),
    ReadingTopic.rhythm => const Color(0xFFF2CF86),
    ReadingTopic.cycle => const Color(0xFFF0A6C8),
    ReadingTopic.mind => const Color(0xFF9FD8E0),
    ReadingTopic.map => const Color(0xFFB9C4FF),
    ReadingTopic.membership => const Color(0xFFE6C98F),
  };
}
