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
}
