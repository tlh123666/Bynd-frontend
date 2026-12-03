import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:new_jcvital/core/auth/auth_scope.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/auth/presentation/account_deletion_button.dart';
import 'package:new_jcvital/l10n/generated/app_localizations.dart';
import '../../support/auth_fakes.dart';

void main() {
  test(
    'deleting the current account clears its session after server confirmation',
    () async {
      final h = AuthHarness(
        handler: (r) async {
          expect(r.method, 'DELETE');
          expect(r.url.path, '/api/v1/me/account');
          expect(r.headers['Authorization'], 'Bearer access-a');
          return response({
            'deleted': true,
            'manualAppleRevocationRequired': true,
          });
        },
      );
      addTearDown(h.dispose);
      h.store.value = loginTokens();
      await h.auth.restore();
      expect(
        await h.auth.deleteAccount(expectedAccessToken: 'access-a'),
        isTrue,
      );
      expect(h.auth.isAuthenticated, isFalse);
      expect(h.store.value, isNull);
      expect(h.session.accessToken, isNull);
    },
  );
  test('account mismatch never sends a deletion request', () async {
    final h = AuthHarness();
    addTearDown(h.dispose);
    h.store.value = loginTokens();
    await h.auth.restore();
    await expectLater(
      h.auth.deleteAccount(expectedAccessToken: 'older-account'),
      throwsA(isA<ApiException>()),
    );
    expect(h.requests, isEmpty);
    expect(h.auth.isAuthenticated, isTrue);
  });
  test('failed deletion keeps the session for retry', () async {
    final h = AuthHarness(
      handler: (r) async => response({}, status: 500, code: 100001),
    );
    addTearDown(h.dispose);
    h.store.value = loginTokens();
    await h.auth.restore();
    await expectLater(
      h.auth.deleteAccount(expectedAccessToken: 'access-a'),
      throwsA(isA<ApiException>()),
    );
    expect(h.auth.isAuthenticated, isTrue);
  });
  test('late deletion response cannot clear a newer account session', () async {
    final pending = Completer<http.Response>();
    final h = AuthHarness(
      handler: (r) async => r.method == 'DELETE'
          ? pending.future
          : response(loginTokens(token: 'new-token').toJson()),
    );
    addTearDown(h.dispose);
    h.store.value = loginTokens();
    await h.auth.restore();
    final deleting = h.auth.deleteAccount(expectedAccessToken: 'access-a');
    final rejected = expectLater(deleting, throwsA(isA<ApiException>()));
    await h.auth.loginWithEmailCode(
      email: 'other@example.test',
      code: '123456',
      consent: false,
    );
    pending.complete(response({'deleted': true}));
    await rejected;
    expect(h.auth.accessToken, 'new-token');
  });
  testWidgets(
    'account deletion requires confirmation and returns to signed-out state',
    (tester) async {
      final h = AuthHarness(handler: (r) async => response({'deleted': true}));
      addTearDown(h.dispose);
      h.store.value = loginTokens();
      await h.auth.restore();
      await tester.pumpWidget(
        AuthScope(
          controller: h.auth,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: AccountDeletionButton()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auth-delete-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(h.auth.isAuthenticated, isTrue);
      await tester.tap(find.byKey(const Key('auth-delete-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auth-delete-confirm')));
      await tester.pumpAndSettle();
      expect(h.auth.isAuthenticated, isFalse);
      expect(find.text('Your BYND account has been deleted.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
