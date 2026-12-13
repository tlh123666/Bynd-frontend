import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'push_token_registration.dart';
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

class PushService with WidgetsBindingObserver {
  PushService({ApiClient? client, AuthSession? session})
    : _injectedClient = client,
      _session = session ?? AuthSession.instance;

  final ApiClient? _injectedClient;
  String? _registrationAccessToken;
  late final ApiClient _client =
      _injectedClient ??
      ApiClient.configured(
        session: _session,
        tokenProvider: () async => _registrationAccessToken,
      );
  late final PushTokenRegistration _registration = PushTokenRegistration(
    session: _session,
    // HTTP v1 requires the registration token, not the installation ID.
    // ignore: deprecated_member_use
    readToken: () => FirebaseMessaging.instance.getToken(),
    send: _sendRegistration,
  );
  final AuthSession _session;
  bool _started = false;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _androidChannelId = 'bynd_push';
  static const String _androidChannelName = 'BYND notifications';
  static const String communityChannelId = 'bynd_community_messages';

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
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          communityChannelId,
          'Mensagens da comunidade',
          description: 'Novas mensagens e menções nos seus grupos',
          importance: Importance.high,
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
      _registration.tokenChanged,
      onError: (Object _) => unawaited(_registration.sync()),
    );
    WidgetsBinding.instance.addObserver(this);
    _registration.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_registration.sync());
  }

  Future<void> _sendRegistration(
    String method,
    String token,
    String accessToken,
  ) async {
    // A logout revocation must use the account that registered the token,
    // rather than the next account's credentials. The registrar serializes calls.
    _registrationAccessToken = accessToken;
    await _client.request(
      method,
      ApiEndpoints.pushToken,
      expectedAccessToken: accessToken,
      body: {
        'token': token,
        if (method == 'POST') ...{
          'platform': Platform.isIOS ? 'ios' : 'android',
          'locale': AppLocaleController.instance.value.toLanguageTag(),
        },
      },
    );
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    final community = message.data['kind'] == 'group_message';
    try {
      await _localNotifications.show(
        id: notification.hashCode,
        title: notification.title ?? 'BYND',
        body: notification.body ?? '',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            community ? communityChannelId : _androidChannelId,
            community ? 'Mensagens da comunidade' : _androidChannelName,
            importance: community
                ? Importance.high
                : Importance.defaultImportance,
            priority: community ? Priority.high : Priority.defaultPriority,
            tag: community ? message.data['messageId'] : null,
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
    WidgetsBinding.instance.removeObserver(this);
    await _registration.dispose();
    if (_injectedClient == null) _client.close();
  }
}
