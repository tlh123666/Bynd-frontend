import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../theme/app_button_styles.dart';
import 'app_icon.dart';
import 'app_loading.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

enum AppButtonSize { small, regular }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.regular,
    this.iconAsset,
    this.trailingIcon,
    this.loading = false,
    this.expanded = false,
    this.wrapLabel = false,
    this.disabledBackgroundColor,
    this.disabledForegroundColor,
    this.height,
    this.horizontalPadding = AppSpacing.lg,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final String? iconAsset;
  final IconData? trailingIcon;
  final bool loading;
  final bool expanded;
  final bool wrapLabel;
  final Color? disabledBackgroundColor;
  final Color? disabledForegroundColor;
  final double? height;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final height =
        this.height ??
        (size == AppButtonSize.small
            ? AppSizes.buttonSmall
            : AppSizes.buttonRegular);
    final foreground = switch (variant) {
      AppButtonVariant.primary || AppButtonVariant.danger => AppColors.onAction,
      _ => AppColors.textPrimary,
    };
    final contentColor = loading || onPressed == null
        ? (disabledForegroundColor ?? AppColors.textDim)
        : foreground;
    final baseStyle = switch (variant) {
      AppButtonVariant.primary => AppButtonStyles.filled,
      AppButtonVariant.danger => AppButtonStyles.danger,
      AppButtonVariant.secondary => AppButtonStyles.outlined,
      AppButtonVariant.ghost => AppButtonStyles.text,
    };
    final style = baseStyle.copyWith(
      backgroundColor: disabledBackgroundColor == null
          ? null
          : WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? disabledBackgroundColor
                  : baseStyle.backgroundColor?.resolve(states),
            ),
      foregroundColor: disabledForegroundColor == null
          ? null
          : WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? disabledForegroundColor
                  : baseStyle.foregroundColor?.resolve(states),
            ),
      minimumSize: WidgetStatePropertyAll(Size(0, height)),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: wrapLabel ? AppSpacing.xs : 0,
        ),
      ),
    );
    final content = Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: loading ? 0 : 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (iconAsset != null) ...[
                AppSvgIcon(
                  iconAsset!,
                  size: AppSizes.iconSmall,
                  color: contentColor,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: wrapLabel ? null : 1,
                  overflow: wrapLabel
                      ? TextOverflow.clip
                      : TextOverflow.ellipsis,
                  textAlign: wrapLabel ? TextAlign.center : null,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  trailingIcon,
                  size: 14,
                  color: contentColor.withValues(alpha: .6),
                ),
              ],
            ],
          ),
        ),
        if (loading)
          AppLoadingIndicator(
            size: AppSizes.iconSmall,
            color: contentColor,
            showLabel: false,
          ),
      ],
    );
    final effectiveOnPressed = loading ? null : onPressed;
    final button = switch (variant) {
      AppButtonVariant.primary || AppButtonVariant.danger => FilledButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: content,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: content,
      ),
      AppButtonVariant.ghost => TextButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: content,
      ),
    };
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
