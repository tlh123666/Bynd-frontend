import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/device_controller.dart';
import '../../application/device_scope.dart';
import '../../domain/device_models.dart';
import 'band_settings_page.dart';

String? pairingFailureMessage(AppLocalizations s, String code) {
  return switch (code) {
    'pair_cancelled' => null,
    'busy' => s.devicePairingBusy,
    'connection_failed' => s.devicePairingConnectionFailed,
    'characteristic_discovery_failed' => s.deviceCharacteristicReadFailed,
    'characteristic_missing' => s.deviceCharacteristicMissing,
    'invalid_reply' => s.deviceInfoInvalid,
    'location_disabled' => s.deviceScanLocationDisabled,
    'unsupported_platform' ||
    'bluetooth_unavailable' => s.deviceBluetoothUnavailable,
    'permission_denied' => s.deviceBluetoothDenied,
    'bluetooth_off' => s.deviceBluetoothOff,
    'service_discovery_failed' => s.deviceServiceDiscoveryFailed,
    'notification_failed' => s.deviceNotificationFailed,
    'unsupported_device' => s.deviceServiceMissing,
    'identity_missing' => s.deviceIdentityFailed,
    'identity_mismatch' => s.deviceIdentityMismatch,
    'connection_timeout' ||
    'operation_timeout' ||
    'device_timeout' => s.devicePairingTimedOut,
    'disconnected' => s.deviceConnectionLost,
    'authentication_required' ||
    'account_changed' ||
    'http_401' => s.authSessionExpired,
    'network_error' || 'request_timeout' => s.authNetworkError,
    'http_409' => s.deviceBindingConflict,
    'telemetry_pending' => s.devicePairedPending,
    'http_400' => s.deviceBindingRejected,
    _ when code.startsWith('http_') || code == 'invalid_response' =>
      s.deviceBindingUnavailable,
    _ => s.deviceConnectionLost,
  };
}

class DevicePairingPage extends StatefulWidget {
  const DevicePairingPage({super.key});
  @override
  State<DevicePairingPage> createState() => _DevicePairingPageState();
}

class _DevicePairingPageState extends State<DevicePairingPage> {
  List<DiscoveredBand> _bands = [];
  bool _scanning = true;
  bool _pairing = false;
  String? _error;
  bool _started = false;
  DeviceController? _controller;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _controller = DeviceScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scan();
    });
  }

  @override
  void dispose() {
    if (_scanning) {
      unawaited(
        _controller?.stopScan().catchError((Object _) {}) ??
            Future<void>.value(),
      );
    }
    super.dispose();
  }

  String? _message(Object error) => pairingFailureMessage(
    context.l10n,
    error is DeviceFailure ? error.code : '',
  );

  Future<void> _scan() async {
    final controller = DeviceScope.of(context);
    setState(() {
      _scanning = true;
      _error = null;
      _bands = [];
    });
    try {
      final bands = await controller.scan();
      if (mounted) setState(() => _bands = bands);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _pair(DiscoveredBand band, DeviceController controller) async {
    if (_pairing) return;
    final l10n = context.l10n;
    final replacing = controller.device;
    if (replacing != null &&
        !await AppConfirmationSheet.show(
          context,
          title: l10n.devicePairingReplaceTitle,
          message: l10n.devicePairingReplaceMessage(
            band.name.isEmpty ? l10n.devicePairingUnnamedDevice : band.name,
          ),
          confirmLabel: l10n.settingsBandNone,
          note: controller.isDemo ? l10n.deviceHardwareDemoNotice : null,
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _pairing = true;
      _error = null;
    });
    try {
      await controller.pair(
        band,
        confirmSkipQuestionnaire: () async {
          if (!mounted) return false;
          final skip = await AppConfirmationSheet.show(
            context,
            title: l10n.deviceQuestionnaireTitle,
            message: l10n.deviceQuestionnaireMessage,
            confirmLabel: l10n.deviceQuestionnaireSkip,
            cancelLabel: l10n.activityCancel,
          );
          return mounted && skip;
        },
      );
      if (mounted) {
        AppNotice.success(
          context,
          controller.isDemo
              ? context.l10n.devicePairingDemoSuccess
              : context.l10n.devicePairingSuccess,
        );
        final device = controller.device;
        if (!controller.isDemo &&
            device != null &&
            device.bindingId != null &&
            device.transportId != null) {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => BandSettingsPage(device)),
          );
          if (!mounted) return;
        }
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      if (error is DeviceFailure && error.code == 'telemetry_pending') {
        AppNotice.success(context, l10n.devicePairedPending);
        Navigator.pop(context, true);
        return;
      }
      setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = DeviceScope.of(context);
    final l10n = context.l10n;
    return PopScope(
      canPop: !_pairing,
      child: Scaffold(
        body: AppDetailBackground(
          child: SafeArea(
            child: Column(
              children: [
                AppDetailHeader(
                  title: l10n.settingsBandNone,
                  onClose: _pairing ? null : () => Navigator.maybePop(context),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Image.asset(
                            'assets/images/device-band.png',
                            height: 180,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          l10n.devicePairingHeadline,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.devicePairingInstructions,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (controller.isDemo) ...[
                          const SizedBox(height: 16),
                          AppNotice(
                            kind: AppNoticeKind.info,
                            message: l10n.devicePairingDemoNotice,
                          ),
                        ],
                        const SizedBox(height: 24),
                        if (_scanning || _pairing)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: AppLoadingIndicator(
                                label: _pairing
                                    ? l10n.devicePairingConnecting
                                    : l10n.devicePairingScanning,
                              ),
                            ),
                          ),
                        if (_error != null) ...[
                          AppNotice(
                            kind: AppNoticeKind.error,
                            message: _error!,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (!_scanning && !_pairing) ...[
                          if (_bands.isEmpty && _error == null)
                            Text(
                              l10n.devicePairingEmpty,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          for (final band in _bands)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppActionCard(
                                title: band.name.isEmpty
                                    ? l10n.devicePairingUnnamedDevice
                                    : band.name,
                                description: switch (band.rssi) {
                                  >= 0 || <= -127 => l10n.devicePairingConnect,
                                  >= -65 => l10n.devicePairingStrongSignal,
                                  >= -85 => l10n.devicePairingModerateSignal,
                                  _ => l10n.devicePairingWeakSignal,
                                },
                                iconAsset: AppSvgAssets.devicePair,
                                onTap: () => _pair(band, controller),
                              ),
                            ),
                          const SizedBox(height: 18),
                          AppButton(
                            label: l10n.devicePairingRescan,
                            expanded: true,
                            variant: AppButtonVariant.secondary,
                            onPressed: _scan,
                          ),
                        ],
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
