import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'dart:async';

import '../auth/auth_session.dart';
import '../config/app_config.dart';
import '../config/app_config_loader.dart';
import '../localization/app_locale_controller.dart';
import '../push/push_service.dart';
import '../utils/local_timezone.dart';
import '../../features/membership/data/subscription_service.dart';

abstract final class AppBootstrap {
  static Future<AppConfig> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    final config = await AppConfigLoader.load();
    try {
      await AuthSession.instance.restore();
    } catch (_) {
      if (kDebugMode) {
        debugPrint('BYND: secure session unavailable; continuing signed out.');
      }
    }
    try {
      await AppLocaleController.instance.initialize();
    } catch (_) {
      if (kDebugMode) debugPrint('BYND: using the default application locale.');
    }
    await initializeLocalTimezone();
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    // 当前推送仅接入 Android/iOS 的原生 Firebase 配置；Web 未配置时不启动原生推送服务。
    if (!kIsWeb) unawaited(PushService().initialize());
    // Store SDK init only needs the public key; binding the RevenueCat
    // customer to the backend account id happens in the authenticated shell,
    // where AuthScope exposes the signed-in user id.
    unawaited(SubscriptionService.instance.initialize());
    if (kDebugMode) {
      debugPrint(
        'BYND ${config.environment.name}: ${config.apiV1BaseUrl} (device demo: ${config.deviceDemo})',
      );
    }
    return config;
  }
}
