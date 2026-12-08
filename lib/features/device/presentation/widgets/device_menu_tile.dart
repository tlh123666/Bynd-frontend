import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/device_models.dart';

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
    // A cached reading from the last session must not be shown once the band
    // drops: "Disconnected · 64%" reads as a live measurement.
    final battery = band?.connected == true
        ? band?.batteryPercent?.clamp(0, 100)
        : null;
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
                          _BatteryIcon(level: battery),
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

class _BatteryIcon extends StatelessWidget {
  const _BatteryIcon({required this.level});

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
