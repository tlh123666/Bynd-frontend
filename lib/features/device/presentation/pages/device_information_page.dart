import 'package:flutter/material.dart';
import '../../../../design_system/components/app_reference_page.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/device_scope.dart';

class DeviceInformationPage extends StatelessWidget {
  const DeviceInformationPage({this.safety = false, super.key});
  final bool safety;
  @override
  Widget build(BuildContext context) {
    if (safety) {
      final l = context.l10n;
      return AppReferencePage(
        title: l.settingsBandSafety,
        body: (inset) => ListView(
          padding: EdgeInsets.fromLTRB(16, inset + 14, 16, 24),
          children: [
            _InfoBlock(l.settingsSafetyCareTitle, l.settingsSafetyCare),
            _InfoBlock(l.settingsSafetyChargingTitle, l.settingsSafetyCharging),
            _InfoBlock(l.settingsYourData, l.settingsSafetyData),
            _InfoBlock(l.settingsSafetyUpdatesTitle, l.settingsSafetyUpdates),
            _InfoBlock(
              l.settingsSafetyRegulatoryTitle,
              l.settingsSafetyRegulatory,
            ),
          ],
        ),
      );
    }
    final controller = DeviceScope.of(context);
    final device = controller.device;
    return Scaffold(
      body: AppDetailBackground(
        child: SafeArea(
          child: Column(
            children: [
              AppDetailHeader(
                title: 'Sobre a pulseira',
                onClose: () => Navigator.maybePop(context),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(22),
                  children: [
                    Center(
                      child: Image.asset(
                        'assets/images/device-band.png',
                        height: 200,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      device?.modelName ?? 'BYND ONE',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppGradientCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ID da pulseira · ${device?.serialNumber ?? '—'}',
                          ),
                          const SizedBox(height: 12),
                          Text('Firmware · ${device?.firmwareVersion ?? '—'}'),
                          const SizedBox(height: 12),
                          Text(
                            'Hardware · ${device?.hardwareRevision.isNotEmpty == true ? device!.hardwareRevision : '—'}',
                          ),
                        ],
                      ),
                    ),
                    if (controller.isDemo)
                      const Padding(
                        padding: EdgeInsets.only(top: 20),
                        child: AppNotice(
                          kind: AppNoticeKind.info,
                          message:
                              'Modo demonstração. Os dados e comandos deste ambiente são simulados e ficam neste dispositivo.',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock(this.title, this.body);
  final String title, body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: AppGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
