import 'dart:async';

import 'package:flutter/material.dart';
import '../../design_system/design_system.dart';
import '../../features/activity/presentation/activity_selection_flow.dart';
import '../../features/activity/presentation/pages/breathing_page.dart';
import '../../features/activity/presentation/widgets/activity_registration_sheet.dart';
import '../../features/diary/domain/diary_models.dart';
import '../../features/diary/presentation/diary_quick_meal_sheet.dart';
import '../../features/heart/presentation/pages/heart_page.dart';
import '../../features/travel/presentation/travel_page.dart';

/// Cross-page quick actions share one destination and its account-scoped state.
abstract final class AppQuickActionNavigation {
  static bool open(
    BuildContext context,
    AppQuickAction action, {
    bool? demo,
    DateTime? date,
    ValueChanged<int>? onDestinationSelected,
    VoidCallback? onActivityChanged,
    DiaryRepository? diaryRepository,
    ValueChanged<DiaryDay>? onMealSaved,
  }) {
    switch (action) {
      case AppQuickAction.breathe:
      case AppQuickAction.startActivity:
      case AppQuickAction.logActivity:
        final destination = switch (action) {
          AppQuickAction.breathe => BreathingPage.show(context),
          AppQuickAction.startActivity => openActivitySelection(context),
          _ => ActivityRegistrationSheet.show(context),
        };
        unawaited(
          onActivityChanged == null
              ? destination
              : destination.whenComplete(onActivityChanged),
        );
      case AppQuickAction.planTrip:
        unawaited(TravelPage.show(context));
      case AppQuickAction.ecg:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => HeartPage(
              date: date,
              demo: demo,
              openRecording: true,
              onDestinationSelected: onDestinationSelected,
            ),
          ),
        );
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
