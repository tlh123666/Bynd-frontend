import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';

class BandBatteryIcon extends StatelessWidget {
  const BandBatteryIcon({required this.level, super.key});

  final int level;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 20,
    height: 11,
    child: Stack(
      children: [
        const AppSvgIcon(
          AppSvgAssets.menuBattery,
          width: 20,
          height: 11,
          color: AppColors.textSecondary,
        ),
        Positioned(
          left: 2.5 * 20 / 22,
          top: 2.5 * 11 / 12,
          width: 15.4 * 20 / 22 * level / 100,
          height: 7 * 11 / 12,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.all(Radius.circular(1.3)),
            ),
          ),
        ),
      ],
    ),
  );
}
