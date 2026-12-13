import 'package:new_jcvital/core/config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/l10n/app_locale_controller.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import 'package:new_jcvital/main.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'package:new_jcvital/features/activity/domain/models/activity_type.dart';
import 'package:new_jcvital/features/activity/presentation/localization/activity_type_localizations.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_selection_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/activity/activity_type_directory_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(installActivityTypeDirectoryTestLoader);
  tearDown(removeActivityTypeDirectoryTestLoader);

  test('语言偏好可恢复并持久化', () async {
    SharedPreferences.setMockInitialValues({
      'home.feed.tips.v1.demo': true,
      'bynd_locale': 'en',
    });
    final controller = AppLocaleController();
    await controller.load();
    expect(controller.locale, const Locale('en'));

    expect(await controller.setLocale(const Locale('pt', 'BR')), isTrue);
    expect(controller.locale, const Locale('pt', 'BR'));
    expect(
      (await SharedPreferences.getInstance()).getString('bynd_locale'),
      'pt',
    );
    controller.dispose();
  });

  test('活动名称来自服务端目录，分类名称继续使用界面本地化', () async {
    final directory = await ActivityDirectoryStore.instance.ensureLoaded(
      locale: 'en',
    );
    final running = directory!.types.firstWhere((type) => type.id == 'corrida');
    expect(
      activityTypeLocalizedName(
        running,
        lookupAppLocalizations(const Locale('en')),
      ),
      running.displayName,
    );
    expect(running.id, 'corrida');
    expect(
      activityCategoryLocalizedName(
        ActivityCategory.cardio,
        lookupAppLocalizations(const Locale('en')),
      ),
      'Cardio',
    );
  });

  testWidgets('设置页语言入口可切换整棵应用树', (tester) async {
    SharedPreferences.setMockInitialValues({'home.feed.tips.v1.demo': true});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    // 语言入口已从侧边栏移到设置页：进设置页后点语言卡片。
    await tester.scrollUntilVisible(
      find.text('Ajustes'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    // 新设置页内容很长，用页面自带搜索过滤出语言项再断言。
    await tester.enterText(find.byType(TextField).first, 'Idioma');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.language), findsOneWidget);
    await tester.tap(find.byIcon(Icons.language));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final scrimOpacity = tester
        .widget<FadeTransition>(find.byKey(const Key('frosted-modal-scrim')))
        .opacity
        .value;
    expect(scrimOpacity, greaterThan(.6));
    await tester.pumpAndSettle();

    expect(find.byType(AppFrostedModalSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppFrostedModalSheet),
        matching: find.byType(AppFrostedSurface),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byType(AppFrostedModalSheet)).height,
      lessThan(tester.view.physicalSize.height),
    );
    expect(find.byType(BackdropFilter), findsAtLeastNWidgets(2));
    expect(find.text('Escolha o idioma'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    // 切换后整棵应用树改为英文：设置页标题跟着变，语言行可用英文搜索到。
    expect(find.text('Settings'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Language');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.language), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('bynd_locale'),
      'en',
    );
  });

  testWidgets('磨砂弹窗使用较短的收起时长', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => AppFrostedModalSheet.show<void>(
                  context,
                  builder: (_) => const SizedBox(
                    height: 120,
                    child: Center(child: Text('Sheet content')),
                  ),
                ),
                child: const Text('Open sheet'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    expect(find.byType(AppFrostedModalSheet), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));
    expect(find.byType(AppFrostedModalSheet), findsNothing);
  });

  testWidgets('英文模式下活动入口和运动目录完整使用英文文案', (tester) async {
    SharedPreferences.setMockInitialValues({
      'home.feed.tips.v1.demo': true,
      'bynd_locale': 'en',
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start\nactivity'));
    await tester.pumpAndSettle();

    final selector = find.byType(ActivitySelectionSheet);
    expect(selector, findsOneWidget);
    expect(
      find.descendant(of: selector, matching: find.text('Start activity')),
      findsOneWidget,
    );
    // 没有运动历史时新版会省略「Recent」分组，首屏只校验稳定可见的英文文案。
    for (final label in ['Search 140 activities', 'Running']) {
      expect(
        find.descendant(of: selector, matching: find.text(label)),
        findsWidgets,
      );
    }
  });
}
