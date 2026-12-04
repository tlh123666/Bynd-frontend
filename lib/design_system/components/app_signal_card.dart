import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_home_style.dart';
import '../tokens/app_typography.dart';
import 'app_icon.dart';

/// Shared metric presentation used by Home and the complete signals list.
class AppSignalCard extends StatelessWidget {
  const AppSignalCard({
    required this.label,
    required this.value,
    required this.iconAsset,
    required this.caption,
    required this.onPressed,
    this.unit = '',
    this.captionColor = AppColors.textMuted,
    this.statusLabel = '',
    this.compact = false,
    super.key,
  });
  final String label, value, iconAsset, caption, unit;
  final Color captionColor;
  final String statusLabel;
  final bool compact;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: compact ? AppHomeStyle.panel : AppColors.signalSurface,
    borderRadius: BorderRadius.circular(
      compact ? AppHomeStyle.radius : AppSizes.signalRadius,
    ),
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(
        compact ? AppHomeStyle.radius : AppSizes.signalRadius,
      ),
      child: Padding(
        padding: compact
            ? const EdgeInsets.fromLTRB(15, 13, 13, 12)
            : const EdgeInsets.fromLTRB(20, 18, 20, 17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppSvgIcon(
                  iconAsset,
                  size: compact ? 14 : 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: compact
                        ? AppHomeStyle.label
                        : AppTypography.signalLabel,
                  ),
                ),
                if (compact)
                  const Icon(
                    Icons.chevron_right,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
            if (!compact) ...[
              const SizedBox(height: 4),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.signalLabel.copyWith(color: captionColor),
              ),
            ],
            const Spacer(),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  text: value,
                  style: compact
                      ? AppHomeStyle.title.copyWith(fontSize: 30, height: 1)
                      : AppTypography.signalValue,
                  children: [
                    if (unit.isNotEmpty)
                      TextSpan(
                        text: ' $unit',
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.geist,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                          color: AppColors.textHalf,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (compact) ...[
              const SizedBox(height: 9),
              if (statusLabel.isNotEmpty)
                Text(
                  statusLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppHomeStyle.kicker.copyWith(color: captionColor),
                ),
              if (caption.isNotEmpty)
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppHomeStyle.label.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ],
        ),
      ),
    ),
  );
}
