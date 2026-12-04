import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/core/storage/account_cache.dart';
import 'package:new_jcvital/core/storage/cached_health_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test('profile cache is synchronous after read and isolated by account/backend', () async {
    final cache = AccountCache('test.profile', accountId: 'alice', backend: 'server1');
    await cache.merge({'profile': {'biologicalSex': 'female', 'fullName': 'Alice'}});
    expect(AccountCache('test.profile', accountId: 'alice', backend: 'server1')
      .peek?['profile']['biologicalSex'], 'female');
    expect(await AccountCache('test.profile', accountId: 'bob', backend: 'server1').read(), isNull);
    expect(await AccountCache('test.profile', accountId: 'alice', backend: 'server2').read(), isNull);
    final disk = await const FlutterSecureStorage().read(key: cache.key!);
    expect(jsonDecode(disk!)['profile']['fullName'], 'Alice');
  });
  test('concurrent writes keep the latest complete snapshot on disk', () async {
    final cache = AccountCache('test.writes', accountId: 'alice');
    await Future.wait([cache.merge({'a': 1}), cache.merge({'b': 2}), cache.merge({'a': 3})]);
    final disk = jsonDecode((await const FlutterSecureStorage().read(key: cache.key!))!);
    expect(disk, {'a': 3, 'b': 2});
  });
  test('GET cache handles offline reads but never masks rejected auth or writes', () async {
    var status = 200;
    var offline = false;
    final api = ApiClient(baseUrl: Uri.parse('https://example.org/api/v1'),
      tokenProvider: () async => 'token',
      client: MockClient((r) async {
        if (offline) throw http.ClientException('offline');
        return http.Response(jsonEncode({'code': 0, 'data': {'steps': 123}}), status);
      }));
    addTearDown(api.close);
    final reader = CachedHealthReader(api,
      cache: AccountCache('test.gets', accountId: 'alice'));
    expect((await reader.request(api, 'GET', '/me/summary'))['steps'], 123);
    offline = true;
    expect((await reader.request(api, 'GET', '/me/summary'))['steps'], 123);
    await expectLater(reader.request(api, 'POST', '/me/summary', body: {}),
      throwsA(isA<ApiException>()));
    offline = false; status = 401;
    await expectLater(reader.request(api, 'GET', '/me/summary'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)));
  });
  test('corrupt disk cache is ignored safely', () async {
    final cache = AccountCache('test.corrupt', accountId: 'alice');
    await const FlutterSecureStorage().write(key: cache.key!, value: 'not json');
    expect(await cache.read(), isNull);
  });
}
