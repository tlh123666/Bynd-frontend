import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/core/network/api_client.dart';
import 'package:new_jcvital/features/atlas/data/atlas_repository.dart';
import 'package:new_jcvital/features/atlas/data/models/memory.dart';

import '../../support/fake_http_client.dart';

/// 后端 dev c86eead 的 `/me/ai/memories` 契约样例（字段与 dto.MemoryData 一致）。
const _listPayload = {
  'code': 200,
  'msg': 'OK',
  'data': {
    'items': [
      {
        'id': 'm1',
        'category': 'routine',
        'title': 'Trabalha das 9h às 19h',
        'detail': 'Quase sempre sentada.',
        'displayState': 'current',
        'since': '2026-09-15T12:00:00Z',
        'requiresConfirmation': false,
        'source': 'user_stated',
        'content': 'Trabalha das 9h às 19h',
        'version': 1,
        'status': 'confirmed',
        'type': 'confirmed_fact',
        'key': 'work.schedule',
        'confidence': 1,
      },
      {
        'id': 'm2',
        'category': 'health',
        'title': 'Dor de cabeça em setembro',
        'detail': 'Dor de cabeça por três dias.',
        'displayState': 'candidate',
        'since': '2026-09-14T12:00:00Z',
        'requiresConfirmation': true,
        'source': 'model_inferred',
        'content': 'Dor de cabeça em setembro',
        'version': 2,
        'status': 'candidate',
        'type': 'observed_pattern',
        'key': 'health.headache',
        'confidence': 0.4,
      },
      {
        'id': 'm3',
        'category': 'goals',
        'title': 'Correr 10 km',
        'detail': 'Meta para dezembro.',
        'displayState': 'past',
        'since': '2026-08-01T12:00:00Z',
        'requiresConfirmation': false,
        'source': 'user_stated',
        'content': 'Correr 10 km',
        'version': 1,
        'status': 'expired',
        'type': 'goal',
        'key': 'goal.run',
        'confidence': 1,
      },
    ],
    'categories': [
      {'key': 'routine', 'count': 1},
      {'key': 'training', 'count': 0},
      {'key': 'goals', 'count': 1},
      {'key': 'health', 'count': 1},
      {'key': 'mood', 'count': 0},
      {'key': 'personal', 'count': 0},
    ],
    'hasMore': true,
    'nextCursor': 'eyJzY29wZSI6ImFiYyJ9',
    'memoryEnabled': true,
    'settingsVersion': 7,
  },
};

AtlasRepository _repository(FakeHttpClient fake) {
  return AtlasRepository(
    ApiClient(
      baseUrl: Uri.parse('https://api.test.local'),
      tokenProvider: () async => 'tok',
      localeProvider: () => 'pt-BR',
      enableLogging: false,
      client: fake.client,
    ),
  );
}

void main() {
  group('AtlasMemory 契约解析', () {
    test('六分类固定顺序，count 来自后端而不是本地编造', () {
      final list = AtlasMemoryList.fromJson(
        _listPayload['data'] as Map<String, dynamic>,
      );
      expect(list.categoryTabs.map((e) => e.key).toList(), [
        'routine',
        'training',
        'goals',
        'health',
        'mood',
        'personal',
      ]);
      expect(list.categoryTabs.first.count, 1);
      expect(list.categoryTabs[1].count, 0);
    });

    test('分页与开关字段保留，避免下一页丢失', () {
      final list = AtlasMemoryList.fromJson(
        _listPayload['data'] as Map<String, dynamic>,
      );
      expect(list.hasMore, isTrue);
      expect(list.nextCursor, 'eyJzY29wZSI6ImFiYyJ9');
      expect(list.memoryEnabled, isTrue);
      expect(list.settingsVersion, 7);
    });

    test('候选与已确认事实分开：健康推断不会被当成用户确认', () {
      final list = AtlasMemoryList.fromJson(
        _listPayload['data'] as Map<String, dynamic>,
      );
      final candidate = list.items[1];
      expect(candidate.isCandidate, isTrue);
      expect(candidate.isModelInferred, isTrue);
      expect(candidate.displayState, 'candidate');
      expect(list.items[0].isCandidate, isFalse);
      expect(list.items[0].isModelInferred, isFalse);
    });

    test('past 状态来自后端 displayState，不从 type 猜', () {
      final list = AtlasMemoryList.fromJson(
        _listPayload['data'] as Map<String, dynamic>,
      );
      expect(list.items[2].isPast, isTrue);
      expect(list.items[2].type, 'goal');
    });

    test('旧后端没有 categories 时仍给出六个 tab，界面不塌', () {
      const legacy = {
        'items': [],
        'memoryEnabled': false,
        'settingsVersion': 0,
      };
      final list = AtlasMemoryList.fromJson(legacy);
      expect(list.categoryTabs.length, 6);
      expect(list.items, isEmpty);
    });
  });

  group('AtlasRepository 记忆接口', () {
    test('fetchMemories 带上 includeCandidates，让候选可确认', () async {
      Uri? captured;
      final fake = FakeHttpClient((request) async {
        captured = request.url;
        return jsonResponse(const {
          'code': 200,
          'msg': 'OK',
          'data': {'items': [], 'categories': []},
        });
      });
      final list = await _repository(fake).fetchMemories(limit: 50);
      expect(list.items, isEmpty);
      expect(captured!.path, '/api/v1/me/ai/memories');
      expect(captured!.queryParameters['includeCandidates'], 'true');
      expect(captured!.queryParameters['limit'], '50');
    });

    test('data 为 null 时按空列表处理，不抛错', () async {
      final fake = FakeHttpClient(
        (_) async =>
            jsonResponse(const {'code': 200, 'msg': 'OK', 'data': null}),
      );
      final list = await _repository(fake).fetchMemories();
      expect(list.items, isEmpty);
      expect(list.categoryTabs.length, 6);
    });

    test('删除与确认走正确的 HTTP 方法和路径', () async {
      final methods = <String>[];
      final paths = <String>[];
      final fake = FakeHttpClient((request) async {
        methods.add(request.method);
        paths.add(request.url.path);
        return jsonResponse(const {'code': 200, 'msg': 'OK', 'data': {}});
      });
      final repo = _repository(fake);
      await repo.deleteMemory('m1');
      await repo.confirmMemory('m2');
      expect(methods, ['DELETE', 'POST']);
      expect(paths, [
        '/api/v1/me/ai/memories/m1',
        '/api/v1/me/ai/memories/m2/confirm',
      ]);
    });
  });
}
