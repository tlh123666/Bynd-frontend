import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:new_jcvital/design_system/components/app_frosted_surface.dart';
import 'package:new_jcvital/design_system/tokens/app_colors.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_overview_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_history_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_calories_detail_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_minutes_detail_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_steps_detail_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_sedentary_detail_page.dart';
import 'package:new_jcvital/design_system/components/app_page_header.dart';
import 'package:new_jcvital/design_system/components/app_icon.dart';

void main() {
  testWidgets('resting time card opens a full page instead of a sheet', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));
    final card = find.byKey(const ValueKey('activity-metric-resting-time'));
    await tester.ensureVisible(card);
    await tester.pump();
    await tester.tap(find.text('Tempo parado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ActivitySedentaryDetailPage), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'steps card opens its full detail and preserves overview scroll',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 804);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
      await tester.pump(const Duration(milliseconds: 100));
      final card = find.byKey(const ValueKey('activity-metric-steps'));
      await tester.ensureVisible(card);
      await tester.pump();
      final top = tester.getTopLeft(card).dy;
      await tester.tap(find.text('Passos').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ActivityStepsDetailPage), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      Navigator.of(tester.element(find.byType(ActivityStepsDetailPage))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getTopLeft(card).dy, top);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('activity minute card opens its own page and preserves scroll', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));
    final card = find.byKey(const ValueKey('activity-metric-active-minutes'));
    await tester.ensureVisible(card);
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 180),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final top = tester.getTopLeft(card).dy;
    await tester.tap(find.text('Minutos ativos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ActivityMinutesDetailPage), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    Navigator.of(tester.element(find.byType(ActivityMinutesDetailPage))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getTopLeft(card).dy, top);
    expect(tester.takeException(), isNull);
  });

  testWidgets('activity calorie card opens a full page even without readings', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));
    final card = find.byKey(const ValueKey('activity-metric-active-calories'));
    await tester.ensureVisible(card);
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 180),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final cardTop = tester.getTopLeft(card).dy;
    await tester.tap(find.text('Calorias ativas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ActivityCaloriesDetailPage), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    Navigator.of(tester.element(find.byType(ActivityCaloriesDetailPage))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getTopLeft(card).dy, cardTop);
    expect(tester.takeException(), isNull);
  });
  testWidgets('历史页展示真实历史状态，不注入演示记录或演示图表', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 804);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityHistoryPage()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ActivityHistoryPage), findsOneWidget);
    expect(find.byKey(const ValueKey('activity-history-chart')), findsNothing);
    expect(find.text('Sauna'), findsNothing);
    expect(find.text('Musculação'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('历史入口可以打开真实历史页', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));
    final historyButton = find
        .descendant(
          of: find.byType(AppPageHeader).first,
          matching: find.byType(IconButton),
        )
        .last;
    expect(tester.widget<IconButton>(historyButton).onPressed, isNotNull);
    await tester.tapAt(tester.getCenter(historyButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ActivityHistoryPage), findsOneWidget);
    expect(find.byKey(const ValueKey('activity-history-chart')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('活动行动区匹配原型的按钮尺寸、字级与玻璃高光', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(456, 990);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));

    final actionRow = find.byKey(
      const ValueKey('activity-overview-action-row'),
    );
    final registerButton = find.byKey(
      const ValueKey('activity-overview-register-button'),
    );
    final startButton = find.byKey(
      const ValueKey('activity-overview-start-button'),
    );
    expect(tester.getSize(actionRow), const Size(328, 48));
    expect(tester.getSize(registerButton), const Size(159, 48));
    expect(tester.getSize(startButton), const Size(159, 48));

    final registerLabel = tester.widget<Text>(find.text('Registrar'));
    expect(registerLabel.style?.fontSize, 13);
    expect(registerLabel.style?.fontWeight, FontWeight.w400);
    final startButtonStyle = tester.widget<FilledButton>(startButton).style!;
    final startTextStyle = startButtonStyle.textStyle!.resolve(
      const <WidgetState>{},
    );
    expect(
      startButtonStyle.backgroundColor!.resolve(const <WidgetState>{}),
      AppColors.textPrimary,
    );
    expect(
      startButtonStyle.foregroundColor!.resolve(const <WidgetState>{}),
      AppColors.onAction,
    );
    expect(startTextStyle?.fontSize, 13);
    expect(startTextStyle?.fontWeight, FontWeight.w500);

    final glassSurface = tester.widget<AppFrostedSurface>(
      find.byKey(const ValueKey('activity-overview-register-surface')),
    );
    expect(glassSurface.blurSigma, 14);
    expect(glassSurface.saturation, 1.5);
    expect(glassSurface.tintColor, AppColors.sheetGlassTint);
    final highlight = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('activity-overview-register-highlight')),
    );
    final border = (highlight.decoration as BoxDecoration).border! as Border;
    expect(border.top.color, AppColors.sheetGlassBorder);
    expect(border.left, BorderSide.none);
    expect(tester.takeException(), isNull);
  });

  testWidgets('活动总览在手机视口下布局无横向溢出', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(456, 990);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(AppPageHeader), findsOneWidget);
    final trackImage = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/images/activity-track.webp',
    );
    expect(trackImage, findsOneWidget);
    final initialTrackTop = tester.getTopLeft(trackImage).dy;
    final header = find.byType(AppPageHeader);
    final initialHeaderTop = tester.getTopLeft(header).dy;
    final frostedHeader = find.byKey(
      const ValueKey('activity-scroll-frosted-header'),
    );
    expect(
      tester.widget<TweenAnimationBuilder<double>>(frostedHeader).tween.end,
      0,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AppSvgIcon && widget.asset == AppSvgAssets.back,
      ),
      findsOneWidget,
    );
    expect(find.text('Ver todas'), findsOneWidget);
    await tester.drag(find.text('Registrar'), const Offset(0, -260));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getTopLeft(trackImage).dy, lessThan(initialTrackTop));
    expect(tester.getTopLeft(header).dy, initialHeaderTop);
    expect(
      tester.widget<TweenAnimationBuilder<double>>(frostedHeader).tween.end,
      1,
    );
    expect(
      find.descendant(of: frostedHeader, matching: find.byType(BackdropFilter)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: frostedHeader, matching: find.byType(ShaderMask)),
      findsNothing,
    );
    expect(
      find.descendant(of: frostedHeader, matching: find.byType(Opacity)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('活动总览在窄屏仍可滚动且无布局异常', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -400),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('运动页按设计展示四项每日活动指标', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ActivityOverviewPage()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('O dia em números'), findsOneWidget);
    expect(find.text('Seus sinais'), findsNothing);
    for (final name in [
      'active-calories',
      'active-minutes',
      'steps',
      'resting-time',
    ]) {
      expect(find.byKey(ValueKey('activity-metric-$name')), findsOneWidget);
    }
    final calories = find.byKey(
      const ValueKey('activity-metric-active-calories'),
    );
    final minutes = find.byKey(
      const ValueKey('activity-metric-active-minutes'),
    );
    final steps = find.byKey(const ValueKey('activity-metric-steps'));
    final rest = find.byKey(const ValueKey('activity-metric-resting-time'));
    expect(tester.getTopLeft(calories).dy, tester.getTopLeft(minutes).dy);
    expect(tester.getTopLeft(steps).dy, tester.getTopLeft(rest).dy);
    expect(tester.getTopLeft(steps).dy - tester.getBottomLeft(calories).dy, 6);
    expect(tester.getSize(calories).height, 142);
    expect(tester.takeException(), isNull);
  });
}
