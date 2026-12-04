import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/local_activity_session_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('会话保存按账号隔离且并发写入不会丢失', () async {
    final alice = LocalActivitySessionStore('alice');
    await Future.wait([
      alice.save({'activityName': 'A'}),
      alice.save({'activityName': 'B'}),
    ]);
    expect((await alice.load()).map((e) => e['activityName']).toSet(), {
      'A',
      'B',
    });
    expect(await LocalActivitySessionStore('bob').load(), isEmpty);
  });
  test('已有损坏数据时保存失败并保留原数据', () async {
    final store = LocalActivitySessionStore('alice');
    await store.save({'activityName': 'A'});
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().single;
    await prefs.setString(key, '{broken');
    await expectLater(store.save({'activityName': 'B'}), throwsFormatException);
    expect(prefs.getString(key), '{broken');
  });
  test('更新与删除只作用于唯一且未被更改的快照', () async {
    final store = LocalActivitySessionStore('alice');
    await store.save({'activityName': 'A', 'durationMilliseconds': 60000});
    await store.save({'activityName': 'B', 'durationMilliseconds': 120000});
    final original = (await store.load()).last;
    final changed = {...original, 'durationMilliseconds': 180000};
    await store.update(original, changed);
    await expectLater(store.delete(original), throwsStateError);
    expect((await store.load()).length, 2);
    await store.delete(changed);
    expect((await store.load()).single['activityName'], 'B');
  });
  test('重复的旧记录不能被错误更新或删除', () async {
    final store = LocalActivitySessionStore('alice');
    final prefs = await SharedPreferences.getInstance();
    final identity = base64Url.encode(utf8.encode('user:alice'));
    final key = 'activity.sessions.v1.$identity';
    final legacySession = {'activityName': 'A'};
    await prefs.setString(
      key,
      '[${jsonEncode(legacySession)},${jsonEncode(legacySession)}]',
    );
    final original = (await store.load()).first;
    await expectLater(
      store.update(original, {'activityName': 'B'}),
      throwsStateError,
    );
    await expectLater(store.delete(original), throwsStateError);
    expect((await store.load()).length, 2);
  });
}
