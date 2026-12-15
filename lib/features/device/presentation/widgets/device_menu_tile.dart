import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/device_models.dart';
import 'band_battery_icon.dart';

class DeviceMenuTile extends StatelessWidget {
  const DeviceMenuTile({
    required this.device,
    required this.onTap,
    this.loading = false,
    super.key,
  });

  final DeviceSnapshot? device;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final band = device;
    final strings = context.l10n;
    final (
      pair,
      add,
      connected,
      disconnected,
    ) = strings.localeName.startsWith('en')
        ? ('Connect band', 'Add a BYND band', 'Connected', 'Disconnected')
        : (
            'Conectar pulseira',
            'Adicionar uma BYND',
            'Conectada',
            'Desconectada',
          );
    final status = band == null
        ? (loading ? strings.loading : add)
        : (band.connected ? connected : disconnected);
    final battery = band?.connectedBatteryPercent;
    return Semantics(
      button: true,
      child: AppGradientCard(
        onTap: onTap,
        color: AppColors.menuCard,
        borderRadius: AppSideMenuStyle.cardRadius,
        padding: const EdgeInsets.fromLTRB(12, 14, 14, 14),
        child: Row(
          children: [
            Image.asset(
              'assets/images/device-band-mini.png',
              width: 40,
              height: 40,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            band?.modelName ?? pair,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppSideMenuStyle.label,
                          ),
                        ),
                        if (battery != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '$battery%',
                            style: AppSideMenuStyle.deviceCaption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          BandBatteryIcon(level: battery),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      SizedBox.square(
                        dimension: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: band?.connected == true
                                ? AppColors.sage
                                : AppColors.textHalf,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          status,
                          style: AppSideMenuStyle.deviceCaption,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const AppSvgIcon(
              AppSvgAssets.menuNext,
              size: 14,
              color: AppColors.textHalf,
            ),
          ],
        ),
      ),
    );
  }
}
