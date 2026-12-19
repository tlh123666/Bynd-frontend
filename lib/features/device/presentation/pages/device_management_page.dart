import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/device_controller.dart';
import '../../application/device_scope.dart';
import '../../domain/device_models.dart';
import 'band_settings_page.dart';
import '../widgets/band_action_confirmation.dart';
import '../widgets/device_connection_scene.dart';
import 'device_firmware_page.dart';
import 'device_information_page.dart';
import 'device_pairing_page.dart';

class DeviceManagementPage extends StatefulWidget {
  const DeviceManagementPage({super.key});
  @override
  State<DeviceManagementPage> createState() => _DeviceManagementPageState();
}

class _DeviceManagementPageState extends State<DeviceManagementPage> {
  int _tab = 0;
  bool _confirming = false;
  void _open(Widget page) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
  Future<void> _confirm(DeviceController controller, BandAction action) async {
    if (_confirming) return;
    _confirming = true;
    try {
      await confirmBandAction(context, controller, action);
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = DeviceScope.of(context);
    final device = controller.device;
    final managingDevice = controller.busy && !controller.syncingHealthHistory;
    return PopScope(
      canPop: !managingDevice,
      child: Scaffold(
        body: AppDetailBackground(
          child: Padding(
            padding: EdgeInsets.only(
              top: math.max(20, MediaQuery.paddingOf(context).top),
            ),
            child: AppLoadingOverlay(
              loading: managingDevice,
              label: bandText(
                context,
                '请稍候…',
                'Please wait…',
                controller.operationLabel ?? 'Aguarde…',
              ),
              child: RefreshIndicator(
                onRefresh: controller.refresh,
                color: AppColors.textPrimary,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _DeviceHeader(
                        onClose: () => Navigator.maybePop(context),
                        onInfo: () => _open(const DeviceInformationPage()),
                      ),
                    ),
                    if (device == null &&
                        controller.loading &&
                        !controller.initialized)
                      SliverFillRemaining(
                        child: Center(
                          child: AppLoadingIndicator(
                            label: bandText(
                              context,
                              '正在加载手环…',
                              'Loading band…',
                              'Carregando pulseira…',
                            ),
                          ),
                        ),
                      )
                    else ...[
                      if (controller.error != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              children: [
                                AppNotice(
                                  kind: AppNoticeKind.error,
                                  message: controller.error!,
                                ),
                                const SizedBox(height: 12),
                                AppButton(
                                  label: bandText(
                                    context,
                                    '重试',
                                    'Retry',
                                    'Tentar novamente',
                                  ),
                                  variant: AppButtonVariant.secondary,
                                  onPressed: controller.refresh,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (device == null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _EmptyDevice(
                            onPair: () => _open(const DevicePairingPage()),
                          ),
                        )
                      else ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _Identity(
                                    label: device.connected
                                        ? bandText(
                                            context,
                                            '已连接',
                                            'CONNECTED TO',
                                            'CONECTADA A',
                                          )
                                        : bandText(
                                            context,
                                            '已配对手环',
                                            'PAIRED BAND',
                                            'PULSEIRA PAREADA',
                                          ),
                                    value: device.displayName,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _Identity(
                                    label: bandText(
                                      context,
                                      '最近同步',
                                      'LAST SYNC',
                                      'ÚLTIMA SINCRONIZAÇÃO',
                                    ),
                                    value: _syncLabel(device.lastSyncedAt),
                                    right: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 22),
                            child: AppUnderlineTabs(
                              labels: [
                                bandText(context, '状态', 'Status', 'Estado'),
                                bandText(context, '高级', 'Advanced', 'Avançada'),
                              ],
                              selectedIndex: _tab,
                              onChanged: (index) =>
                                  setState(() => _tab = index),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: AnimatedSwitcher(
                            duration: AppMotion.enabled(context)
                                ? AppMotion.feedback
                                : Duration.zero,
                            child: _tab == 0
                                ? _DeviceStatus(
                                    key: const ValueKey('status'),
                                    device: device,
                                    isDemo: controller.isDemo,
                                    onPair: () =>
                                        _open(const DevicePairingPage()),
                                  )
                                : _advanced(controller, device),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 40 + MediaQuery.paddingOf(context).bottom,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _advanced(
    DeviceController controller,
    DeviceSnapshot device,
  ) => Padding(
    key: const ValueKey('advanced'),
    padding: const EdgeInsets.fromLTRB(21, 20, 21, 0),
    child: Column(
      children: [
        AppGradientCard(
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _SmallInfo(
                    label: bandText(
                      context,
                      '手环 ID',
                      'Band ID',
                      'ID da pulseira',
                    ),
                    value: device.serialNumber,
                  ),
                ),
                const VerticalDivider(
                  width: 32,
                  color: AppColors.deviceDivider,
                ),
                Expanded(
                  child: _SmallInfo(
                    label: bandText(context, '固件', 'Firmware', 'Firmware'),
                    value:
                        '${device.firmwareVersion.isEmpty ? '—' : device.firmwareVersion}${controller.isDemo ? bandText(context, ' · 已是最新', ' · up to date', ' · atualizado') : ''}',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!controller.isDemo)
          _action(
            bandTitle(context),
            bandText(
              context,
              '自动监测、身体资料与血压校准',
              'Schedules, body profile and BP calibration',
              'Horários, perfil e calibração de pressão',
            ),
            AppSvgAssets.devicePair,
            () => _open(BandSettingsPage(device)),
          ),
        _action(
          bandText(
            context,
            '配对其他手环',
            'Pair another band',
            'Parear outra pulseira',
          ),
          bandText(
            context,
            '连接新手环将替换当前配对的手环。',
            'Connect a new BYND band to replace the current one.',
            'Conecte uma pulseira BYND nova. Ela substitui a que está pareada agora.',
          ),
          AppSvgAssets.devicePair,
          () => _open(const DevicePairingPage()),
        ),
        _action(
          bandText(context, '取消配对', 'Unpair band', 'Desparear a pulseira'),
          bandText(
            context,
            '解除此手环与应用的蓝牙连接。',
            'Remove the Bluetooth link between this band and the app.',
            'Remove a ligação Bluetooth entre esta pulseira e o app.',
          ),
          AppSvgAssets.deviceUnpair,
          () => _confirm(controller, BandAction.unpair),
        ),
        _action(
          context.l10n.deviceFirmwareAction,
          context.l10n.deviceFirmwareActionDescription,
          AppSvgAssets.deviceFirmware,
          () => _open(const DeviceFirmwarePage()),
        ),
        _action(
          bandText(context, '重启手环', 'Restart band', 'Reiniciar a pulseira'),
          bandText(
            context,
            '重启手环，保留数据。',
            'Restart the band and keep your data.',
            'Desliga e liga de novo. Seus dados ficam guardados.',
          ),
          AppSvgAssets.deviceRestart,
          () => _confirm(controller, BandAction.restart),
        ),
        _action(
          bandText(
            context,
            '安全与合规',
            'Safety and compliance',
            'Segurança e normas',
          ),
          bandText(
            context,
            '查看安全信息、认证和保养说明。',
            'Safety, certifications and band care.',
            'Informações de segurança, certificações e cuidados com a pulseira.',
          ),
          AppSvgAssets.deviceSafety,
          () => _open(const DeviceInformationPage(safety: true)),
        ),
        _action(
          context.l10n.deviceEraseTitle,
          context.l10n.deviceEraseDescription,
          AppSvgAssets.deviceErase,
          () => _confirm(controller, BandAction.erase),
          danger: true,
        ),
      ],
    ),
  );
  Widget _action(
    String title,
    String description,
    String icon,
    VoidCallback onTap, {
    bool danger = false,
  }) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: AppActionCard(
      title: title,
      description: description,
      iconAsset: icon,
      onTap: onTap,
      danger: danger,
    ),
  );
  String _syncLabel(DateTime? date) {
    if (date == null) return '—';
    final local = date.toLocal(), now = DateTime.now();
    final day =
        local.year == now.year &&
            local.month == now.month &&
            local.day == now.day
        ? bandText(context, '今天', 'today', 'hoje')
        : '${local.day}/${local.month}';
    return '$day, ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

class _DeviceHeader extends SliverPersistentHeaderDelegate {
  _DeviceHeader({required this.onClose, required this.onInfo});
  final VoidCallback onClose, onInfo;
  @override
  double get minExtent => 52;
  @override
  double get maxExtent => 52;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: overlapsContent
        ? AppColors.profileMiddle.withValues(alpha: .96)
        : Colors.transparent,
    child: AppDetailHeader(
      title: bandText(context, '手环', 'Band', 'Pulseira'),
      onClose: onClose,
      onInfo: onInfo,
    ),
  );
  @override
  bool shouldRebuild(covariant _DeviceHeader oldDelegate) => true;
}

class _Identity extends StatelessWidget {
  const _Identity({
    required this.label,
    required this.value,
    this.right = false,
  });
  final String label, value;
  final bool right;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: right
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.47,
          height: 14 / 10.5,
          color: AppColors.textInactive,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          height: 19 / 15,
        ),
      ),
    ],
  );
}

class _SmallInfo extends StatelessWidget {
  const _SmallInfo({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          color: AppColors.textHalf,
          height: 1.3,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          height: 1.3,
        ),
      ),
    ],
  );
}

class _DeviceStatus extends StatelessWidget {
  const _DeviceStatus({
    required this.device,
    required this.isDemo,
    required this.onPair,
    super.key,
  });
  final DeviceSnapshot device;
  final bool isDemo;
  final VoidCallback onPair;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 30),
    child: Column(
      children: [
        DeviceConnectionScene(connected: device.connected),
        const SizedBox(height: 18),
        Text(
          device.connected
              ? bandText(
                  context,
                  '手环已连接',
                  'BAND CONNECTED',
                  'PULSEIRA CONECTADA',
                )
              : bandText(
                  context,
                  '手环未连接',
                  'BAND DISCONNECTED',
                  'PULSEIRA DESCONECTADA',
                ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.82,
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Text(
            device.connected
                ? isDemo
                      ? bandText(
                          context,
                          '电量 ${device.batteryPercent}%，同步后显示数据。',
                          'Battery ${device.batteryPercent}%. Data appears after sync.',
                          'Bateria em ${device.batteryPercent}%, dura mais uns 3 dias. Os dados chegam ao app a cada 5 minutos.',
                        )
                      : bandText(
                          context,
                          '电量 ${device.batteryPercent ?? '—'}%，同步后显示数据。',
                          'Battery ${device.batteryPercent ?? '—'}%. Data appears after sync.',
                          'Bateria em ${device.batteryPercent ?? '—'}%. Os dados aparecem aqui após a sincronização com a pulseira.',
                        )
                : bandText(
                    context,
                    '请将手环靠近手机并开启蓝牙。',
                    'Bring the band near your phone and turn on Bluetooth.',
                    'Aproxime a pulseira do celular e confira se o Bluetooth está ativado.',
                  ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.menuIcon,
            ),
          ),
        ),
        if (!device.connected)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: AppButton(
              label: bandText(
                context,
                '连接手环',
                'Connect band',
                'Conectar pulseira',
              ),
              variant: AppButtonVariant.secondary,
              onPressed: onPair,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
          child: AppGradientCard(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _Metric(
                      bandText(context, '电量', 'Battery', 'Bateria'),
                      device.connected && device.batteryPercent != null
                          ? '${device.batteryPercent}%'
                          : '—',
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    color: AppColors.deviceDivider,
                  ),
                  Expanded(
                    child: _Metric(
                      bandText(context, '信号', 'Signal', 'Sinal'),
                      !device.connected || device.rssi == null
                          ? '—'
                          : device.rssi! >= -65
                          ? bandText(context, '强', 'Strong', 'Forte')
                          : device.rssi! >= -85
                          ? bandText(context, '中', 'Medium', 'Médio')
                          : bandText(context, '弱', 'Weak', 'Fraco'),
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    color: AppColors.deviceDivider,
                  ),
                  Expanded(
                    child: _Metric(
                      bandText(context, '固件', 'Firmware', 'Firmware'),
                      device.firmwareVersion.isEmpty
                          ? '—'
                          : device.firmwareVersion,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 11.5, color: AppColors.textHalf),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          fontFamily: AppFontFamilies.urbanist,
          fontSize: 24,
          fontWeight: FontWeight.w300,
          height: 1.2,
        ),
      ),
    ],
  );
}

class _EmptyDevice extends StatelessWidget {
  const _EmptyDevice({required this.onPair});
  final VoidCallback onPair;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(22),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/device-band.png',
          height: 200,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 28),
        Text(
          bandText(
            context,
            '连接手环',
            'Connect your band',
            'Sua próxima conexão.',
          ),
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w300),
        ),
        const SizedBox(height: 12),
        Text(
          bandText(
            context,
            '连接 BYND 手环，查看每日健康数据。',
            'Connect your BYND band to track your daily health.',
            'Conecte sua pulseira BYND para acompanhar o corpo, todos os dias.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 28),
        AppButton(
          label: bandText(context, '配对手环', 'Pair band', 'Parear pulseira'),
          expanded: true,
          onPressed: onPair,
        ),
      ],
    ),
  );
}
