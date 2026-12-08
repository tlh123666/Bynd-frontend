import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../auth/auth_session.dart';
import '../localization/app_locale_controller.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// 远程推送（FCM/APNs）接线。
///
/// 职责：
/// 1. 初始化 Firebase（读 GoogleService-Info.plist / google-services.json）；
/// 2. 请求通知权限；
/// 3. 登录后把 FCM token 上报 `POST /api/v1/me/push/token`，登出后注销；
/// 4. token 轮换（onTokenRefresh）自动重新上报；
/// 5. 前台收到通知时用本地通知展示（后台由系统托盘接管）。
///
/// 全部失败软着陆：Firebase 未配置/权限被拒/上报失败都不影响 App 启动，
/// 只打 debug 日志。
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // 数据消息在后台仅记录，不弹 UI（notification 消息由系统托盘展示）。
  debugPrint('BYND push: background message ${message.messageId}');
}

class PushService {
  PushService({ApiClient? client, AuthSession? session})
    : _client = client ?? ApiClient.configured(),
      _session = session ?? AuthSession.instance;

  final ApiClient _client;
  final AuthSession _session;
  bool _started = false;
  String? _currentToken;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  void Function()? _authListener;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _androidChannelId = 'bynd_push';
  static const String _androidChannelName = 'BYND notifications';

  Future<void> initialize() async {
    if (_started) return;
    _started = true;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('BYND push: Firebase unavailable ($e); push disabled.');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 前台通知必须靠本地通知插件弹 UI：FCM 在前台只把消息交给 onMessage，
    // 系统不会自动显示。插件不初始化时 show() 会抛异常并被下方 catch 吞掉，
    // 表现为「App 开着但收不到任何通知」。Android 8+ 还要先建 channel，
    // Android 13+ 要运行时权限。后台消息由系统托盘展示，不走这段。
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings();
      await _localNotifications.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
      );
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _androidChannelId,
          _androidChannelName,
          description: 'Notificações do BYND',
          importance: Importance.defaultImportance,
        ),
      );
      await androidPlugin?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('BYND push: local notifications setup failed ($e).');
    }

    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
    } catch (e) {
      debugPrint('BYND push: permission request failed ($e).');
    }

    _foregroundSub = FirebaseMessaging.onMessage.listen(_showForeground);
    // 用 onTokenRefresh（传统 FCM registration token，150+ 字符），不要用
    // onRegistered：后者返回的是 22 字符的 FID，只能用于 direct-send，
    // 后端 FCM HTTP v1 messages:send 不接受，推送会静默送不到。
    // ignore: deprecated_member_use
    _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen(
      (token) => unawaited(_registerToken(token)),
    );
    // 登录/登出时上报或注销 token。
    _authListener = () => unawaited(_syncWithAuthState());
    _session.addListener(_authListener!);

    await _syncWithAuthState();
  }

  Future<void> _syncWithAuthState() async {
    if (!_session.isAuthenticated) {
      final token = _currentToken;
      if (token != null) {
        try {
          await _client.request(
            'DELETE',
            ApiEndpoints.pushToken,
            body: {'token': token},
          );
        } catch (e) {
          debugPrint('BYND push: token removal failed ($e).');
        }
      }
      return;
    }
    try {
      // 后端走 FCM HTTP v1 messages:send，只认传统 registration token。
      // 不要调用 register()：它走 FID 路径，且 manifest 里的 FID 开关会
      // 禁用 getToken()。这里直接读 getToken()，轮换由 onTokenRefresh 接管。
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _registerToken(token);
    } catch (e) {
      debugPrint('BYND push: registration failed ($e).');
    }
  }

  Future<void> _registerToken(String token) async {
    _currentToken = token;
    if (!_session.isAuthenticated) return;
    try {
      await _client.request(
        'POST',
        ApiEndpoints.pushToken,
        body: {
          'token': token,
          'platform': Platform.isIOS ? 'ios' : 'android',
          'locale': AppLocaleController.instance.value.toLanguageTag(),
        },
      );
    } catch (e) {
      debugPrint('BYND push: token registration failed ($e).');
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    try {
      await _localNotifications.show(
        id: notification.hashCode,
        title: notification.title ?? 'BYND',
        body: notification.body ?? '',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannelId,
            _androidChannelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('BYND push: foreground display failed ($e).');
    }
  }

  /// 仅供测试注入与长期清理使用。
  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    if (_authListener != null) _session.removeListener(_authListener!);
  }
}
