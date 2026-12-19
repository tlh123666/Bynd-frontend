import 'package:new_jcvital/core/config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:new_jcvital/design_system/design_system.dart';
import 'package:new_jcvital/main.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_tips_sheet.dart';
import 'package:new_jcvital/features/profile/profile_page.dart';
import 'package:new_jcvital/features/profile/profile_summary_drawer.dart';
import 'package:new_jcvital/features/profile/account_settings_page.dart';
import 'package:new_jcvital/features/home/presentation/widgets/home_content.dart';
import 'package:new_jcvital/features/home/presentation/pages/home_signals_page.dart';
import 'package:new_jcvital/features/atlas/presentation/pages/atlas_chat_page.dart';
import 'package:new_jcvital/features/community/presentation/community_page.dart';
import 'package:new_jcvital/features/diary/presentation/diary_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_history_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_overview_page.dart';
import 'package:new_jcvital/features/activity/presentation/pages/activity_preparation_page.dart';
import 'package:new_jcvital/features/activity/presentation/widgets/activity_selection_sheet.dart';
import 'package:new_jcvital/shared/navigation/app_side_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/activity/activity_type_directory_test_support.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'home.feed.tips.v1.demo': true});
    installActivityTypeDirectoryTestLoader();
  });
  tearDown(removeActivityTypeDirectoryTestLoader);
  testWidgets('首次首页引导可跳过，关闭后快捷菜单可操作', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeTipsSheet), findsOneWidget);
    await tester.tap(find.text('Pular dicas'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeTipsSheet), findsNothing);
    expect(
      (await SharedPreferences.getInstance()).getBool('home.feed.tips.v1.demo'),
      isTrue,
    );
    await tester.tap(find.bySemanticsLabel('Ações rápidas'));
    await tester.pumpAndSettle();
    expect(find.byType(AppQuickActionsOverlay), findsOneWidget);
    await tester.tap(find.byKey(const Key('quick-close-button')));
    await tester.pumpAndSettle();
    expect(find.byType(AppQuickActionsOverlay), findsNothing);
    await tester.tap(find.bySemanticsLabel('Ações rápidas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar\natividade'));
    await tester.pumpAndSettle();
    expect(find.byType(AppQuickActionsOverlay), findsNothing);
    expect(find.text('Registrar atividade'), findsOneWidget);
  });

  testWidgets('主页显示底部导航并更新选中入口', (tester) async {
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomNav), findsOneWidget);
    for (final asset in [
      AppSvgAssets.home,
      AppSvgAssets.atlas,
      AppSvgAssets.community,
      AppSvgAssets.health,
      AppSvgAssets.more,
    ]) {
      // 只查底部导航内部：侧边菜单里也有 atlas（Mapa 入口），而抽屉关闭时
      // 仍留在树上，按整棵树找会出现两个。
      expect(
        find.descendant(
          of: find.byType(AppBottomNav),
          matching: find.byWidgetPredicate(
            (widget) => widget is AppSvgIcon && widget.asset == asset,
          ),
        ),
        findsOneWidget,
      );
    }
    expect(
      tester.widget<AppBottomNav>(find.byType(AppBottomNav)).selectedIndex,
      0,
    );

    await tester.tap(find.bySemanticsLabel('Comunidade'));
    await tester.pump();
    final indicator = find.byKey(const Key('bottom-nav-active-indicator'));
    final startingX = tester.getTopLeft(indicator).dx;
    await tester.pump(const Duration(milliseconds: 225));
    final movingX = tester.getTopLeft(indicator).dx;
    expect(movingX, greaterThan(startingX));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(indicator).dx, greaterThan(movingX));

    expect(
      tester.widget<AppBottomNav>(find.byType(AppBottomNav)).selectedIndex,
      2,
    );
  });

  testWidgets('底部导航按压有轻微压感且不叠加水波纹', (tester) async {
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final destination = find.bySemanticsLabel('Saúde');
    final scaleFinder = find.descendant(
      of: destination,
      matching: find.byType(AnimatedScale),
    );
    final inkWellFinder = find.descendant(
      of: destination,
      matching: find.byType(InkWell),
    );
    expect(scaleFinder, findsOneWidget);
    expect(inkWellFinder, findsOneWidget);
    expect(
      tester.widget<InkWell>(inkWellFinder).splashFactory,
      NoSplash.splashFactory,
    );

    final gesture = await tester.startGesture(tester.getCenter(destination));
    await tester.pump();
    await tester.pump(AppMotion.touchPress ~/ 2);
    final pressedScale = tester.widget<AnimatedScale>(scaleFinder).scale;
    expect(pressedScale, lessThan(1));
    expect(pressedScale, greaterThanOrEqualTo(.97));

    await gesture.up();
    await tester.pump(AppMotion.touchRelease);
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1);
  });

  testWidgets('更多按钮展开六项快捷导航并可关闭', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Ações rápidas'));
    await tester.pump();

    expect(find.byType(AppQuickActionsOverlay), findsOneWidget);
    final closedControl = find.byWidgetPredicate(
      (widget) => widget is AppQuickActionsButton && !widget.isOpen,
    );
    final openControl = find.byWidgetPredicate(
      (widget) => widget is AppQuickActionsButton && widget.isOpen,
    );
    expect(closedControl, findsOneWidget);
    expect(openControl, findsOneWidget);
    expect(tester.getRect(closedControl), tester.getRect(openControl));
    expect(find.text('AÇÕES RÁPIDAS'), findsOneWidget);
    expect(
      tester
          .widget<Opacity>(find.byKey(const Key('quick-backdrop-opacity')))
          .opacity,
      0,
    );
    await tester.pump(const Duration(milliseconds: 120));
    final backdropOpacity = tester
        .widget<Opacity>(find.byKey(const Key('quick-backdrop-opacity')))
        .opacity;
    expect(backdropOpacity, greaterThan(0));
    expect(backdropOpacity, lessThan(1));
    final firstBubble = tester
        .widget<Opacity>(find.byKey(const Key('quick-bubble-breathe')))
        .opacity;
    final lastBubble = tester
        .widget<Opacity>(find.byKey(const Key('quick-bubble-planTrip')))
        .opacity;
    expect(firstBubble, greaterThan(lastBubble));

    await tester.pumpAndSettle();
    expect(AppQuickAction.values.map((action) => action.label), [
      'Respirar\n5 min',
      'Registrar\nrefeição',
      'Iniciar\natividade',
      'Como foi\no dia',
      'Registrar\natividade',
      'Planejar\nviagem',
    ]);
    for (final action in AppQuickAction.values) {
      expect(find.text(action.label), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is AppSvgIcon && widget.asset == action.iconAsset,
        ),
        findsOneWidget,
      );
    }
    expect(
      tester.getRect(find.byKey(const Key('quick-close-button'))),
      tester.getRect(
        find.byKey(
          tester.widget<AppBottomNav>(find.byType(AppBottomNav)).moreButtonKey!,
        ),
      ),
    );
    final registerIcon = find.byWidgetPredicate(
      (widget) =>
          widget is AppSvgIcon && widget.asset == AppSvgAssets.logActivity,
    );
    final registerOffset =
        tester.getCenter(registerIcon) - tester.getCenter(openControl);
    expect(registerOffset.dx, closeTo(-103, 1));
    expect(registerOffset.dy, closeTo(-90, 1));

    await tester.tap(find.byKey(const Key('quick-close-button')));
    await tester.pump();
    expect(find.byType(AppQuickActionsOverlay), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widget<Opacity>(find.byKey(const Key('quick-backdrop-opacity')))
          .opacity,
      lessThan(1),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppQuickActionsOverlay), findsNothing);
  });

  testWidgets('公共按钮的点击和禁用状态', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              AppButton(label: '可点击', onPressed: () => count++),
              const AppButton(label: '不可点击', onPressed: null),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('可点击'));
    await tester.pump();

    expect(count, 1);
    final disabled = tester.widget<FilledButton>(
      find.ancestor(of: find.text('不可点击'), matching: find.byType(FilledButton)),
    );
    expect(disabled.onPressed, isNull);
  });

  testWidgets('快捷入口触发对应反馈并关闭菜单', (tester) async {
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Ações rápidas'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppQuickAction.breathe.label));
    await tester.pump();

    expect(find.byType(AppQuickActionsOverlay), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(AppQuickActionsOverlay), findsNothing);
    expect(find.text('Como você está agora?'), findsOneWidget);
  });

  testWidgets('首页快捷开始直接弹出活动选择，取消返回原页面', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Ações rápidas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppQuickAction.startActivity.label));
    await tester.pumpAndSettle();
    expect(find.byType(ActivitySelectionSheet), findsOneWidget);
    expect(find.byType(HomeContent), findsOneWidget);
    expect(find.byType(ActivityOverviewPage), findsNothing);
    expect(find.text('Buscar entre 140 modalidades'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();
    expect(find.byType(ActivitySelectionSheet), findsNothing);
    expect(find.byType(HomeContent), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ações rápidas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppQuickAction.startActivity.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Corrida').first);
    await tester.pumpAndSettle();
    expect(find.byType(ActivityPreparationPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('系统返回键收起快捷菜单并保留当前页面', (tester) async {
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Ações rápidas'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(AppQuickActionsOverlay), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(AppQuickActionsOverlay), findsNothing);
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('侧栏设置和首页头像分别进入设置页和资料页', (tester) async {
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

    await tester.tap(find.byTooltip('Menu'));
    await tester.pump();
    expect(find.byType(AppSideMenu), findsOneWidget);
    final firstX = tester.getTopLeft(find.text('Ajustes')).dx;
    await tester.pump(const Duration(milliseconds: 150));
    final movingX = tester.getTopLeft(find.text('Ajustes')).dx;
    expect(movingX, greaterThan(firstX));
    await tester.pumpAndSettle();

    final panel = find.byKey(const Key('side-menu-panel'));
    expect(tester.getSize(panel).width, closeTo(273, .1));
    // 侧栏按「设备卡 + VOCÊ 组 + APP 组」渲染，退出登录不在侧栏里。
    expect(
      find.descendant(of: panel, matching: find.text('VOCÊ')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: panel, matching: find.text('APP')),
      findsOneWidget,
    );
    final labels = [
      'Diário',
      'Atividades',
      'Comunidade',
      'Objetivos',
      'Ajustes',
      'Ajuda',
    ];
    final rows = [
      for (final label in labels)
        find.descendant(of: panel, matching: find.text(label)),
    ];
    for (final row in rows) {
      expect(row, findsOneWidget);
    }
    expect(
      find.descendant(of: panel, matching: find.text('Sair')),
      findsNothing,
    );
    final rowCenters = rows.map((row) => tester.getCenter(row).dy).toList();
    expect(rowCenters, orderedEquals([...rowCenters]..sort()));
    // 同组内相邻菜单项间距保持 52；跨 VOCÊ/APP 分组有标题间隔，故不比较末两项。
    expect(rowCenters[1] - rowCenters[0], closeTo(52, .1));
    expect(rowCenters[3] - rowCenters[2], closeTo(52, .1));
    expect(
      find.descendant(of: panel, matching: find.text('Idioma')),
      findsNothing,
    );

    await tester.tap(find.text('Ajustes'));
    await tester.pump(AppMotion.drawer);
    await tester.pump();
    final settingsTitle = find.descendant(
      of: find.byType(AccountSettingsPage),
      matching: find.text('Ajustes'),
    );
    final enteringX = tester.getTopLeft(settingsTitle).dx;
    await tester.pump(const Duration(milliseconds: 150));
    final movingPageX = tester.getTopLeft(settingsTitle).dx;
    expect(movingPageX, lessThan(enteringX));
    await tester.pumpAndSettle();

    expect(find.byType(AccountSettingsPage), findsOneWidget);
    // 语言项由 AppLocaleScope 提供；widget 测试未注入该 scope 时不渲染，
    // 因此这里只断言设置页本体，不依赖具体设置行。
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    // 头像先打开右侧个人摘要抽屉，点抽屉头部才进入完整资料页。
    expect(find.byType(ProfileSummaryDrawer), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile-summary-open-profile')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Seu perfil'), findsOneWidget);
    // The real profile waits for the account's data, rather than rendering
    // the website's sample identity. It uses the shared refresh container.
    expect(find.text('Clara Nunes'), findsNothing);
    expect(find.byType(ElasticRefreshContainer), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
  });

  testWidgets('diary and activity bottom navigation opens the main tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> openFromMenu(String label) async {
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('side-menu-panel')),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> select(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(AppBottomNav),
          matching: find.bySemanticsLabel(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    int? selected() =>
        tester.widget<AppBottomNav>(find.byType(AppBottomNav)).selectedIndex;

    await openFromMenu('Diário');
    expect(find.byType(DiaryPage), findsOneWidget);
    await select('Comunidade');
    expect(find.byType(DiaryPage), findsNothing);
    expect(find.byType(CommunityPage), findsOneWidget);
    expect(selected(), 2);

    await select('Hoje');
    await openFromMenu('Diário');
    await select('Saúde');
    expect(find.byType(HomeSignalsPage), findsOneWidget);
    expect(selected(), 3);

    await select('Hoje');
    await openFromMenu('Atividades');
    await select('Atlas');
    expect(
      tester.widget<AtlasChatPage>(find.byType(AtlasChatPage)).origin,
      'activity',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AtlasChatPage),
        matching: find.byTooltip('Fechar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ActivityOverviewPage), findsOneWidget);
    await select('Saúde');
    expect(find.byType(ActivityOverviewPage), findsNothing);
    expect(selected(), 3);

    await select('Hoje');
    await openFromMenu('Atividades');
    final history = find
        .descendant(
          of: find.byType(AppPageHeader).first,
          matching: find.byType(IconButton),
        )
        .last;
    await tester.tap(history);
    await tester.pumpAndSettle();
    expect(find.byType(ActivityHistoryPage), findsOneWidget);
    await select('Comunidade');
    expect(find.byType(ActivityHistoryPage), findsNothing);
    expect(find.byType(ActivityOverviewPage), findsNothing);
    expect(selected(), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('共享 loading 可显示与隐藏，并遵守减少动画设置', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: AppLoadingOverlay(
              loading: true,
              label: 'Carregando perfil',
              child: Text('Conteúdo'),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(AppLoadingIndicator), findsOneWidget);
    expect(find.text('Carregando perfil'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('导入的 SVG 资源均可解析', (tester) async {
    await tester.pumpWidget(
      ByndApp(
        config: AppConfig.resolve(
          defines: const {'MAPA_USE_DEMO_DATA': 'true'},
        ),
      ),
    );
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest
        .listAssets()
        .where(
          (asset) =>
              asset.startsWith('assets/icons/site/') && asset.endsWith('.svg'),
        )
        .toList();
    expect(assets.length, greaterThanOrEqualTo(147));
    expect(
      assets,
      containsAll([
        AppSvgAssets.homeDirection,
        AppSvgAssets.homeCustomize,
        AppSvgAssets.homeBrain,
      ]),
    );

    for (final referencedAsset in [
      AppSvgAssets.logo,
      AppSvgAssets.menu,
      AppSvgAssets.photoCounter,
      AppSvgAssets.home,
      AppSvgAssets.atlas,
      AppSvgAssets.community,
      AppSvgAssets.health,
      AppSvgAssets.more,
      AppSvgAssets.breathe,
      AppSvgAssets.meal,
      AppSvgAssets.startActivity,
      AppSvgAssets.dayReview,
      AppSvgAssets.logActivity,
      AppSvgAssets.ecg,
      AppSvgAssets.close,
      AppSvgAssets.loadingSymbol,
      AppSvgAssets.settings,
      AppSvgAssets.back,
      AppSvgAssets.edit,
      AppSvgAssets.device,
      AppSvgAssets.devicePair,
      AppSvgAssets.deviceUnpair,
      AppSvgAssets.deviceFirmware,
      AppSvgAssets.deviceRestart,
      AppSvgAssets.deviceSafety,
      AppSvgAssets.deviceErase,
      AppSvgAssets.deviceInfo,
      AppSvgAssets.deviceCheck,
    ]) {
      expect(assets, contains(referencedAsset));
    }

    for (final asset in assets) {
      final contents = await rootBundle.loadString(asset);
      try {
        final picture = await vg.loadPicture(SvgStringLoader(contents), null);
        picture.picture.dispose();
      } catch (error) {
        fail('$asset 无法解析: $error');
      }
    }
  });
  testWidgets(
    'exit hint belongs to home only; tabs and details return without it',
    (tester) async {
      final exits = <MethodCall>[];
      await tester.pumpWidget(
        ByndApp(
          config: AppConfig.resolve(
            defines: const {'MAPA_USE_DEMO_DATA': 'true'},
          ),
        ),
      );
      await tester.pumpAndSettle();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') exits.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      Finder hint() => find.textContaining('novamente para sair');
      // These are main tabs on the root route, but they are not the home screen.
      for (final index in [2, 3]) {
        tester
            .widget<AppBottomNav>(find.byType(AppBottomNav))
            .onDestinationSelected(index);
        await tester.pumpAndSettle();
        expect(
          tester.widget<AppBottomNav>(find.byType(AppBottomNav)).selectedIndex,
          index,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          tester.widget<AppBottomNav>(find.byType(AppBottomNav)).selectedIndex,
          0,
        );
        expect(hint(), findsNothing);
      }
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(hint(), findsOneWidget);
      tester
          .widget<AppBottomNav>(find.byType(AppBottomNav))
          .onDestinationSelected(2);
      await tester.pumpAndSettle();
      expect(
        hint(),
        findsNothing,
        reason: 'A home exit hint must not remain on another tab',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('detail page')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      // Repeated back during the reverse animation must not reach home exit.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('detail page'), findsNothing);
      expect(hint(), findsNothing);
      expect(exits, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
