import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/auth/auth_scope.dart';
import '../../../../core/auth/auth_session.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/local_timezone.dart';
import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../atlas/presentation/pages/atlas_chat_page.dart';
import '../../../sleep/application/sleep_reminders.dart';
import '../../../sleep/presentation/pages/sleep_page.dart';
import '../../../travel/data/travel_plan.dart';
import '../../../travel/presentation/travel_page.dart';
import '../../../vitality/domain/vitality_models.dart';
import '../../../vitality/presentation/pages/vitality_page.dart';
import '../../application/home_controller.dart';
import '../../data/home_band_activity.dart';
import '../../domain/home_models.dart';
import '../../home_sky_background.dart';
import '../home_signal_destination.dart';
import '../pages/home_signals_page.dart';
import 'home_account_guard.dart';
import 'home_band_activity_sheet.dart';
import 'home_beyond_section.dart';
import 'home_customize_sheet.dart';
import 'home_cycle_section.dart';
import 'home_diary_section.dart';
import 'home_direction_hero.dart';
import 'home_direction_sheet.dart';
import 'home_goal_section.dart';
import 'home_notice_carousel.dart';
import 'home_signals_section.dart';
import 'home_tips_sheet.dart';

class HomeContent extends StatefulWidget {
  const HomeContent({
    required this.controller,
    required this.onMenu,
    required this.onProfile,
    required this.onDevice,
    this.config,
    this.onRefresh,
    this.onDestinationSelected,
    this.bandActivity,
    this.onReviewBandActivity,
    super.key,
  });

  final HomeController controller;
  final ValueChanged<int>? onDestinationSelected;
  final VoidCallback onMenu, onProfile, onDevice;
  final RefreshCallback? onRefresh;
  final AppConfig? config;
  final HomeBandActivity? bandActivity;
  final HomeBandActivityReview? onReviewBandActivity;

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  static const _headerHeight = 90.0;
  final _scroll = ScrollController();
  final _glass = ValueNotifier<double>(0);
  final _noticeAnchor = GlobalKey();
  final _signalsAnchor = GlobalKey();
  String? _tipsAccount;
  String? _travelAccount;
  TravelPlan? _travel;
  int _travelRequest = 0;

  HomeController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_scrolled);
    TravelPlanStore.revision.addListener(_travelChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final account = AuthScope.maybeOf(context)?.userId;
    if (account != _travelAccount) {
      _travelAccount = account;
      _travel = null;
      _travelChanged();
    }
  }

  void _travelChanged() {
    final request = ++_travelRequest;
    final account = _travelAccount;
    if (account != null) unawaited(_loadTravel(account, request));
  }

  Future<void> _loadTravel(String account, int request) async {
    TravelPlan? trip;
    try {
      trip = await TravelPlanStore(account).load();
    } catch (_) {
      // A missing or unreadable local plan must leave the rest of home usable.
    }
    if (mounted && request == _travelRequest) setState(() => _travel = trip);
  }

  Future<void> _changeBedtime() async {
    final date = controller.date;
    final previous = controller.snapshot?.feed.bedtime;
    final session = AuthSession.instance;
    final token = session.accessToken;
    final portuguese = Localizations.localeOf(context).languageCode == 'pt';
    final reminders = SleepReminders.instance;
    await _open(
      SleepPage(
        date: date,
        demo: controller.demoData,
        config: widget.config,
        openPreferences: true,
      ),
    );
    if (!mounted || session.accessToken != token) return;
    await controller.reload();
    final plan = controller.snapshot?.feed.bedtime;
    if (!mounted ||
        session.accessToken != token ||
        controller.demoData ||
        !reminders.supported ||
        previous == null ||
        plan == null ||
        !DateUtils.isSameDay(date, controller.date)) {
      return;
    }
    final oldTime = SleepReminders.tonightSlot(
      date,
      previous.hour,
      previous.minute,
    );
    final newTime = SleepReminders.tonightSlot(date, plan.hour, plan.minute);
    if (oldTime == newTime) return;
    try {
      if (!await reminders.hasTonight(oldTime)) return;
      await reminders.setTonight(
        newTime,
        timezone: localIanaTimezone(newTime),
        portuguese: portuguese,
        enabled: newTime.isAfter(DateTime.now()),
        isCurrentAccount: () => session.accessToken == token,
      );
    } catch (_) {
      if (mounted && session.accessToken == token) {
        AppNotice.error(context, context.l10n.homeTonightNoticeError);
      }
    }
  }

  void _scrolled() {
    _glass.value = (_scroll.offset / 105).clamp(0.0, 1.0);
  }

  void _offerTips(String? account, bool hasNotices) {
    if (account == null || account.isEmpty || _tipsAccount == account) return;
    _tipsAccount = account;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        final preferences = await SharedPreferences.getInstance();
        final key = 'home.feed.tips.v1.$account';
        if (!mounted ||
            _tipsAccount != account ||
            preferences.getBool(key) == true ||
            ModalRoute.isCurrentOf(context) != true) {
          return;
        }
        await showAppContentSheet<void>(
          context,
          (_) => HomeTipsSheet(hasNotices: hasNotices, onTip: _scrollToTip),
          glass: true,
          heightFactor: .38,
        );
        await preferences.setBool(key, true);
        if (mounted && _tipsAccount == account && _scroll.hasClients) {
          _scroll.jumpTo(0);
        }
      } catch (_) {
        // The guide never prevents access to the feed.
      }
    });
  }

  void _scrollToTip(HomeTip tip) {
    final anchor = switch (tip) {
      HomeTip.direction => null,
      HomeTip.notices => _noticeAnchor.currentContext,
      HomeTip.signals => _signalsAnchor.currentContext,
    };
    if (anchor == null) return;
    Scrollable.ensureVisible(
      anchor,
      alignment: .24,
      duration: AppMotion.enabled(context)
          ? AppMotion.homeExpand
          : Duration.zero,
      curve: AppMotion.pageCurve,
    );
  }

  @override
  void dispose() {
    TravelPlanStore.revision.removeListener(_travelChanged);
    _scroll.dispose();
    _glass.dispose();
    super.dispose();
  }

  Future<void> _open(Widget child) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => HomeAccountGuard(controller: controller, child: child),
    ),
  );

  void _openSignal(HomeSignal signal) => _open(
    homeSignalDestination(
      controller,
      signal,
      onDestinationSelected: widget.onDestinationSelected,
    ),
  );

  void _openEnergy() => _open(
    VitalityPage(
      kind: VitalityKind.energy,
      date: controller.date,
      demo: controller.demoData,
      onDestinationSelected: widget.onDestinationSelected,
    ),
  );

  void _customize() => showAppContentSheet<void>(
    context,
    (_) => HomeAccountGuard(
      controller: controller,
      child: HomeCustomizeSheet(controller: controller),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    if (viewport.width < 120 || viewport.height < 120) {
      return const ColoredBox(color: AppHomeStyle.canvas);
    }
    final safeTop = math.max(18.0, MediaQuery.paddingOf(context).top);
    final header = safeTop + _headerHeight;
    final auth = AuthScope.maybeOf(context);
    final userId = auth?.userId;
    return ColoredBox(
      color: AppHomeStyle.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final snapshot = controller.snapshot;
              if (auth != null && snapshot != null) {
                _offerTips(userId ?? snapshot.userId, _hasNotices(snapshot));
              }
              return Stack(
                children: [
                  RefreshIndicator(
                    onRefresh: widget.onRefresh ?? controller.reload,
                    color: AppColors.textPrimary,
                    backgroundColor: AppColors.surface,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      key: const PageStorageKey('home-scroll'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: AppHomeStyle.feedGradient,
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: viewport.height * .9,
                              child: const HomeSkyBackground(),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: header),
                                if (snapshot == null)
                                  _loadingOrError(viewport.height - header)
                                else
                                  ..._sections(
                                    context,
                                    snapshot,
                                    math.max(
                                      270,
                                      viewport.height - safeTop - 182,
                                    ),
                                  ),
                                const SizedBox(height: AppHomeStyle.sectionGap),
                                HomeBeyondSection(
                                  key: ValueKey(controller.accountRevision),
                                  controller: controller,
                                  config: widget.config,
                                  userId: userId,
                                  onDestinationSelected:
                                      widget.onDestinationSelected,
                                ),
                                const SizedBox(height: 112),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _header(context, safeTop, header),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _sections(
    BuildContext context,
    HomeSnapshot snapshot,
    double heroHeight,
  ) {
    final l = context.l10n;
    final userId = AuthScope.maybeOf(context)?.userId;
    final hasNotice = _hasNotices(snapshot);
    final travel = _travelAccount == userId ? _travel : null;
    return [
      TweenAnimationBuilder<double>(
        key: ValueKey((
          controller.accountRevision,
          snapshot.date,
          controller.locale,
        )),
        tween: Tween(begin: 0, end: 1),
        duration: AppMotion.enabled(context)
            ? AppMotion.homeEnter
            : Duration.zero,
        curve: AppMotion.pageCurve,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: child,
          ),
        ),
        child: HomeDirectionHero(
          snapshot: snapshot,
          minHeight: heroHeight,
          narrative: controller.narrative,
          onDirection: () => _openDirection(snapshot),
          notices: hasNotice
              ? HomeNoticeCarousel(
                  key: _noticeAnchor,
                  snapshot: snapshot,
                  demo: controller.demoData,
                  config: widget.config,
                  challenge: controller.challenge,
                  onMarkChallenge: controller.markChallenge,
                  wrapRoute: (child) =>
                      HomeAccountGuard(controller: controller, child: child),
                  bedtime: _hasBedtime(snapshot) ? snapshot.feed.bedtime : null,
                  onBedtime: _changeBedtime,
                  travel: travel,
                  travelDays: travel?.homeNoticeDays(controller.now),
                  onTravel: travel == null
                      ? null
                      : () => TravelPage.openPlan(
                          context,
                          TravelPlanStore(userId),
                          travel,
                          wrapRoute: (child) => HomeAccountGuard(
                            controller: controller,
                            child: child,
                          ),
                        ),
                  activity: widget.bandActivity,
                  onReviewActivity: widget.onReviewBandActivity,
                )
              : null,
        ),
      ),
      const SizedBox(height: 12),
      if (snapshot.partial)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppHomeStyle.gutter,
            0,
            AppHomeStyle.gutter,
            10,
          ),
          child: Text(l.homePartial, style: AppHomeStyle.label),
        ),
      HomeSignalsSection(
        key: _signalsAnchor,
        snapshot: snapshot,
        signals: controller.signals,
        onSignal: _openSignal,
        onCustomize: _customize,
        onAll: () => _open(
          HomeSignalsPage(
            controller: controller,
            onDestinationSelected: widget.onDestinationSelected,
          ),
        ),
      ),
      const SizedBox(height: AppHomeStyle.sectionGap),
      HomeCycleSection(
        key: ValueKey((snapshot.userId, snapshot.date)),
        preview: snapshot.feed.cycle,
        date: snapshot.date,
        today: controller.now,
        config: widget.config,
        onChanged: controller.reload,
      ),
      const SizedBox(height: AppHomeStyle.sectionGap),
      HomeDiarySection(
        key: ValueKey('diary-${controller.accountRevision}'),
        controller: controller,
        date: snapshot.date,
        config: widget.config,
      ),
      const SizedBox(height: AppHomeStyle.sectionGap),
      HomeGoalSection(
        snapshot: snapshot,
        onOpenSleep: () => _openSignal(HomeSignal.sleep),
        onOpenEnergy: _openEnergy,
      ),
    ];
  }

  bool _hasBedtime(HomeSnapshot snapshot) =>
      controller.day == 0 &&
      snapshot.feed.bedtime != null &&
      controller.now.hour >= 19;

  bool _hasNotices(HomeSnapshot snapshot) =>
      controller.day == 0 &&
      (snapshot.alert != null ||
          snapshot.restingHeartRateAlert != null ||
          controller.demoData ||
          controller.challenge != null ||
          widget.bandActivity != null ||
          _travel?.homeNoticeDays(controller.now) != null ||
          _hasBedtime(snapshot));

  void _openDirection(HomeSnapshot snapshot) {
    final l = context.l10n;
    final narrative = controller.narrative;
    final statDate = homeDateKey(snapshot.date);
    final question = l.homeAtlasQuestion(
      statDate,
      narrative?.title ?? snapshot.title,
    );
    if (!controller.demoData &&
        AtlasOverlayScope.ask(context, question, statDate: statDate)) {
      return;
    }
    showAppContentSheet<void>(
      context,
      (_) => HomeAccountGuard(
        controller: controller,
        child: HomeDirectionSheet(snapshot: snapshot, narrative: narrative),
      ),
    );
  }

  Widget _loadingOrError(double height) {
    final l = context.l10n;
    return SizedBox(
      height: math.max(250.0, height),
      child: Center(
        child: controller.loading
            ? const AppLoadingIndicator()
            : Padding(
                padding: const EdgeInsets.all(AppHomeStyle.gutter),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.error?.code == 'authentication_required'
                          ? l.homeSignIn
                          : l.homeUnavailable,
                      textAlign: TextAlign.center,
                      style: AppHomeStyle.section,
                    ),
                    const SizedBox(height: 13),
                    AppButton(label: l.homeRetry, onPressed: controller.reload),
                    TextButton(
                      onPressed: widget.onDevice,
                      child: Text(l.homeOpenDevice),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _header(BuildContext context, double safeTop, double header) =>
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: ValueListenableBuilder<double>(
          valueListenable: _glass,
          builder: (context, progress, _) => Column(
            children: [
              ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 12 * progress,
                    sigmaY: 12 * progress,
                  ),
                  child: ColoredBox(
                    color: AppHomeStyle.headerScrim.withValues(
                      alpha: .9 * progress,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppHomeStyle.gutter,
                        safeTop,
                        AppHomeStyle.gutter,
                        3,
                      ),
                      child: AppPageHeader(
                        height: 40,
                        padding: EdgeInsets.zero,
                        leading: IconButton(
                          onPressed: widget.onMenu,
                          tooltip: context.l10n.menu,
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                          icon: const AppSvgIcon(AppSvgAssets.menu, size: 22),
                        ),
                        title: const AppSvgIcon(
                          AppSvgAssets.logo,
                          label: 'BYND',
                          width: 72.5,
                          height: 15,
                        ),
                        trailing: IconButton(
                          tooltip: context.l10n.profile,
                          onPressed: widget.onProfile,
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerRight,
                          icon: const AppSvgIcon(
                            'assets/icons/site/home-profile.svg',
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (progress < 1)
                IgnorePointer(
                  ignoring: progress > .55,
                  child: Opacity(
                    opacity: 1 - progress,
                    child: SizedBox(
                      height: header - safeTop - 43,
                      child: DayStrip(
                        day: controller.day,
                        onDayChanged: controller.setDay,
                        showCalendarIcon: true,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}
