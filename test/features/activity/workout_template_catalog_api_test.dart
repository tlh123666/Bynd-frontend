import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/features/activity/data/local_workout_store.dart';
import 'package:new_jcvital/features/activity/data/workout_template_catalog_api.dart';
import 'exercise_catalog_test_support.dart';
import 'workout_template_catalog_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // 模板里的动作要按 id 解析回目录条目；目录已随资源下发改成测试夹具。
    installExerciseCatalogTestItems();
    installWorkoutTemplateCatalogTestLoader();
  });
  tearDown(() {
    removeWorkoutTemplateCatalogTestLoader();
    resetExerciseCatalogTestItems();
  });

  test(
    'the default page covers the whole catalog and pages stay bounded',
    () async {
      final api = WorkoutTemplateCatalogApi();
      // No pageSize: the whole shared seed comes back in one response, so the
      // sheet has no reason to render a "load more" button.
      final portuguese = await api.list(locale: 'pt-BR');
      expect(portuguese.items, hasLength(6));
      expect(portuguese.items.first.name, 'Pernas e glúteos');
      expect(portuguese.nextCursor, isNull);

      final english = await api.list(locale: 'en');
      expect(english.items.first.name, 'Legs and glutes');

      // Asking for a smaller page still pages, for when the seed outgrows it.
      final bounded = await api.list(locale: 'pt-BR', pageSize: 4);
      expect(bounded.items, hasLength(4));
      expect(bounded.nextCursor, isNotNull);
      final secondPage = await api.list(
        locale: 'en',
        pageSize: 4,
        cursor: bounded.nextCursor,
      );
      expect(secondPage.items.map((plan) => plan.id), [
        'catalog-upper-body-core',
        'catalog-light-mobility',
      ]);
      expect(secondPage.nextCursor, isNull);
      expect(
        portuguese.items.every(
          (plan) => plan.origin == WorkoutPlanOrigin.catalog,
        ),
        isTrue,
      );
    },
  );

  test('示例来源由端点决定，不要求 id 带特定前缀', () async {
    // 目录 id 换成 UUID 或任意字符串时，客户端仍然要把它当示例，
    // 否则会被当成用户自己的服务器模板去 PUT。
    WorkoutTemplateCatalogApi.testLoader =
        ({
          String? cursor,
          required int pageSize,
          required String locale,
        }) async => {
          'items': [
            _row('65b0f0a4-1e8b-4f6a-9a2c-0d1e2f3a4b5c', 'Com UUID'),
            _row('pernas-e-gluteos', 'Com slug'),
          ],
          'total': 2,
          'pageSize': 2,
          'nextCursor': null,
        };
    final page = await WorkoutTemplateCatalogApi().list();
    expect(page.items.map((plan) => plan.id), [
      '65b0f0a4-1e8b-4f6a-9a2c-0d1e2f3a4b5c',
      'pernas-e-gluteos',
    ]);
    expect(
      page.items.every((plan) => plan.origin == WorkoutPlanOrigin.catalog),
      isTrue,
    );
  });

  test('示例缺少稳定 id 时整页拒绝，而不是每次生成新 id', () async {
    // 示例一旦被编辑或隐藏，本地副本按 id 对齐；id 缺失会让用户的操作丢失。
    WorkoutTemplateCatalogApi.testLoader =
        ({
          String? cursor,
          required int pageSize,
          required String locale,
        }) async => {
          'items': [_row('', 'Sem id')],
          'total': 1,
          'pageSize': 1,
          'nextCursor': null,
        };
    await expectLater(
      WorkoutTemplateCatalogApi().list(),
      throwsFormatException,
    );
  });
}

Map<String, Object?> _row(String id, String name) => {
  'id': id,
  'name': name,
  'exercises': [
    {
      'id': 'agachamento',
      'sets': [
        {'amount': 10, 'weight': 20.0},
      ],
    },
  ],
};
