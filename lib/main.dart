import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/auth/auth_controller.dart';
import 'core/auth/auth_scope.dart';
import 'core/bootstrap/app_bootstrap.dart';
import 'core/config/app_config.dart';
import 'core/localization/app_locale_controller.dart';
import 'l10n/app_locale_controller.dart' as legacy_l10n;
import 'l10n/generated/app_localizations.dart';

import 'design_system/theme/app_theme.dart';
import 'design_system/navigation/root_exit_guard.dart';
import 'features/atlas/data/atlas_repository.dart';
import 'features/device/application/device_controller.dart';
import 'features/home/application/home_controller.dart';
import 'features/auth/presentation/auth_gate.dart';

Future<void> main() async {
  final config = await AppBootstrap.initialize();
  runApp(ByndApp(config: config));
}

class ByndApp extends StatefulWidget {
  const ByndApp({
    this.deviceController,
    this.homeController,
    this.atlasRepository,
    this.authController,
    this.config,
    this.localeController,
    super.key,
  });
  final DeviceController? deviceController;
  final HomeController? homeController;
  final AtlasRepository? atlasRepository;
  final AuthController? authController;
  final AppConfig? config;
  final AppLocaleController? localeController;
  @override
  State<ByndApp> createState() => _ByndAppState();
}

class _ByndAppState extends State<ByndApp> with WidgetsBindingObserver {
  late final AuthController _auth;
  Timer? _openRetry;
  int? _reportedSession;

  void _reportOpen() {
    if (!mounted ||
        !_auth.isAuthenticated ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        _reportedSession == _auth.sessionRevision) {
      return;
    }
    final revision = _auth.sessionRevision;
    _reportedSession = revision;
    _openRetry?.cancel();
    unawaited(
      _auth.recordAppOpen().catchError((Object _) {
        if (!mounted || _reportedSession != revision) return;
        _reportedSession = null;
        _openRetry = Timer(const Duration(minutes: 1), _reportOpen);
      }),
    );
  }

  late final legacy_l10n.AppLocaleController _legacyLocale;

  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final RootExitController _rootExit = RootExitController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _auth = widget.authController ?? AuthRuntime.create(config: widget.config);
    _legacyLocale = legacy_l10n.AppLocaleController(
      initialLocale:
          (widget.localeController ?? AppLocaleController.instance).value,
    )..load();
    _legacyLocale.addListener(_syncApiLocale);
    _syncApiLocale();
    // 恢复会话元数据；不阻塞首帧，进程被杀后重进也能带回登录态。
    _auth.addListener(_reportOpen);
    unawaited(_auth.restore().then((_) => _reportOpen()));
  }

  @override
  void dispose() {
    _openRetry?.cancel();
    _auth.removeListener(_reportOpen);
    WidgetsBinding.instance.removeObserver(this);
    if (widget.authController == null) _auth.dispose();
    _legacyLocale.removeListener(_syncApiLocale);
    _legacyLocale.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reportedSession = null;
      _reportOpen();
      unawaited(_auth.checkAppleAuthorization());
    }
  }

  void _syncApiLocale() {
    (widget.localeController ?? AppLocaleController.instance).value =
        _legacyLocale.locale;
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: _auth,
      child: ListenableBuilder(
        listenable: _legacyLocale,
        builder: (context, _) => MaterialApp(
          title: AppConfig.applicationName,
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messengerKey,
          navigatorObservers: [_rootExit],
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            scrollbars: false,
          ),
          locale: _legacyLocale.locale,
          supportedLocales: const [Locale('pt', 'BR'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.dark,
          home: legacy_l10n.AppLocaleScope(
            controller: _legacyLocale,
            child: RootExitScope(
              controller: _rootExit,
              child: AuthGate(
                homeController: widget.homeController,
                deviceController: widget.deviceController,
                atlasRepository: widget.atlasRepository,
                localeController: widget.localeController,
                config: widget.config ?? AppConfig.current,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
