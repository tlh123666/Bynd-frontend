import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_locale_controller.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/navigation/app_tab_navigation.dart';
import '../../home/application/home_controller.dart';
import '../../home/home_page.dart';
import '../../device/application/device_controller.dart';
import '../../device/application/device_scope.dart';
import '../../atlas/application/atlas_scope.dart';
import '../../atlas/application/atlas_session_store.dart';
import '../../atlas/data/atlas_repository.dart';
import '../../atlas/presentation/pages/atlas_chat_page.dart';
import '../../membership/data/subscription_service.dart';
import 'login_page.dart';
import '../../sleep/application/sleep_reminder_scope.dart';
import '../../activity/presentation/widgets/activity_session_recovery_host.dart';

/// Changing accounts replaces the complete inner navigation stack. Private
/// pages and forms cannot survive logout underneath a new login screen.
class AuthGate extends StatelessWidget {
  const AuthGate({
    required this.config,
    this.homeController,
    this.deviceController,
    this.atlasRepository,
    this.localeController,
    super.key,
  });
  final AppConfig config;
  final HomeController? homeController;
  final DeviceController? deviceController;
  final AtlasRepository? atlasRepository;
  final AppLocaleController? localeController;
  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final demo = config.demoData && !auth.didSignOut && !auth.isAuthenticated;
    if (auth.status == AuthStatus.locked) return const _FaceIdGate();
    if (auth.status == AuthStatus.restoring && !demo) {
      return Scaffold(
        backgroundColor: AppColors.homeCanvas,
        body: Center(
          child: AppLoadingIndicator(label: context.l10n.authRestore),
        ),
      );
    }
    final home = auth.isAuthenticated || demo;
    final identity = demo
        ? 'auth-demo-home'
        : 'auth-${home ? 'home' : 'login'}-${auth.sessionRevision}';
    final navigator = _AuthNavigator(
      key: ValueKey(identity),
      page: home
          ? HomePage(controller: homeController, config: config)
          : const LoginPage(),
    );
    return home
        ? _AuthenticatedServices(
            key: ValueKey('services-$identity'),
            config: config,
            devices: deviceController,
            atlas: atlasRepository,
            locale: localeController,
            // Animate only the incoming stack. Never retain a previous user's routes.
            child: ColoredBox(
              color: AppColors.homeCanvas,
              child: TweenAnimationBuilder<double>(
                key: const Key('auth-home-entry'),
                tween: Tween(begin: 0, end: 1),
                duration: AppMotion.enabled(context)
                    ? AppMotion.veil
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                builder: (_, value, child) =>
                    Opacity(opacity: value, child: child),
                child: navigator,
              ),
            ),
          )
        : SleepReminderScope(
            config: config,
            authenticated: false,
            child: navigator,
          );
  }
}

class _FaceIdGate extends StatefulWidget {
  const _FaceIdGate();

  @override
  State<_FaceIdGate> createState() => _FaceIdGateState();
}

class _FaceIdGateState extends State<_FaceIdGate> {
  bool _busy = false;

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() => _busy = true);
    final auth = AuthScope.of(context);
    final l = context.l10n;
    var unlocked = false;
    try {
      unlocked = await auth.unlockWithFaceId(l.settingsFaceIdReason);
    } catch (_) {
      // The email sign-in path remains available if local verification fails.
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!unlocked) AppNotice.error(context, l.settingsFaceIdError);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final l = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.homeCanvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.face, size: 40),
                const SizedBox(height: 16),
                Text(l.settingsFaceId, style: AppHealthStyle.title),
                const SizedBox(height: 8),
                Text(l.settingsFaceIdReason, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                AppButton(
                  label: l.settingsFaceIdUnlock,
                  onPressed: _unlock,
                  loading: _busy,
                ),
                TextButton(
                  onPressed: _busy ? null : auth.logout,
                  child: Text(l.authEmailContinue),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthNavigator extends StatefulWidget {
  const _AuthNavigator({required this.page, super.key});
  final Widget page;
  @override
  State<_AuthNavigator> createState() => _AuthNavigatorState();
}

class _AuthNavigatorState extends State<_AuthNavigator> {
  final _navigator = GlobalKey<NavigatorState>();
  final _tabSelection = ValueNotifier(0);

  @override
  void dispose() {
    _tabSelection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTabNavigation(
    selection: _tabSelection,
    child: NavigatorPopHandler<Object?>(
      onPopWithResult: (result) => _navigator.currentState?.maybePop(result),
      child: AppNavigatorVisibility(
        active: ModalRoute.isCurrentOf(context) ?? true,
        child: Navigator(
          key: _navigator,
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => widget.page),
        ),
      ),
    ),
  );
}

/// Device and Atlas lifetimes follow the authenticated route stack, so a
/// subsequent account starts with fresh private state and a closed BLE link.
class _AuthenticatedServices extends StatefulWidget {
  const _AuthenticatedServices({
    required this.config,
    required this.child,
    this.devices,
    this.atlas,
    this.locale,
    super.key,
  });
  final AppConfig config;
  final Widget child;
  final DeviceController? devices;
  final AtlasRepository? atlas;
  final AppLocaleController? locale;
  @override
  State<_AuthenticatedServices> createState() => _AuthenticatedServicesState();
}

class _AuthenticatedServicesState extends State<_AuthenticatedServices> {
  late final DeviceController _devices;
  late final AtlasRepository _atlas;
  late final AtlasSessionStore _atlasSessions;
  String? _identifiedUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // RevenueCat's app user id must match the backend user id: promotional
    // entitlements (band purchase / launch offer) are granted by that id, and
    // the webhook reports the same id back to user_subscriptions.
    final auth = AuthScope.maybeOf(context);
    final userId = auth?.userId;
    final accessToken = auth?.accessToken;
    if (userId != null && accessToken != null) {
      SubscriptionService.bindAccount(userId, accessToken);
    }
    if (userId != null && userId.isNotEmpty && userId != _identifiedUserId) {
      _identifiedUserId = userId;
      unawaited(SubscriptionService.instance.identify(userId));
    }
  }

  @override
  void initState() {
    super.initState();
    _devices =
        widget.devices ??
        DeviceRuntime.create(config: widget.config, locale: widget.locale);
    _atlas =
        widget.atlas ??
        AtlasRuntime.create(config: widget.config, locale: widget.locale);
    _atlasSessions = AtlasSessionStore(_atlas);
    unawaited(_devices.initialize());
  }

  @override
  void dispose() {
    if (widget.devices == null) _devices.dispose();
    _atlasSessions.dispose();
    if (widget.atlas == null) _atlas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DeviceScope(
    controller: _devices,
    child: AtlasScope(
      repository: _atlas,
      sessions: _atlasSessions,
      child: SleepReminderScope(
        config: widget.config,
        child: ActivitySessionRecoveryHost(
          child: _AtlasOverlayHost(child: widget.child),
        ),
      ),
    ),
  );
}

/// Atlas remains in the same render tree as the authenticated Navigator. This
/// lets [ImageFiltered] blur the actual page subtree instead of sampling
/// through a transparent route, which is unreliable on some Android GPUs.
class _AtlasOverlayHost extends StatefulWidget {
  const _AtlasOverlayHost({required this.child});

  final Widget child;

  @override
  State<_AtlasOverlayHost> createState() => _AtlasOverlayHostState();
}

class _AtlasOverlayHostState extends State<_AtlasOverlayHost> {
  String? _sessionKey;
  String? _origin;
  String? _initialQuestion;
  String? _initialStatDate;
  var _session = 0;
  var _visible = false;
  var _backgroundBlurFactor = 1.0;

  void _open(
    String origin, {
    String? question,
    String? statDate,
    String? sessionKey,
  }) {
    setState(() {
      _origin = origin;
      _sessionKey = sessionKey ?? origin;
      _initialQuestion = question;
      _initialStatDate = statDate;
      _session++;
      _visible = false;
      _backgroundBlurFactor = 1;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _origin != null) setState(() => _visible = true);
    });
  }

  void _close() => setState(() {
    _visible = false;
    _origin = null;
    _backgroundBlurFactor = 1;
  });

  void _setBackgroundBlur(double value) {
    final next = value.clamp(0.0, 1.0);
    if ((next - _backgroundBlurFactor).abs() < .002) return;
    setState(() => _backgroundBlurFactor = next);
  }

  @override
  Widget build(BuildContext context) {
    final atlasOpen = _origin != null;
    return PopScope(
      canPop: !atlasOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && atlasOpen) _close();
      },
      child: AtlasOverlayScope(
        open: _open,
        openPage: (origin, key, {question, statDate}) => _open(
          origin,
          sessionKey: key,
          question: question,
          statDate: statDate,
        ),
        openQuestion: (origin, question, {statDate}) =>
            _open(origin, question: question, statDate: statDate),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              enabled: atlasOpen,
              imageFilter: ImageFilter.blur(
                sigmaX: 14 * _backgroundBlurFactor,
                sigmaY: 14 * _backgroundBlurFactor,
              ),
              child: AbsorbPointer(absorbing: atlasOpen, child: widget.child),
            ),
            if (atlasOpen)
              AnimatedSlide(
                offset: _visible ? Offset.zero : const Offset(0, 1),
                duration: const Duration(milliseconds: 420),
                curve: const Cubic(0.32, 0.72, 0, 1),
                child: AtlasChatPage(
                  key: ValueKey('atlas-overlay-$_session'),
                  origin: _origin!,
                  sessionKey: _sessionKey,
                  initialQuestion: _initialQuestion,
                  initialStatDate: _initialStatDate,
                  onClose: _close,
                  onBackgroundBlurChanged: _setBackgroundBlur,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
