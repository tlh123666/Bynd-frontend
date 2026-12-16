import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/data/activity_type_directory_service.dart';
import 'package:new_jcvital/features/activity/domain/services/activity_training_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _payload({
  required String id,
  required String name,
  required bool isTraining,
  String category = 'cardio',
  String? iconKey,
}) => {
  'locale': 'pt',
  'version': 9,
  'categories': [
    {
      'categoryCode': category,
      'items': [
        {
          'activityId': id,
          'categoryCode': category,
          'iconKey': iconKey ?? 'runner',
          'livePageFamily': 'map',
          'isTraining': isTraining,
          'gpsMode': 'optional',
          'name': name,
          'searchAliases': <String>[],
        },
      ],
    },
  ],
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ActivityDirectoryStore.instance.resetForTesting();
    ActivityTrainingScope.resetForTesting();
    ActivityTypeDirectoryService.testLoader = null;
    ActivityTypeDirectoryService.testVersionLoader = null;
  });

  tearDown(() {
    ActivityTypeDirectoryService.testLoader = null;
    ActivityTypeDirectoryService.testVersionLoader = null;
    ActivityDirectoryStore.instance.resetForTesting();
    ActivityTrainingScope.resetForTesting();
  });

  test('服务端快照成为所有界面的活动来源，未收录的 ID 不伪造目录记录', () async {
    ActivityTypeDirectoryService.testLoader =
        ({required String locale}) async => ActivityTypeDirectoryData.fromJson(
          _payload(id: 'escalada', name: 'Escalada', isTraining: false),
        );

    final data = await ActivityDirectoryStore.instance.ensureLoaded(
      locale: 'pt-BR',
    );

    expect(data, isNotNull);
    expect(ActivityDirectoryStore.instance.isReady, isTrue);
    expect(ActivityDirectoryStore.instance.version, 9);
    expect(resolveActivityType('escalada')?.displayName, 'Escalada');
    // 统计口径跟随服务端标志，而不是内置目录的分类推断。
    expect(ActivityTrainingScope.isTrainingId('escalada'), isFalse);
    // 服务端没有返回的类型不从前端静态目录补造。
    expect(resolveActivityType('corrida'), isNull);
    expect(selectableActivityTypes().map((type) => type.id), ['escalada']);
  });

  test('刷新失败时回退到已持久化的快照，并保留服务端训练标志', () async {
    await ActivityDirectoryStore.instance.rememberRaw(
      'pt',
      _payload(id: 'escalada', name: 'Escalada', isTraining: false),
    );
    ActivityDirectoryStore.instance.resetForTesting();
    ActivityDirectoryStore.refreshAfter = Duration.zero;
    ActivityTypeDirectoryService.testLoader =
        ({required String locale}) async => throw Exception('offline');

    final data = await ActivityDirectoryStore.instance.ensureLoaded(
      locale: 'pt',
    );

    expect(data, isNotNull);
    expect(data!.types.single.displayName, 'Escalada');
    expect(ActivityTrainingScope.isTrainingId('escalada'), isFalse);
    expect(ActivityDirectoryStore.instance.lastError, isNotNull);
  });

  test('快照超过刷新窗口后会重新请求接口', () async {
    var calls = 0;
    ActivityTypeDirectoryService.testLoader = ({required String locale}) async {
      calls++;
      return ActivityTypeDirectoryData.fromJson(
        _payload(id: 'escalada', name: 'Escalada v$calls', isTraining: true),
      );
    };

    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');
    expect(calls, 1);
    // 未过期：复用内存快照，避免每次进首页都打接口。
    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');
    expect(calls, 1);

    ActivityDirectoryStore.refreshAfter = Duration.zero;
    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');
    expect(calls, 2);
    expect(resolveActivityType('escalada')?.displayName, 'Escalada v2');
  });

  test('缓存结构损坏时不阻塞网络加载', () async {
    SharedPreferences.setMockInitialValues({
      'activity.directory.snapshot.v2.pt': 'not json',
    });
    ActivityTypeDirectoryService.testLoader =
        ({required String locale}) async => ActivityTypeDirectoryData.fromJson(
          _payload(id: 'escalada', name: 'Escalada', isTraining: true),
        );

    final data = await ActivityDirectoryStore.instance.ensureLoaded(
      locale: 'pt',
    );

    expect(data, isNotNull);
    expect(data!.types.single.id, 'escalada');
  });

  test('持久化快照可跨重启重建（locale 归一化到语言）', () async {
    await ActivityDirectoryStore.instance.rememberRaw(
      'pt',
      _payload(id: 'escalada', name: 'Escalada', isTraining: false),
    );
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString('activity.directory.snapshot.v2.pt');
    expect(raw, isNotNull);
    expect(jsonDecode(raw!), isA<Map>());

    final cached = await ActivityDirectoryStore.instance.cachedFor('pt-BR');
    expect(cached, isNotNull);
    expect(cached!.types.single.id, 'escalada');
  });

  test('相同语言合并请求，切换语言后迟到的旧请求不能覆盖新目录', () async {
    final first = Completer<ActivityTypeDirectoryData>();
    var loads = 0;
    ActivityTypeDirectoryData data(String locale) =>
        ActivityTypeDirectoryData.fromJson(
          _payload(id: 'corrida', name: locale, isTraining: true)
            ..['locale'] = locale,
        );
    ActivityTypeDirectoryService.testLoader = ({required locale}) async {
      loads++;
      if (locale == 'pt') return first.future;
      return data(locale);
    };
    final store = ActivityDirectoryStore.instance;
    final pt = store.loadChecked(locale: 'pt_BR');
    final same = store.loadChecked(locale: 'pt');
    final en = await store.loadChecked(locale: 'en');
    expect(en.locale, 'en');
    first.complete(data('pt'));
    expect((await pt).locale, 'pt');
    expect(identical(await same, await pt), isTrue);
    expect(store.snapshot?.locale, 'en');
    expect(loads, 2);
  });

  test('版本未变时只发轻量版本查询，不重拉完整目录', () async {
    var loads = 0;
    var versionCalls = 0;
    ActivityTypeDirectoryService.testLoader = ({required String locale}) async {
      loads++;
      return ActivityTypeDirectoryData.fromJson(
        _payload(id: 'escalada', name: 'Escalada', isTraining: true),
      );
    };
    ActivityTypeDirectoryService.testVersionLoader =
        ({required String locale}) async {
          versionCalls++;
          return 9;
        };

    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');
    expect(loads, 1);
    expect(versionCalls, 0);

    ActivityDirectoryStore.versionCheckInterval = Duration.zero;
    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');

    // 版本一致：目录没有变化，不重新下载 140 条三语目录。
    expect(versionCalls, 1);
    expect(loads, 1);
  });

  test('服务端版本前进时重拉完整目录', () async {
    var loads = 0;
    var serverVersion = 9;
    ActivityTypeDirectoryService.testLoader = ({required String locale}) async {
      loads++;
      return ActivityTypeDirectoryData.fromJson(
        _payload(id: 'escalada', name: 'Escalada v$loads', isTraining: true),
      );
    };
    ActivityTypeDirectoryService.testVersionLoader =
        ({required String locale}) async => serverVersion;

    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');
    expect(loads, 1);

    serverVersion = 10;
    ActivityDirectoryStore.versionCheckInterval = Duration.zero;
    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');

    expect(loads, 2);
    expect(resolveActivityType('escalada')?.displayName, 'Escalada v2');
  });

  test('版本查询失败时继续使用本地快照', () async {
    var loads = 0;
    ActivityTypeDirectoryService.testLoader = ({required String locale}) async {
      loads++;
      return ActivityTypeDirectoryData.fromJson(
        _payload(id: 'escalada', name: 'Escalada', isTraining: true),
      );
    };
    ActivityTypeDirectoryService.testVersionLoader =
        ({required String locale}) async => null;

    await ActivityDirectoryStore.instance.ensureLoaded(locale: 'pt');
    ActivityDirectoryStore.versionCheckInterval = Duration.zero;
    final data = await ActivityDirectoryStore.instance.ensureLoaded(
      locale: 'pt',
    );

    expect(data, isNotNull);
    expect(loads, 1);
  });
}
