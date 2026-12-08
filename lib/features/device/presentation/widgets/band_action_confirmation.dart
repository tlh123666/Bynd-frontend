import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/device_controller.dart';
import '../../domain/device_models.dart';

enum BandAction { unpair, restart, erase }

Future<void> confirmBandAction(
  BuildContext context,
  DeviceController controller,
  BandAction action,
) async {
  final deviceId = controller.device?.id;
  if (deviceId == null || controller.busy) return;

  final l = context.l10n;
  final operation = switch (action) {
    BandAction.unpair => null,
    BandAction.restart => DeviceOperationType.restart,
    BandAction.erase => DeviceOperationType.eraseData,
  };
  try {
    if (operation != null && !await controller.supportsOperation(operation)) {
      if (!context.mounted) return;
      AppNotice.show(
        context,
        kind: AppNoticeKind.info,
        message: action == BandAction.erase
            ? l.deviceEraseUnavailable
            : l.settingsOperationUnavailable,
      );
      return;
    }
    if (!context.mounted || controller.device?.id != deviceId) return;
    final (title, body, button, success) = switch (action) {
      BandAction.unpair => (
        l.settingsUnpairTitle,
        l.settingsUnpairBody,
        l.settingsUnpairConfirm,
        l.settingsUnpairSuccess,
      ),
      BandAction.restart => (
        l.settingsRestartTitle,
        l.settingsRestartBody,
        l.settingsRestartConfirm,
        l.settingsRestartSuccess,
      ),
      BandAction.erase => (
        l.deviceEraseConfirmTitle,
        l.deviceEraseConfirmation,
        l.deviceEraseConfirm,
        l.deviceEraseSuccess,
      ),
    };
    final accepted = await AppConfirmationSheet.show(
      context,
      title: title,
      message: body,
      confirmLabel: button,
      cancelLabel: l.authCancel,
      danger: action == BandAction.erase,
      note: controller.isDemo ? l.deviceHardwareDemoNotice : null,
    );
    if (!accepted || !context.mounted || controller.device?.id != deviceId) {
      return;
    }
    if (operation == null) {
      await controller.unpair();
    } else {
      await controller.perform(operation);
    }
    if (context.mounted) {
      AppNotice.success(
        context,
        controller.isDemo ? l.deviceHardwareDemoNotice : success,
      );
    }
  } catch (error) {
    if (context.mounted) AppNotice.error(context, error.toString());
  }
}
