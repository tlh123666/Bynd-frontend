import 'package:flutter/widgets.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/local_timezone.dart';
import '../../heart/domain/heart_models.dart';
import '../../heart/presentation/pages/heart_page.dart';
import '../../sleep/presentation/pages/sleep_page.dart';
import '../../steps/data/band_steps_sync.dart';
import '../../steps/domain/steps_snapshot.dart';
import '../../steps/presentation/steps_page.dart';
import '../application/home_controller.dart';
import '../data/remote_home_repository.dart';
import '../domain/home_models.dart';
import 'pages/home_signal_detail_page.dart';

Widget homeSignalDestination(
  HomeController controller,
  HomeSignal signal, {
  ValueChanged<int>? onDestinationSelected,
}) {
  if (signal == HomeSignal.steps) {
    final repository = controller.repository;
    final client = repository is RemoteHomeRepository
        ? repository.client
        : null;
    final token = AuthSession.instance.accessToken;
    return StepsPage(
      initialDay: controller.day,
      now: () => controller.now,
      demo: controller.demoData,
      sync: client == null ? null : BandStepsSync(client).sync,
      onDestinationSelected: onDestinationSelected,
      load: (date) async {
        if (client != null) {
          final day = stepsDateKey(date);
          final json = await client.request(
            'GET',
            '/me/health-data/steps/experience',
            queryParameters: {'date': day, 'timezone': localIanaTimezone()},
            expectedAccessToken: token,
          );
          if (json['date'] != day) {
            throw const ApiException(
              'Step statistics do not match the requested date',
            );
          }
          return StepsSnapshot.fromJson(json, date);
        }

        final days = await repository.history(signal, date, controller.locale);
        return StepsSnapshot(
          total: days
              .where((day) => homeDay(day.date) == date)
              .firstOrNull
              ?.value
              ?.toInt(),
          goal: controller.snapshot?.feed.stepTarget ?? 8000,
          dailyTotals: {
            for (final day in days)
              if (day.date.isBefore(date) && day.value != null)
                day.date: day.value!.toInt(),
          },
        );
      },
    );
  }
  if (signal == HomeSignal.sleep) {
    return SleepPage(date: controller.date, demo: controller.demoData);
  }
  if ([
    HomeSignal.rhr,
    HomeSignal.hrv,
    HomeSignal.oxygen,
    HomeSignal.respiration,
  ].contains(signal)) {
    return HeartPage(
      date: controller.date,
      demo: controller.demoData,
      onDestinationSelected: onDestinationSelected,
      initialMetric: switch (signal) {
        HomeSignal.hrv => HeartMetric.hrv,
        HomeSignal.oxygen => HeartMetric.oxygen,
        HomeSignal.respiration => HeartMetric.respiration,
        _ => null,
      },
    );
  }
  return HomeSignalDetailPage(controller: controller, signal: signal);
}
