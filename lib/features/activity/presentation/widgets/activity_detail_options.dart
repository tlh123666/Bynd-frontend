import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';

enum ActivityDetailAction { share, edit, editExercises, saveWorkout, delete }

/// 只展示当前记录实际支持的操作，复用项目公共玻璃菜单。
class ActivityDetailOptions extends StatelessWidget {
  const ActivityDetailOptions({
    required this.actions,
    required this.onSelected,
    this.hasExercises = false,
    super.key,
  });
  final Set<ActivityDetailAction> actions;
  final ValueChanged<ActivityDetailAction> onSelected;
  final bool hasExercises;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Semantics(
      label: s.activityDetailOptions,
      button: true,
      child: Builder(
        builder: (buttonContext) => IconButton(
          tooltip: s.activityDetailOptions,
          icon: const Icon(Icons.more_horiz, color: AppColors.textPrimary),
          onPressed: () async {
            final box = buttonContext.findRenderObject() as RenderBox;
            final overlay =
                Navigator.of(buttonContext).overlay!.context.findRenderObject()
                    as RenderBox;
            final selected =
                await AppFrostedContextMenu.show<ActivityDetailAction>(
                  buttonContext,
                  preferredWidth: 288,
                  anchor: MatrixUtils.transformRect(
                    box.getTransformTo(overlay),
                    Offset.zero & box.size,
                  ),
                  items: [
                    if (actions.contains(ActivityDetailAction.share))
                      AppFrostedMenuItem(
                        value: ActivityDetailAction.share,
                        label: s.activityDetailShare,
                        icon: Icons.ios_share,
                      ),
                    if (actions.contains(ActivityDetailAction.edit))
                      AppFrostedMenuItem(
                        value: ActivityDetailAction.edit,
                        label: s.activityDetailEdit,
                        icon: Icons.edit_outlined,
                      ),
                    if (actions.contains(ActivityDetailAction.editExercises))
                      AppFrostedMenuItem(
                        value: ActivityDetailAction.editExercises,
                        label: hasExercises
                            ? s.activityDetailEditExercises
                            : s.workoutBuilderAdd,
                        icon: Icons.fitness_center,
                      ),
                    if (actions.contains(ActivityDetailAction.saveWorkout))
                      AppFrostedMenuItem(
                        value: ActivityDetailAction.saveWorkout,
                        label: s.activityDetailSaveAsWorkout,
                        icon: Icons.add,
                      ),
                    if (actions.contains(ActivityDetailAction.delete))
                      AppFrostedMenuItem(
                        value: ActivityDetailAction.delete,
                        label: s.activityDetailDelete,
                        icon: Icons.delete_outline,
                        destructive: true,
                      ),
                  ],
                );
            if (selected != null && context.mounted) onSelected(selected);
          },
        ),
      ),
    );
  }
}
