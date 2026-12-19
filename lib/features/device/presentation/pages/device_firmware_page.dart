import 'package:flutter/material.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/device_scope.dart';
import '../../domain/device_models.dart';

class DeviceFirmwarePage extends StatefulWidget {
  const DeviceFirmwarePage({super.key});
  @override
  State<DeviceFirmwarePage> createState() => _DeviceFirmwarePageState();
}

class _DeviceFirmwarePageState extends State<DeviceFirmwarePage> {
  bool _started = false;
  bool _checking = true;
  bool _installing = false;
  bool _installed = false;
  bool _canInstall = false;
  FirmwareRelease? _release;
  String? _error;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _check();
      });
    }
  }

  Future<void> _check() async {
    final controller = DeviceScope.of(context);
    setState(() {
      _checking = true;
      _release = null;
      _canInstall = false;
      _error = null;
    });
    try {
      final release = await controller.checkFirmware();
      final canInstall = await controller.supportsOperation(
        DeviceOperationType.firmwareUpdate,
      );
      if (mounted) {
        setState(() {
          _release = release;
          _canInstall = canInstall;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _install() async {
    final release = _release;
    if (release == null || !_canInstall) return;
    final controller = DeviceScope.of(context);
    final l10n = context.l10n;
    if (!await AppConfirmationSheet.show(
      context,
      title: l10n.deviceFirmwareConfirmTitle,
      message: l10n.deviceFirmwareConfirmMessage,
      confirmLabel: l10n.deviceFirmwareInstall,
      note: controller.isDemo ? l10n.deviceHardwareDemoNotice : null,
    )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _installing = true;
      _error = null;
    });
    try {
      await controller.perform(
        DeviceOperationType.firmwareUpdate,
        release: release,
      );
      if (mounted) {
        setState(() {
          _release = null;
          _installed = true;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _installing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = DeviceScope.of(context);
    final l10n = context.l10n;
    final version = controller.device?.firmwareVersion ?? '';
    return PopScope(
      canPop: !_installing,
      child: Scaffold(
        body: AppDetailBackground(
          child: SafeArea(
            child: Column(
              children: [
                AppDetailHeader(
                  title: 'Firmware',
                  onClose: _installing ? null : () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 44),
                        const Center(
                          child: AppSvgIcon(
                            AppSvgAssets.deviceFirmware,
                            size: 56,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          _installing
                              ? l10n.deviceFirmwareInstalling
                              : _checking
                              ? l10n.deviceFirmwareChecking
                              : _error != null
                              ? l10n.deviceFirmwareCheckFailed
                              : _release != null
                              ? l10n.deviceFirmwareNewVersion
                              : _installed
                              ? l10n.deviceFirmwareInstalled
                              : l10n.deviceFirmwareUpToDate,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l10n.deviceFirmwareCurrentVersion(
                            version.isEmpty ? '—' : version,
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 28),
                        if (_checking || _installing)
                          Center(
                            child: AppLoadingIndicator(
                              label: _installing && controller.progress != null
                                  ? '${(controller.progress! * 100).round()}%'
                                  : l10n.deviceFirmwareWait,
                            ),
                          ),
                        if (_error != null)
                          AppNotice(
                            kind: AppNoticeKind.error,
                            message: _error!,
                          ),
                        if (!_checking && !_installing && _release != null) ...[
                          AppGradientCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.deviceFirmwareReleaseVersion(
                                    _release!.version,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _release!.notes,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (_canInstall)
                            AppButton(
                              label: l10n.deviceFirmwareInstall,
                              expanded: true,
                              onPressed: _install,
                            ),
                        ],
                        if (!_checking &&
                            !_installing &&
                            !_canInstall &&
                            _error == null)
                          AppNotice(
                            kind: AppNoticeKind.info,
                            message: l10n.deviceFirmwareInstallUnavailable,
                          ),
                        if (!_checking && !_installing) ...[
                          const SizedBox(height: 16),
                          AppButton(
                            label: l10n.deviceFirmwareRetry,
                            variant: AppButtonVariant.secondary,
                            expanded: true,
                            onPressed: _check,
                          ),
                        ],
                        if (controller.isDemo)
                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Text(
                              l10n.deviceFirmwareDemoNote,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
