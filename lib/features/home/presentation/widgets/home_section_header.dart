import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    required this.title,
    required this.iconAsset,
    this.onViewAll,
    this.onCustomize,
    super.key,
  });

  final String title;
  final String iconAsset;
  final VoidCallback? onViewAll, onCustomize;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppHomeStyle.gutter),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Tooltip(
              message: onCustomize == null ? '' : context.l10n.homeCustomize,
              triggerMode: TooltipTriggerMode.manual,
              child: InkWell(
                onTap: onCustomize,
                borderRadius: BorderRadius.circular(AppHomeStyle.radius),
                child: Row(
                  children: [
                    AppSvgIcon(
                      iconAsset,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 9),
                    Expanded(child: Text(title, style: AppHomeStyle.section)),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onViewAll != null)
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.only(left: 8),
              foregroundColor: AppColors.textSecondary,
              textStyle: AppHomeStyle.label,
            ),
            child: Text(context.l10n.homeAllSignals),
          ),
      ],
    ),
  );
}
