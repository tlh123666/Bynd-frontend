import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/core/auth/google_identity.dart';
import 'package:new_jcvital/core/config/app_config.dart';
import 'package:new_jcvital/features/auth/application/login_controller.dart';
import '../../support/auth_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => AuthTokenStore.instance.clear());
  tearDown(() => AuthTokenStore.instance.clear());
  for (final (code, message, expected) in [
    (
      'sign_in_failed',
      'com.google.android.gms.common.api.ApiException: 10: ',
      LoginFailure.googleConfiguration,
    ),
    ('sign_in_failed', 'ApiException: 7: ', LoginFailure.connection),
    ('sign_in_canceled', null, null),
  ]) {
    test(
      'Google platform failure $code $message is mapped before the API call',
      () async {
        final previousPlatform = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        const channel = MethodChannel('plugins.flutter.io/google_sign_in');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'signIn') {
            throw PlatformException(code: code, message: message);
          }
          return null;
        });
        final h = AuthHarness(
          google: PlatformGoogleIdentity(AppConfig.current),
        );
        final flow = LoginController(h.auth);
        addTearDown(() {
          messenger.setMockMethodCallHandler(channel, null);
          debugDefaultTargetPlatformOverride = previousPlatform;
          flow.dispose();
          h.dispose();
        });
        await flow.googleSignIn(termsAccepted: true);
        expect(flow.failure, expected);
        expect(flow.busy, isFalse);
        expect(h.requests, isEmpty);
      },
    );
  }
  test(
    'new accounts require terms acceptance and separate health consent',
    () async {
      final h = AuthHarness()..newUser = true;
      await h.auth.restore();
      final flow = LoginController(h.auth);
      addTearDown(() {
        flow.dispose();
        h.dispose();
      });
      expect(await flow.sendCode('invalid'), isFalse);
      expect(h.requests, isEmpty);
      expect(await flow.sendCode('New@Example.test'), isTrue);
      expect(flow.email, 'new@example.test');
      expect(flow.newUser, isTrue);
      await flow.verify('123456', consent: true);
      expect(flow.failure, LoginFailure.terms);
      expect(h.requests.length, 1);
      await flow.verify('123456', consent: false, termsAccepted: true);
      expect(flow.failure, LoginFailure.consent);
      expect(h.requests.length, 1);
      await flow.verify('123456', consent: true, termsAccepted: true);
      expect(h.auth.isAuthenticated, isTrue);
      expect((jsonDecode(h.requests.last.body) as Map)['consent'], isTrue);
      expect((jsonDecode(h.requests.last.body) as Map)['termsVersion'], '1.0');
    },
  );
  test(
    'resend uses a real deadline and cannot be bypassed by editing email',
    () async {
      var now = DateTime.now();
      final h = AuthHarness(clock: () => now);
      await h.auth.restore();
      final flow = LoginController(h.auth, clock: () => now);
      addTearDown(() {
        flow.dispose();
        h.dispose();
      });
      await flow.sendCode('person@example.test');
      expect(flow.resendSeconds, 60);
      flow.editEmail();
      expect(await flow.sendCode('person@example.test'), isFalse);
      expect(h.requests.length, 1);
      now = now.add(const Duration(seconds: 61));
      expect(flow.resendSeconds, 0);
      expect(await flow.sendCode('person@example.test'), isTrue);
      expect(h.requests.length, 2);
    },
  );
  test('verification respects Retry-After independently of resend', () async {
    var now = DateTime.now();
    var checks = 0;
    final h = AuthHarness(
      handler: (request) async {
        if (request.url.path.endsWith('/email/code')) {
          return response({'expiresIn': 600, 'newUser': false});
        }
        checks++;
        return response(
          {},
          status: 429,
          code: 429,
          headers: {'retry-after': '8'},
        );
      },
    );
    final flow = LoginController(h.auth, clock: () => now);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await flow.sendCode('person@example.test');
    await flow.verify('123456', consent: false);
    expect(flow.failure, LoginFailure.rateLimited);
    expect(flow.verifySeconds, 8);
    expect(flow.resendSeconds, 60);
    await flow.verify('123456', consent: false);
    expect(checks, 1);
    now = now.add(const Duration(seconds: 9));
    await flow.verify('123456', consent: false);
    expect(checks, 2);
  });
  test('expired or incomplete code cannot sign in', () async {
    var now = DateTime.now();
    final h = AuthHarness(clock: () => now);
    await h.auth.restore();
    final flow = LoginController(h.auth, clock: () => now);
    addTearDown(() {
      flow.dispose();
      h.dispose();
    });
    await flow.sendCode('person@example.test');
    await flow.verify('123', consent: false);
    expect(flow.failure, LoginFailure.code);
    now = now.add(const Duration(minutes: 11));
    await flow.verify('123456', consent: false);
    expect(flow.failure, LoginFailure.expired);
    expect(h.requests.length, 1);
  });
}
