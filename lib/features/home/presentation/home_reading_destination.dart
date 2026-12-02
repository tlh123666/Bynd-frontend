import 'package:flutter/material.dart';

import '../../activity/presentation/pages/activity_overview_page.dart';
import '../../atlas/presentation/pages/mapa_page.dart';
import '../../diary/presentation/diary_page.dart';
import '../../profile/profile_page.dart';
import '../../reading/domain/reading_article.dart';
import '../../sleep/presentation/pages/sleep_page.dart';
import '../../vitality/domain/vitality_models.dart';
import '../../vitality/presentation/pages/vitality_page.dart';
import '../application/home_controller.dart';
import 'pages/home_signals_page.dart';
import 'widgets/home_account_guard.dart';

void openHomeReadingDestination(
  BuildContext context,
  HomeController controller,
  ReadingDestination destination, {
  ValueChanged<int>? onDestinationSelected,
}) {
  if (destination == ReadingDestination.signals &&
      onDestinationSelected != null) {
    onDestinationSelected(3);
    return;
  }
  final page = switch (destination) {
    ReadingDestination.activities => const ActivityOverviewPage(),
    ReadingDestination.recovery => VitalityPage(
      kind: VitalityKind.recovery,
      date: controller.now,
      demo: controller.demoData,
      onDestinationSelected: onDestinationSelected,
    ),
    ReadingDestination.signals => HomeSignalsPage(
      controller: controller,
      onDestinationSelected: onDestinationSelected,
    ),
    ReadingDestination.sleep => SleepPage(
      date: controller.now,
      demo: controller.demoData,
    ),
    ReadingDestination.cycle => const DiaryPage(
      openRecord: true,
      initialTracker: 'c_menstr',
    ),
    ReadingDestination.mind => VitalityPage(
      kind: VitalityKind.energy,
      date: controller.now,
      demo: controller.demoData,
      onDestinationSelected: onDestinationSelected,
    ),
    ReadingDestination.map => MapaPage(useDemoData: controller.demoData),
    ReadingDestination.plan => const ProfilePage(),
  };
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => HomeAccountGuard(controller: controller, child: page),
    ),
  );
}
