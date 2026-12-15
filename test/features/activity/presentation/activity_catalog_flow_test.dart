import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/application/activity_location_controller.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_preparation_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/breathing_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_live_dashboard.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_type_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../activity_type_directory_test_support.dart';
import '../application/activity_location_controller_test.dart'
    show FakeLocationSource;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(removeActivityTypeDirectoryTestLoader);

  for (final category in ActivityCategory.values) {
    testWidgets('准备与实时页面 · ${category.name}', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final directory = await testActivityTypeDirectory(locale: 'pt');
      expect(directory.types.length, 140);
      for (final item in directory.types.where((a) => a.category == category)) {
        final source = FakeLocationSource()..enabled = false;
        final breathing = item.launchMode == ActivityLaunchMode.breathing;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(item.id),
            home: breathing
                ? BreathingPage(activity: item)
                : ActivityPreparationPage(
                    initialActivity: item,
                    locationSource: source,
                  ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: item.id);
        if (!breathing) {
          expect(
            find.text('Iniciar atividade'),
            findsOneWidget,
            reason: item.id,
          );
          expect(find.byType(ActivityTypeIcon), findsWidgets, reason: item.id);
          expect(
            find.byKey(const ValueKey('route-recording-switch')),
            item.hasRouteToggle ? findsOneWidget : findsNothing,
            reason: item.id,
          );
          final location = ActivityLocationController(source: source);
          await tester.pumpWidget(
            MaterialApp(
              home: ActivityLiveDashboard(
                activity: item,
                activityName: item.displayName!,
                location: location,
                recordRoute: false,
                elapsed: const Duration(seconds: 182),
                running: true,
                pausedInBackground: false,
                onFinish: () {},
                onPause: () {},
              ),
            ),
          );
          final page = tester.widget<PageView>(find.byType(PageView).first);
          page.controller!.jumpToPage(2);
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull, reason: item.id);
          expect(page.controller!.page, 2, reason: item.id);
          if (item.livePageFamily == ActivityLivePageFamily.eventStages) {
            expect(item.eventStageKeys.length, item.id == 'hyrox' ? 16 : 5);
            if (item.id == 'duatlo') {
              expect(find.text('Transição 1'), findsOneWidget);
              expect(find.text('Transição 2'), findsOneWidget);
            }
          }
          if (item.usesMachineDistance) {
            expect(
              find.byIcon(Icons.edit_outlined),
              findsWidgets,
              reason: item.id,
            );
          }
          if (item.usesGuidedIntervals) {
            expect(find.text('INTERVALO 4 DE 8'), findsOneWidget);
          }
          await tester.pumpWidget(const SizedBox());
          location.dispose();
        }
        await tester.pumpWidget(const SizedBox());
        await source.stream.close();
      }
    });
  }
}
