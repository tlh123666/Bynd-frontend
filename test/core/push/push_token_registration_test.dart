import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/core/auth/auth_session.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/core/push/push_token_registration.dart';

class MemoryStorage implements AccessTokenStorage {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async {
    token = value;
  }

  @override
  Future<void> delete() async {
    token = null;
  }
}

void main() {
  setUp(() => AuthTokenStore.instance.clear());
  tearDown(() => AuthTokenStore.instance.clear());
  testWidgets(
    'failed registration automatically retries and resume refreshes it',
    (tester) async {
      final session = AuthSession(storage: MemoryStorage());
      await session.setAccessToken('account-a');
      var calls = 0;
      final registration = PushTokenRegistration(
        session: session,
        readToken: () async => 'device-token',
        send: (method, token, access) async {
          calls++;
          expect(access, 'account-a');
          if (calls == 1) throw StateError('offline');
        },
      );
      registration.start();
      await tester.pump();
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(calls, 2);
      await registration.sync();
      expect(calls, 3);
      await registration.dispose();
      session.dispose();
    },
  );
  testWidgets(
    'logout revokes under the original login and the new login binds afterwards',
    (tester) async {
      final session = AuthSession(storage: MemoryStorage());
      await session.setAccessToken('account-a');
      final events = <String>[];
      final registration = PushTokenRegistration(
        session: session,
        readToken: () async => 'device',
        send: (method, token, access) async {
          events.add('$method:$access');
        },
      );
      registration.start();
      await tester.pump();
      await session.signOut();
      await tester.pump();
      await session.setAccessToken('account-b');
      await tester.pump();
      expect(events, ['POST:account-a', 'DELETE:account-a', 'POST:account-b']);
      await registration.dispose();
      session.dispose();
    },
  );
  testWidgets('late Firebase token cannot register an account after logout', (
    tester,
  ) async {
    final session = AuthSession(storage: MemoryStorage());
    await session.setAccessToken('account-a');
    final token = Completer<String?>();
    final events = <String>[];
    final registration = PushTokenRegistration(
      session: session,
      readToken: () => token.future,
      send: (method, token, access) async {
        events.add('$method:$access');
      },
    );
    registration.start();
    await tester.pump();
    await session.signOut();
    token.complete('device');
    await tester.pump();
    expect(events, isEmpty);
    await registration.dispose();
    session.dispose();
  });
  testWidgets(
    'late POST completion is revoked before the next account registers',
    (tester) async {
      final session = AuthSession(storage: MemoryStorage());
      await session.setAccessToken('account-a');
      final first = Completer<void>();
      final events = <String>[];
      final registration = PushTokenRegistration(
        session: session,
        readToken: () async => 'device',
        send: (method, token, access) async {
          events.add('$method:$access');
          if (events.length == 1) await first.future;
        },
      );
      registration.start();
      await tester.pump();
      await session.setAccessToken('account-b');
      first.complete();
      await tester.pump();
      expect(events, ['POST:account-a', 'DELETE:account-a', 'POST:account-b']);
      await registration.dispose();
      session.dispose();
    },
  );
  testWidgets(
    'expired old login does not prevent registration for the next account',
    (tester) async {
      final session = AuthSession(storage: MemoryStorage());
      await session.setAccessToken('account-a');
      final events = <String>[];
      final registration = PushTokenRegistration(
        session: session,
        readToken: () async => 'device',
        send: (method, token, access) async {
          events.add('$method:$access');
          if (method == 'DELETE') {
            throw const ApiException('expired', statusCode: 401);
          }
        },
      );
      registration.start();
      await tester.pump();
      await session.setAccessToken('account-b');
      await tester.pump();
      expect(events.last, 'POST:account-b');
      await registration.dispose();
      session.dispose();
    },
  );
  testWidgets(
    'token rotation is registered and disposal cancels pending retries',
    (tester) async {
      final session = AuthSession(storage: MemoryStorage());
      await session.setAccessToken('account-a');
      final events = <String>[];
      final registration = PushTokenRegistration(
        session: session,
        readToken: () async => 'old',
        send: (method, token, access) async {
          events.add('$method:$token');
          if (token == 'new') throw StateError('offline');
        },
      );
      registration.start();
      await tester.pump();
      registration.tokenChanged('new');
      await tester.pump();
      expect(events, ['POST:old', 'DELETE:old', 'POST:new']);
      await registration.dispose();
      await tester.pump(const Duration(minutes: 3));
      expect(events, ['POST:old', 'DELETE:old', 'POST:new']);
      session.dispose();
    },
  );
}
