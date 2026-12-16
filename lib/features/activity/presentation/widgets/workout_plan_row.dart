import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../design_system/design_system.dart';

class WorkoutRowIcon extends StatelessWidget {
  const WorkoutRowIcon.play({super.key})
    : _shape =
          '<circle cx="12" cy="12" r="9" /><path d="M10 8.6v6.8l5.4-3.4z" />';
  const WorkoutRowIcon.plan({super.key})
    : _shape =
          '<path d="M6.5 7v10M17.5 7v10M3.5 9.5v5M20.5 9.5v5M6.5 12h11" />';

  final String _shape;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">$_shape</svg>',
    theme: const SvgTheme(currentColor: AppColors.textSecondary),
    width: 20,
    height: 20,
    excludeFromSemantics: true,
  );
}

class WorkoutPlanRow extends StatelessWidget {
  const WorkoutPlanRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.optionsLabel,
    this.onOptions,
  });
  final Widget icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final String? optionsLabel;
  final ValueChanged<BuildContext>? onOptions;
  @override
  Widget build(BuildContext context) => Container(
    height: 72,
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0x14ffffff))),
    ),
    child: Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            child: Row(
              children: [
                SizedBox(width: 20, child: Center(child: icon)),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.listItem.copyWith(
                          fontFamily: 'Urbanist',
                          fontSize: 15,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontFamily: 'Urbanist',
                          fontSize: 13,
                          height: 1.2,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onOptions != null)
          Semantics(
            label: optionsLabel,
            button: true,
            child: Builder(
              builder: (buttonContext) => IconButton(
                onPressed: () => onOptions!(buttonContext),
                icon: const Icon(
                  Icons.more_horiz,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(right: 14),
            child: Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
      ],
    ),
  );
}
