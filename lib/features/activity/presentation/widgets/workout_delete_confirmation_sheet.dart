import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations_context.dart';
import 'activity_compact_confirmation_sheet.dart';

/// 删除训练继续使用公共低位确认叶片，避免出现不同样式的重复实现。
abstract final class WorkoutDeleteConfirmationSheet {
  static Future<bool> show(BuildContext context, {required String name}) {
    final s = context.l10n;
    return ActivityCompactConfirmationSheet.show(
      context,
      title: s.workoutDeleteTitle,
      message: s.workoutDeleteMessage(name),
      confirmLabel: s.workoutMenuDelete,
    );
  }
}
