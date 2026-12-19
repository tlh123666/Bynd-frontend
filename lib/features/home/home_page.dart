import '../../shared/navigation/app_quick_action_navigation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/auth/auth_scope.dart';
import '../../core/auth/auth_session.dart';
import '../../core/network/api_client.dart';

import '../../design_system/design_system.dart';
import '../../design_system/navigation/root_exit_guard.dart';
import '../../shared/navigation/app_side_menu.dart';
import '../../shared/navigation/app_tab_navigation.dart';
import '../../l10n/app_localizations_context.dart';
import '../profile/account_settings_page.dart';
import '../profile/account_email_page.dart';
import 'application/home_controller.dart';
import 'presentation/widgets/home_content.dart';
import '../activity/presentation/pages/activity_overview_page.dart';
import '../activity/presentation/pages/breathing_page.dart';
import '../activity/presentation/widgets/activity_registration_sheet.dart';
import '../community/presentation/community_page.dart';
import '../diary/presentation/diary_page.dart';
import '../goals/presentation/goal_plans_page.dart';
import '../help/presentation/help_page.dart';
import 'presentation/pages/home_diary_page.dart';
import 'presentation/widgets/home_account_guard.dart';
import 'presentation/widgets/home_notice_carousel.dart';
import '../profile/profile_page.dart';
import '../profile/profile_summary_drawer.dart';
import '../atlas/application/atlas_greeting_store.dart';
import '../atlas/application/atlas_scope.dart';
import '../atlas/presentation/pages/atlas_chat_page.dart';
import '../atlas/presentation/pages/mapa_page.dart';
import 'presentation/pages/home_signals_page.dart';
import '../device/presentation/pages/device_management_page.dart';
import '../device/presentation/pages/device_firmware_page.dart';
import '../device/application/device_controller.dart';
import '../device/application/device_scope.dart';
import '../device/data/device_gateways.dart';
import '../heart/application/heart_history_sync.dart';
import '../heart/data/heart_band_gateway.dart';
import '../heart/presentation/pages/heart_page.dart';
import '../membership/presentation/pages/subscription_page.dart';
import '../sleep/application/band_sleep_sync.dart';
import '../sleep/presentation/pages/sleep_page.dart';
import '../steps/data/band_steps_sync.dart';
import '../travel/presentation/travel_page.dart';
import '../vitality/domain/vitality_models.dart';
import '../vitality/presentation/pages/vitality_page.dart';
import '../wellness/presentation/metabolism_page.dart';
import '../wellness/presentation/rhythm_page.dart';
import 'data/home_band_activity.dart';
import 'domain/home_models.dart';
import 'presentation/home_signal_destination.dart';

/// Home owns navigation; content and data live in the home feature layers.
class HomePage extends StatefulWidget {
  const HomePage({this.controller, this.config, super.key});
  final HomeController? controller;
  final AppConfig? config;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _signalsRefreshInterval = Duration(minutes: 1);

  final GlobalKey _moreButtonKey = GlobalKey();
  int _selectedIndex = 0;
  final RootExitController _localExitController = RootExitController();
  ValueNotifier<int>? _tabSelection;
  late final HomeController _home;
  String? _homeLocale;
  DeviceController? _devices;
  Timer? _healthTimer;
  bool? _healthRouteCurrent;
  int _healthHistoryRevision = 0;
  bool _syncingBand = false;
  bool _devicePageOpen = false;
  DateTime? _lastBandSync;
  String? _lastBandId;
  String? _lastBandAccount;
  bool _lastSyncComplete = false;
  bool _bandWasConnected = false;
  String? _bandActivityAccount;
  List<HomeBandActivity> _bandActivities = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _home = widget.controller ?? HomeRuntime.create(config: widget.config);
    unawaited(_home.initialize());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tabSelection = AppTabNavigation.selectionOf(context);
    final selectedIndex = _tabSelection?.value ?? _selectedIndex;
    final tabChanged = selectedIndex != _selectedIndex;
    _selectedIndex = selectedIndex;
    _devices = DeviceScope.maybeOf(context);
    final connected = _devices?.device?.connected == true;
    if (connected &&
        !_bandWasConnected &&
        !_lastSyncComplete &&
        !_syncingBand) {
      _lastBandSync = null;
    }
    _bandWasConnected = connected;
    final revision = _devices?.healthHistoryRevision ?? 0;
    final historyChanged = revision != _healthHistoryRevision;
    _healthHistoryRevision = revision;
    final current = ModalRoute.isCurrentOf(context) != false;
    final returnedToHome = current && _healthRouteCurrent == false;
    _healthRouteCurrent = current;
    if (!_home.demoData &&
        AuthScope.maybeOf(context)?.isAuthenticated == true) {
      _healthTimer ??= Timer.periodic(
        _signalsRefreshInterval,
        (_) => _checkHealth(),
      );
      if (current &&
          (tabChanged ||
              returnedToHome ||
              historyChanged ||
              _devices?.device != null)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _checkHealth(
            refreshSignals: tabChanged || returnedToHome || historyChanged,
          );
        });
      }
    } else {
      _healthTimer?.cancel();
      _healthTimer = null;
    }
    final locale = context.l10n.localeName;
    final localeChanged = _homeLocale != locale;
    if (localeChanged) {
      _homeLocale = locale;
      scheduleMicrotask(() {
        if (mounted) unawaited(_home.setLocale(locale));
      });
    }
    if (localeChanged || tabChanged) _prepareAtlasGreeting();
  }

  void _prepareAtlasGreeting() {
    // 当前 tab 的开场白在页面层预取：用户点开 Atlas 弹窗之前就绪。
    unawaited(
      AtlasGreetingStore.instance.prepare(
        _originForTab(_selectedIndex),
        AtlasScope.of(context),
      ),
    );
  }

  /// 底部 tab → 开场白上下文（home / community / signals）。
  String _originForTab(int index) => switch (index) {
    2 => 'community',
    3 => 'signals',
    _ => 'home',
  };

  @override
  void dispose() {
    _healthTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (widget.controller == null) _home.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_lastSyncComplete && !_syncingBand) _lastBandSync = null;
      _checkHealth();
    }
  }

  bool get _healthViewVisible =>
      mounted &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState ==
              AppLifecycleState.resumed) &&
      ModalRoute.isCurrentOf(context) != false &&
      (_selectedIndex == 0 || _selectedIndex == 3) &&
      !_devicePageOpen &&
      !_menuOpen &&
      !_quickActionsOpen;

  void _checkHealth({bool refreshSignals = true}) {
    if (!_healthViewVisible ||
        _home.demoData ||
        AuthScope.maybeOf(context)?.isAuthenticated != true) {
      return;
    }
    if (refreshSignals) unawaited(_home.refreshSignals());
    unawaited(_syncBand());
  }

  Future<void> _refreshHealth() async {
    await _home.reload();
    await _syncBand(force: true);
  }

  Future<void> _syncBand({bool force = false}) async {
    if (!_healthViewVisible) return;
    final devices = _devices;
    final device = devices?.device;
    final auth = AuthScope.maybeOf(context);
    final token = AuthSession.instance.accessToken;
    final revision = AuthSession.instance.revision;
    if (_syncingBand ||
        !supportsNativeBand ||
        _home.demoData ||
        devices == null ||
        devices.isDemo ||
        devices.busy ||
        devices.loading ||
        device == null ||
        device.transportId == null ||
        auth?.isAuthenticated != true ||
        token == null) {
      return;
    }
    final now = DateTime.now();
    final account = auth?.userId;
    final last = _lastBandSync;
    final interval = Duration(
      minutes: _lastSyncComplete && device.connected ? 10 : 3,
    );
    if (!force &&
        last != null &&
        _lastBandId == device.id &&
        _lastBandAccount == account &&
        DateUtils.isSameDay(last, now) &&
        !now.isBefore(last) &&
        now.difference(last) < interval) {
      return;
    }
    _syncingBand = true;
    _lastBandSync = now;
    _lastBandId = device.id;
    _lastBandAccount = account;
    _lastSyncComplete = false;
    bool canContinue() =>
        _healthViewVisible &&
        AuthSession.instance.accessToken == token &&
        AuthSession.instance.revision == revision &&
        identical(_devices, devices) &&
        devices.device?.id == device.id &&
        devices.device?.bindingId == device.bindingId &&
        devices.device?.boundAt == device.boundAt &&
        devices.device?.connected == true;

    Future<bool> importSignals(Future<int> Function() sync) async {
      final complete = await _importHistory(sync);
      // Even an incomplete import can have committed some readings.
      if (canContinue()) unawaited(_home.refreshSignals());
      return complete;
    }

    final label = context.l10n.localeName.startsWith('pt')
        ? 'Sincronizando pulseira'
        : 'Syncing band';
    try {
      if (!device.connected) await devices.refresh();
      if (!canContinue() || devices.busy || devices.loading) return;
      final client = ApiClient.configured(config: widget.config);
      final gateway = NativeHeartBandGateway();
      try {
        await devices.syncHealthHistory(label, (current) async {
          final steps = await importSignals(
            () => BandStepsSync(client).sync(current),
          );
          if (!canContinue()) return;
          // Complete the two imports independently. Some bands report one
          // kind of history even when another stream is empty or times out.
          final sleep = await importSignals(
            () => BandSleepSync(client).sync(current),
          );
          if (!canContinue()) return;
          final heart = await importSignals(
            () => HeartHistorySync(client, gateway).sync(current),
          );
          if (!canContinue()) return;
          if (account == null) return;
          final exercise = await _importHistory(() async {
            final activities = await HomeBandActivityStore(
              account,
            ).read(current, DateTime.now());
            if (canContinue() && _devices?.device?.id == current.id) {
              setState(() {
                _bandActivityAccount = account;
                _bandActivities = activities;
              });
            }
            return activities.length;
          });
          if (canContinue()) {
            _lastSyncComplete = steps && sleep && heart && exercise;
          }
        });
      } finally {
        gateway.dispose();
        client.close();
      }
    } catch (error) {
      // Connection may be lost between refresh and acquiring the BLE operation.
      debugPrint('Band history interrupted: ${error.runtimeType}');
    } finally {
      _lastBandSync = DateTime.now();
      _syncingBand = false;
    }
  }

  Future<bool> _importHistory(Future<int> Function() sync) async {
    try {
      await sync();
      return true;
    } catch (e) {
      debugPrint('Band history sync did not finish: ${e.runtimeType}');
      return false;
    }
  }

  HomeBandActivity? _pendingBandActivity() {
    final account = AuthScope.maybeOf(context)?.userId;
    final deviceId = _devices?.device?.id;
    final now = DateTime.now();
    if (account == null ||
        account != _bandActivityAccount ||
        deviceId == null) {
      return null;
    }
    return _bandActivities
        .where(
          (activity) =>
              activity.device.id == deviceId &&
              activity.device.bindingId == _devices?.device?.bindingId &&
              activity.device.boundAt == _devices?.device?.boundAt &&
              DateUtils.isSameDay(activity.started, now),
        )
        .firstOrNull;
  }

  Future<void> _reviewBandActivity(
    HomeBandActivity activity, {
    required String activityId,
    int? effort,
    String? rejection,
  }) async {
    final account = AuthScope.maybeOf(context)?.userId;
    final token = AuthSession.instance.accessToken;
    if (account == null ||
        account != _bandActivityAccount ||
        token == null ||
        _pendingBandActivity()?.id != activity.id) {
      throw StateError('Exercise review is no longer current');
    }
    final store = HomeBandActivityStore(account);
    if (rejection != null) {
      await store.resolve(activity, 'dismissed:$rejection');
    } else {
      final client = ApiClient.configured(config: widget.config);
      try {
        await store.confirm(
          client,
          activity,
          token: token,
          activityId: activityId,
          effort: effort,
        );
      } finally {
        client.close();
      }
    }
    if (!mounted || AuthSession.instance.accessToken != token) return;
    setState(() {
      _bandActivities = _bandActivities
          .where((item) => item.id != activity.id)
          .toList();
    });
    if (rejection == null) unawaited(_home.reload());
  }

  bool _quickActionsOpen = false;
  Rect? _quickActionOrigin;
  bool _menuOpen = false;
  bool _profileMenuOpen = false;

  /// body 的 IndexedStack 索引（Atlas 是浮层，不占 body 槽位）。
  int get _bodyIndex => switch (_selectedIndex) {
    2 => 1,
    3 => 2,
    _ => 0,
  };

  /// 底部 tab 的 Atlas：滑出对话浮层（Assistente.jsx 的 folha 模式）。
  /// 打开来源跟随当前 tab——开场白按所在页面生成（home/community/signals）。
  void _openAtlasSheet() {
    AtlasOverlayScope.show(context, origin: _originForTab(_selectedIndex));
  }

  void _openQuickActions() {
    final box = _moreButtonKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    setState(() {
      _quickActionOrigin = box.localToGlobal(Offset.zero) & box.size;
      _quickActionsOpen = true;
    });
  }

  Future<void> _openSettings() async {
    final delay = AppMotion.enabled(context) ? AppMotion.drawer : Duration.zero;
    setState(() => _menuOpen = false);
    await Future<void>.delayed(delay);
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const AccountSettingsPage()),
    );
  }

  void _openProfile() => setState(() => _profileMenuOpen = true);

  Future<void> _enterProfile() async {
    setState(() => _profileMenuOpen = false);
    if (AppMotion.enabled(context)) {
      await Future<void>.delayed(AppMotion.drawer);
    }
    if (!mounted) return;
    final selected = await Navigator.of(
      context,
    ).push<int>(MaterialPageRoute(builder: (_) => const ProfilePage()));
    if (mounted && selected != null) _showTab(selected);
  }

  Future<void> _openDevice() async {
    if (_devicePageOpen) return;
    _devicePageOpen = true;
    final delay = _menuOpen && AppMotion.enabled(context)
        ? AppMotion.drawer
        : Duration.zero;
    setState(() => _menuOpen = false);
    try {
      if (delay != Duration.zero) await Future<void>.delayed(delay);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const DeviceManagementPage()),
      );
    } finally {
      _devicePageOpen = false;
    }
    _checkHealth();
  }

  void _otherMenuItem(String label) {
    setState(() => _menuOpen = false);
    if (label == context.l10n.diary || label == 'Diário') {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => HomeAccountGuard(
            controller: _home,
            child: HomeDiaryPage(controller: _home),
          ),
        ),
      );
      return;
    }
    if (label == context.l10n.activities) {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => HomeAccountGuard(
            controller: _home,
            child: const ActivityOverviewPage(),
          ),
        ),
      );
      return;
    }
    if (label == context.l10n.community) {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              HomeAccountGuard(controller: _home, child: const CommunityPage()),
        ),
      );
      return;
    }
    if (label == context.l10n.goals) {
      unawaited(_pushReference(context, _goalPlansPage()));
      return;
    }
    if (label == context.l10n.help) {
      final userId = AuthScope.maybeOf(context)?.userId;
      unawaited(
        _pushReference(
          context,
          HelpPage(openFeature: _openHelpFeature, userId: userId),
        ),
      );
      return;
    }
    AppNotice.show(
      context,
      kind: AppNoticeKind.info,
      message: context.l10n.comingSoon(label),
    );
  }

  Widget _guardReference(Widget child) =>
      HomeAccountGuard(controller: _home, child: child);

  Future<void> _pushReference(BuildContext context, Widget child) =>
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => _guardReference(child)));

  GoalPlansPage _goalPlansPage() => GoalPlansPage(
    config: widget.config,
    onRecord: _recordGoalEvidence,
    onDestinationSelected: _featureDestination,
    wrapRoute: _guardReference,
  );

  Future<void> _recordGoalEvidence(BuildContext routeContext, String metric) {
    if (metric == 'weight') {
      return _pushReference(routeContext, const ProfilePage());
    }
    if (metric == 'workouts') {
      return ActivityRegistrationSheet.show(routeContext);
    }
    return _pushReference(
      routeContext,
      DiaryPage(
        openRecord: true,
        initialTracker: switch (metric) {
          'pauses' => 'resp',
          'dose' => 'glp',
          'water' => 'agua',
          'cycle_log' => 'c_menstr',
          'meals' => 'almoco',
          _ => null,
        },
      ),
    );
  }

  Future<void> _openHelpFeature(BuildContext routeContext, String key) async {
    if (key == 'support') {
      if (!AtlasOverlayScope.ask(
        routeContext,
        routeContext.l10n.helpSupportPrompt,
      )) {
        AppNotice.error(routeContext, routeContext.l10n.homeUnavailable);
      }
      return;
    }
    if (key == 'breathe') return BreathingPage.show(routeContext);
    if (key == 'trip') return TravelPage.show(routeContext);
    if (key == 'body-alert') {
      final snapshot = _home.snapshot;
      final alert = snapshot?.alert;
      if (alert != null && snapshot != null) {
        return showHomeBodyAlert(
          routeContext,
          alert: alert,
          date: snapshot.date,
          demo: _home.demoData,
          config: widget.config,
        );
      }
      if (snapshot?.restingHeartRateAlert case final restingAlert?) {
        return showHomeRestingHeartRateAlert(routeContext, restingAlert);
      }
      AppNotice.show(
        routeContext,
        kind: AppNoticeKind.info,
        message: routeContext.l10n.helpNoBodyAlert,
      );
      return;
    }
    if (key == 'band-wrist' || key == 'firmware' || key == 'account-email') {
      final auth = AuthScope.maybeOf(routeContext);
      final device = DeviceScope.maybeOf(routeContext);
      final available = key == 'account-email'
          ? auth?.isAuthenticated == true
          : device?.device != null &&
                (key == 'firmware' || device?.isDemo == false);
      if (!available) {
        AppNotice.show(
          routeContext,
          kind: AppNoticeKind.info,
          message: key == 'account-email'
              ? routeContext.l10n.settingsUnavailable
              : routeContext.l10n.settingsPairRequired,
        );
        return;
      }
      if (key == 'band-wrist') {
        final band = device!.device!;
        return _pushReference(routeContext, BandWristPage(device: band));
      }
    }
    final page = switch (key) {
      'device' => const DeviceManagementPage(),
      'firmware' => const DeviceFirmwarePage(),
      'band-vibration' => const BandVibrationPage(),
      'account-email' => const AccountEmailPage(),
      'sleep' => SleepPage(config: widget.config, demo: _home.demoData),
      'heart' || 'ppg' || 'ppg-history' => HeartPage(
        config: widget.config,
        demo: _home.demoData,
        openRecording: key == 'ppg',
        openRecordingHistory: key == 'ppg-history',
        onDestinationSelected: _featureDestination,
      ),
      'steps' => homeSignalDestination(
        _home,
        HomeSignal.steps,
        onDestinationSelected: _featureDestination,
      ),
      'recovery' || 'energy' => VitalityPage(
        kind: key == 'energy' ? VitalityKind.energy : VitalityKind.recovery,
        demo: _home.demoData,
        onDestinationSelected: _featureDestination,
      ),
      'activity' => const ActivityOverviewPage(),
      'diary' => const DiaryPage(),
      'metabolism' => MetabolismPage(
        date: _home.date,
        demo: _home.demoData,
        config: widget.config,
      ),
      'rhythm' => RhythmPage(
        date: _home.date,
        demo: _home.demoData,
        config: widget.config,
      ),
      'cycle' => const ProfilePage(openCycleSettings: true),
      'map' => MapaPage(useDemoData: _home.demoData),
      'goals' => _goalPlansPage(),
      'membership' => const SubscriptionPage(),
      'settings' => const AccountSettingsPage(),
      'community' => const CommunityPage(),
      _ => null,
    };
    if (page != null) await _pushReference(routeContext, page);
  }

  void _featureDestination(int index) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    if (index == 1) {
      _openAtlasSheet();
      return;
    }
    _showTab(index);
  }

  void _showTab(int index) {
    final selection = _tabSelection;
    if (selection != null && selection.value != index) {
      selection.value = index;
      return;
    }
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
      _prepareAtlasGreeting();
    }
    _checkHealth();
  }

  Future<void> _handleQuickAction(AppQuickAction action) async {
    if (AppQuickActionNavigation.open(context, action, demo: _home.demoData)) {
      return;
    }
    if (action == AppQuickAction.dayReview || action == AppQuickAction.meal) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => HomeAccountGuard(
            controller: _home,
            child: HomeDiaryPage(
              controller: _home,
              openRecord: true,
              initialTracker: action == AppQuickAction.meal ? 'almoco' : null,
            ),
          ),
        ),
      );
      return;
    }
    AppNotice.show(
      context,
      kind: AppNoticeKind.info,
      message: context.l10n.comingSoon(
        action.localizedLabel(context.l10n).replaceAll('\n', ' '),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RootExitGuard(
      controller: RootExitScope.maybeOf(context) ?? _localExitController,
      enabled:
          _selectedIndex == 0 &&
          !_menuOpen &&
          !_profileMenuOpen &&
          !_quickActionsOpen,
      child: RootExitLease(
        active: _menuOpen || _profileMenuOpen || _quickActionsOpen,
        child: PopScope<Object?>(
          canPop: !_menuOpen && !_profileMenuOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop || ModalRoute.of(context)?.isCurrent != true) return;
            if (_quickActionsOpen) {
              return; // The overlay handles this back event.
            }
            if (_profileMenuOpen) {
              setState(() => _profileMenuOpen = false);
              return;
            }
            if (_menuOpen) {
              setState(() => _menuOpen = false);
            } else if (_selectedIndex != 0) {
              _showTab(0);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Scaffold(
                // 所有主标签都延伸到悬浮玻璃导航后方，保证导航始终从真实页面
                // 背景取样模糊，不露出 Scaffold 的固定深色底板。
                extendBody: true,
                backgroundColor: Colors.transparent,
                // Atlas 不是 tab 页：TabBar.jsx 里点 Atlas 从底部滑出对话浮层
                // （folha，盖住 tabbar），body 只驻留 Hoje / Comunidade / Saúde。
                // body 索引映射：0→Hoje、2→Comunidade、3→Saúde。
                body: IndexedStack(
                  index: _bodyIndex,
                  children: [
                    HomeContent(
                      controller: _home,
                      bandActivity: _pendingBandActivity(),
                      onReviewBandActivity: _reviewBandActivity,
                      config: widget.config,
                      onRefresh: _refreshHealth,
                      onMenu: () => setState(() => _menuOpen = true),
                      onProfile: _openProfile,
                      onDevice: _openDevice,
                      onDestinationSelected: _featureDestination,
                    ),
                    HomeAccountGuard(
                      controller: _home,
                      child: const CommunityPage(),
                    ),
                    HomeSignalsPage(
                      controller: _home,
                      showClose: false,
                      onDestinationSelected: _featureDestination,
                    ),
                  ],
                ),
                bottomNavigationBar: AppBottomNav(
                  selectedIndex: _selectedIndex,
                  moreButtonKey: _moreButtonKey,
                  moreOpen: _quickActionsOpen,
                  onDestinationSelected: (index) {
                    if (index == 1) {
                      _openAtlasSheet();
                      return;
                    }
                    _showTab(index);
                  },
                  onMorePressed: _openQuickActions,
                ),
              ),
              if (_quickActionsOpen)
                Positioned.fill(
                  child: AppQuickActionsOverlay(
                    origin: _quickActionOrigin!,
                    onClose: () => setState(() => _quickActionsOpen = false),
                    onActionSelected: _handleQuickAction,
                  ),
                ),
              ProfileSummaryDrawer(
                visible: _profileMenuOpen,
                onClose: () => setState(() => _profileMenuOpen = false),
                onProfile: _enterProfile,
                initialProfile: {
                  'fullName': _home.snapshot?.firstName ?? 'BYND',
                  'avatarUrl': _home.snapshot?.avatarUrl,
                },
              ),
              AppSideMenu(
                visible: _menuOpen,
                onClose: () => setState(() => _menuOpen = false),
                onSettings: _openSettings,
                onDevice: _openDevice,
                onOtherSelected: _otherMenuItem,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
