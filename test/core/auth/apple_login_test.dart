import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:new_jcvital/core/auth/auth_api.dart';
import 'package:new_jcvital/core/auth/apple_identity.dart';
import 'package:new_jcvital/core/auth/auth_tokens.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/auth/application/login_controller.dart';
import '../../support/auth_fakes.dart';

void main() {
  test(
    'Apple login uses public endpoint and supports an account without email',
    () async {
      final apple = FakeAppleIdentity();
      final h = AuthHarness(
        apple: apple,
        handler: (r) async {
          expect(r.url.path, '/api/v1/auth/apple');
          expect(r.headers.containsKey('Authorization'), isFalse);
          expect(jsonDecode(r.body), {
            'idToken': 'apple-token',
            'authorizationCode': 'apple-code',
            'nonce': 'nonce',
            'name': 'Person',
            'consent': true,
          });
          return response({
            ...loginTokens(email: '').toJson(),
            'appleUserId': 'apple-user',
          });
        },
      );
      addTearDown(h.dispose);
      await h.auth.restore();
      expect(await h.auth.loginWithApple(consent: true), isTrue);
      expect(h.auth.isAuthenticated, isTrue);
      expect(h.auth.email, '');
      expect(h.store.value?.accessToken, 'access-a');
    },
  );
  test(
    'canceling Apple authorization does not create a session or call backend',
    () async {
      final apple = FakeAppleIdentity()..credential = null;
      final h = AuthHarness(apple: apple);
      addTearDown(h.dispose);
      await h.auth.restore();
      expect(await h.auth.loginWithApple(consent: true), isFalse);
      expect(h.requests, isEmpty);
      expect(h.auth.isAuthenticated, isFalse);
    },
  );
  test('logout during Apple authorization discards late credentials', () async {
    final apple = FakeAppleIdentity()
      ..pending = Completer<AppleIdentityCredential?>();
    final h = AuthHarness(apple: apple);
    addTearDown(h.dispose);
    await h.auth.restore();
    final signing = h.auth.loginWithApple(consent: true);
    final rejected = expectLater(
      signing,
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'request_cancelled'),
      ),
    );
    await h.auth.logout();
    apple.pending!.complete(apple.credential);
    await rejected;
    expect(h.requests, isEmpty);
    expect(h.auth.isAuthenticated, isFalse);
  });
  test('repeated Apple taps request authorization once while busy', () async {
    final apple = FakeAppleIdentity()
      ..pending = Completer<AppleIdentityCredential?>();
    final h = AuthHarness(apple: apple);
    addTearDown(h.dispose);
    final flow = LoginController(h.auth);
    addTearDown(flow.dispose);
    final signing = flow.appleSignIn();
    expect(flow.busy, isTrue);
    await flow.appleSignIn();
    apple.pending!.complete(apple.credential);
    await signing;
    expect(h.requests.length, 1);
    expect(flow.busy, isFalse);
  });
  test(
    'revoked Apple authorization cannot restore a persisted session',
    () async {
      final apple = FakeAppleIdentity()..authorized = false;
      final h = AuthHarness(apple: apple);
      addTearDown(h.dispose);
      h.store.value = AuthTokens.fromJson({
        ...loginTokens().toJson(),
        'appleUserId': 'apple-user',
      });
      await h.auth.restore();
      expect(h.auth.isAuthenticated, isFalse);
      expect(h.store.value, isNull);
      expect(h.session.accessToken, isNull);
    },
  );
  test('revocation detected on foreground clears credentials', () async {
    final apple = FakeAppleIdentity();
    final h = AuthHarness(apple: apple);
    addTearDown(h.dispose);
    await h.auth.loginWithApple(consent: true);
    expect(h.auth.tokens!.toJson()['appleUserId'], 'apple-user');
    apple.authorized = false;
    await h.auth.checkAppleAuthorization();
    expect(h.auth.isAuthenticated, isFalse);
    expect(h.store.value, isNull);
    expect(h.session.accessToken, isNull);
  });
  test(
    'temporary credential-state failure preserves the active session',
    () async {
      final apple = FakeAppleIdentity();
      final h = AuthHarness(apple: apple);
      addTearDown(h.dispose);
      await h.auth.loginWithApple(consent: true);
      apple.failCheck = true;
      await h.auth.checkAppleAuthorization();
      expect(h.auth.isAuthenticated, isTrue);
    },
  );
  test(
    'late Apple revocation result cannot sign out a newer email session',
    () async {
      final apple = FakeAppleIdentity();
      final h = AuthHarness(apple: apple);
      addTearDown(h.dispose);
      await h.auth.loginWithApple(consent: true);
      apple.checking = Completer<bool>();
      final checking = h.auth.checkAppleAuthorization();
      await h.auth.loginWithEmailCode(
        email: 'person@example.test',
        code: '123456',
        consent: false,
      );
      apple.checking!.complete(false);
      await checking;
      expect(h.auth.isAuthenticated, isTrue);
      expect(h.auth.tokens!.appleUserId, isEmpty);
    },
  );
  test('Apple code exchange allows a slower cold backend response', () async {
    final api = AuthApi(
      ApiClient(
        baseUrl: Uri.parse('https://unit.example/api/v1'),
        tokenProvider: () async => null,
        connectTimeout: const Duration(milliseconds: 20),
        client: MockClient((r) async {
          await Future<void>.delayed(const Duration(milliseconds: 80));
          return response({
            ...loginTokens().toJson(),
            'appleUserId': 'apple-user',
          });
        }),
      ),
    );
    addTearDown(api.close);
    final tokens = await api.loginWithApple(
      idToken: 'apple-token',
      authorizationCode: 'code',
      nonce: 'nonce',
      consent: true,
    );
    expect(tokens.appleUserId, 'apple-user');
  });
}
