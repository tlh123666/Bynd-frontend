import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_typography.dart';
import '../navigation/app_page_transitions.dart';
import 'app_button_styles.dart';

abstract final class AppTheme {
  static final dark = ThemeData(
    useMaterial3: true,
    // 全应用不自动弹出悬浮气泡；Tooltip 文案仍保留给辅助技术读取。
    tooltipTheme: const TooltipThemeData(
      triggerMode: TooltipTriggerMode.manual,
    ),
    fontFamily: AppFontFamilies.geist,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: AppAndroidTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: AppPageTransitionsBuilder(),
        TargetPlatform.windows: AppPageTransitionsBuilder(),
        TargetPlatform.linux: AppPageTransitionsBuilder(),
        TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
      },
    ),
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.action,
      onPrimary: AppColors.onAction,
      primaryContainer: AppColors.surfaceRaised,
      onPrimaryContainer: AppColors.textPrimary,
      secondary: AppColors.brandBlue,
      secondaryContainer: AppColors.surfaceRaised,
      onSecondaryContainer: AppColors.textPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
      outline: AppColors.glassBorder,
    ),
    scaffoldBackgroundColor: AppColors.background,
    filledButtonTheme: FilledButtonThemeData(
      style: AppButtonStyles.filledTheme,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: AppButtonStyles.filled),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: AppButtonStyles.outlined,
    ),
    textButtonTheme: TextButtonThemeData(style: AppButtonStyles.text),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.surfaceRaised,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
    ),
    iconTheme: const IconThemeData(color: AppColors.textPrimary),
    textTheme:
        const TextTheme(
          displayLarge: AppTypography.hero,
          headlineLarge: AppTypography.page,
          headlineMedium: AppTypography.section,
          titleLarge: AppTypography.title,
          titleMedium: AppTypography.label,
          bodyLarge: AppTypography.body,
          bodyMedium: AppTypography.label,
          bodySmall: AppTypography.caption,
          labelLarge: AppTypography.label,
          labelSmall: AppTypography.caption,
        ).apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: false,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: AppBorders.hairline,
    ),
    cardTheme: const CardThemeData(
      color: AppColors.glass,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.cardBorder,
        side: BorderSide(color: AppColors.glassBorder),
      ),
    ),
  );
}
