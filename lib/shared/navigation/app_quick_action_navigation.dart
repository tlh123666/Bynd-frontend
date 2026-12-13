import 'dart:async';

import 'package:flutter/material.dart';
import '../../design_system/design_system.dart';
import '../../features/activity/presentation/activity_selection_flow.dart';
import '../../features/activity/presentation/pages/breathing_page.dart';
import '../../features/activity/presentation/widgets/activity_registration_sheet.dart';
import '../../features/diary/domain/diary_models.dart';
import '../../features/diary/presentation/diary_quick_meal_sheet.dart';
import '../../features/travel/presentation/travel_page.dart';

/// Cross-page quick actions share one destination and its account-scoped state.
abstract final class AppQuickActionNavigation {
  static bool open(
    BuildContext context,
    AppQuickAction action, {
    bool? demo,
    VoidCallback? onActivityChanged,
    DiaryRepository? diaryRepository,
    ValueChanged<DiaryDay>? onMealSaved,
    DateTime Function()? breathingClock,
  }) {
    switch (action) {
      case AppQuickAction.breathe:
      case AppQuickAction.startActivity:
        final destination = action == AppQuickAction.breathe
            ? BreathingPage.show(context, clock: breathingClock)
            : openActivitySelection(context);
        unawaited(
          onActivityChanged == null
              ? destination
              : destination.whenComplete(onActivityChanged),
        );
      case AppQuickAction.logActivity:
        unawaited(
          ActivityRegistrationSheet.show(context, onSaved: onActivityChanged),
        );
      case AppQuickAction.planTrip:
        unawaited(TravelPage.show(context));
      case AppQuickAction.meal:
        unawaited(
          DiaryQuickMealSheet.show(
            context,
            demo: demo,
            repository: diaryRepository,
          ).then((day) {
            if (context.mounted && day != null) onMealSaved?.call(day);
          }),
        );
      case AppQuickAction.dayReview:
        return false;
    }
    return true;
  }
}
