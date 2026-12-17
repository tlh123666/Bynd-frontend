import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import 'activity_effort_scale.dart';

/// 编辑页复用十级强度刻度，缺失值显示未设置而不是示例强度。
class ActivityEditEffortSelector extends StatelessWidget {
  const ActivityEditEffortSelector({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final selected = value;
    final level = selected == null
        ? '—'
        : selected <= 2
        ? s.activityDetailZoneVeryLight
        : selected <= 4
        ? s.registrationLight
        : selected <= 6
        ? s.activityMinutesModerate
        : selected <= 8
        ? s.registrationStrong
        : s.registrationMaximum;
    final color = selected == null
        ? AppColors.textHalf
        : ActivityEffortScale.colors[selected - 1];
    return Column(
      children: [
        Text(
          s.registrationEffort,
          style: AppTypography.kicker.copyWith(
            fontSize: 11,
            color: AppColors.textSecondary,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          selected?.toString() ?? '—',
          style: AppTypography.page.copyWith(fontSize: 24),
        ),
        Text(
          level.toUpperCase(),
          style: AppTypography.caption.copyWith(
            fontSize: 11,
            letterSpacing: 1.2,
            color: color,
          ),
        ),
        const SizedBox(height: 14),
        ActivityEffortScale(
          value: selected ?? 0,
          uniformColor: true,
          onChanged: onChanged,
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(s.activityDetailZoneVeryLight, style: AppTypography.caption),
            Text(s.registrationMaximum, style: AppTypography.caption),
          ],
        ),
      ],
    );
  }
}
