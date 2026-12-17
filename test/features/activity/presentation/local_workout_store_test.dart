import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_jcvital/core/auth/auth_token_store.dart';
import 'package:new_jcvital/features/activity/data/local_workout_store.dart';
import 'package:new_jcvital/features/activity/data/workout_template_api.dart';
import 'package:new_jcvital/features/activity/presentation/models/exercise_catalog_item.dart';
import 'package:new_jcvital/features/activity/presentation/models/workout_draft_exercise.dart';
import '../exercise_catalog_test_support.dart';

/// 远端同步的透传替身：保留本地 id、不上报、不返回远端数据。
/// 这些用例验证的是本地存储语义，故让远端层保持「无远端数据」。
class _PassThroughTemplateApi extends WorkoutTemplateApi {
  // 所有公开方法都被 override，默认 client 不会被调用。
  _PassThroughTemplateApi() : super();

  @override
  Future<List<LocalWorkoutPlan>> list() async => const [];

  @override
  Future<LocalWorkoutPlan> create(LocalWorkoutPlan plan) async => plan.copy();

  @override
  Future<LocalWorkoutPlan> createOrUpdate(LocalWorkoutPlan plan) async =>
      plan.copy();

  @override
  Future<LocalWorkoutPlan> update(LocalWorkoutPlan plan) async => plan.copy();

  @override
  Future<void> delete(String id) async {}
}

/// 记录是否真的向服务器写过东西：用来证明「要不要同步」取决于来源，
/// 而不是 id 的写法。
class _RecordingTemplateApi extends WorkoutTemplateApi {
  _RecordingTemplateApi() : super();

  final calls = <String>[];

  @override
  Future<List<LocalWorkoutPlan>> list() async => const [];

  @override
  Future<LocalWorkoutPlan> create(LocalWorkoutPlan plan) async {
    calls.add('create');
    return plan.copy();
  }

  @override
  Future<LocalWorkoutPlan> createOrUpdate(LocalWorkoutPlan plan) async {
    calls.add('createOrUpdate');
    return plan.copy();
  }

  @override
  Future<LocalWorkoutPlan> update(LocalWorkoutPlan plan) async {
    calls.add('update');
    return plan.copy();
  }

  @override
  Future<void> delete(String id) async => calls.add('delete');
}

void main() {
  // Pure unit tests use an in-memory API response fixture for exercise data.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    installExerciseCatalogTestItems();
    SharedPreferences.setMockInitialValues({});
    AuthTokenStore.instance.setAccessToken('test-token');
  });
  tearDown(() => AuthTokenStore.instance.clear());

  LocalWorkoutStore makeStore(String? userId) =>
      LocalWorkoutStore(userId, api: _PassThroughTemplateApi());

  test('an old template store cannot sync with the next account', () async {
    final api = _RecordingTemplateApi();
    final store = LocalWorkoutStore('alice', api: api);
    final plan = LocalWorkoutPlan(
      name: 'Private',
      exercises: [
        WorkoutDraftExercise((await ExerciseCatalogItem.load()).first),
      ],
    );
    final pending = store.save(plan);
    AuthTokenStore.instance.setAccessToken('bob-token');
    await expectLater(pending, throwsStateError);
    await expectLater(store.load(), throwsStateError);
    expect(api.calls, isEmpty);
  });

  test('本地模板按账号隔离，保存与读取保留每组数据', () async {
    final exercise = (await ExerciseCatalogItem.load()).first;
    final draft = WorkoutDraftExercise(exercise);
    draft.sets.first.amount = 8;
    draft.sets.first.weight = 12.5;
    final original = LocalWorkoutPlan(name: 'Treino', exercises: [draft]);
    final alice = makeStore('alice');
    await alice.add(original);
    draft.sets.first.amount = 20;
    final restored = await alice.load();
    expect(restored.single.name, 'Treino');
    expect(restored.single.exercises.single.sets.first.amount, 8);
    expect(restored.single.exercises.single.sets.first.weight, 12.5);
    expect(await makeStore('bob').load(), isEmpty);
    expect(await makeStore(null).load(), isEmpty);
  });

  test('损坏的模板不会被新的保存覆盖', () async {
    final key =
        'activity.workouts.v1.${base64Url.encode(utf8.encode('user:alice'))}';
    SharedPreferences.setMockInitialValues({key: '{broken'});
    final exercise = (await ExerciseCatalogItem.load()).first;
    final store = makeStore('alice');
    await expectLater(
      store.add(
        LocalWorkoutPlan(
          name: 'A',
          exercises: [WorkoutDraftExercise(exercise)],
        ),
      ),
      throwsFormatException,
    );
    expect((await SharedPreferences.getInstance()).getString(key), '{broken');
  });
  test('并发保存不会覆盖之前的模板', () async {
    final exercise = (await ExerciseCatalogItem.load()).first;
    final store = makeStore('alice');
    await Future.wait([
      store.add(
        LocalWorkoutPlan(
          name: 'A',
          exercises: [WorkoutDraftExercise(exercise)],
        ),
      ),
      makeStore('alice').add(
        LocalWorkoutPlan(
          name: 'B',
          exercises: [WorkoutDraftExercise(exercise)],
        ),
      ),
    ]);
    expect((await store.load()).map((e) => e.name), ['B', 'A']);
  });
  test('替换时检查原模板未被其他页面修改', () async {
    final exercise = (await ExerciseCatalogItem.load()).first;
    final store = makeStore('alice');
    final plan = LocalWorkoutPlan(
      name: 'A',
      exercises: [WorkoutDraftExercise(exercise)],
    );
    await store.add(plan);
    final before = (await store.load()).single;
    await store.update(before.copy(name: 'B'));
    await expectLater(
      store.replaceIfUnchanged(before, before.copy(name: 'C')),
      throwsStateError,
    );
    expect((await store.load()).single.name, 'B');
  });
  test('旧模板迁移后按标识编辑、复制和删除，不影响同名数据', () async {
    final key =
        'activity.workouts.v1.${base64Url.encode(utf8.encode('user:alice'))}';
    final exercise = (await ExerciseCatalogItem.load()).first;
    final old = LocalWorkoutPlan(
      name: 'A',
      exercises: [WorkoutDraftExercise(exercise)],
    ).toJson()..remove('id');
    SharedPreferences.setMockInitialValues({
      key: jsonEncode([old, old]),
    });
    final store = makeStore('alice');
    final before = await store.load();
    expect(before.map((p) => p.id).toSet().length, 2);
    await store.update(before.first.copy(name: 'Editado'));
    var plans = await store.load();
    expect(plans.map((p) => p.name), ['Editado', 'A']);
    await store.duplicate(plans.first);
    plans = await store.load();
    expect(plans.first.name, 'Editado (2)');
    expect(plans.map((p) => p.id).toSet().length, 3);
    await store.delete(before.first.id, origin: WorkoutPlanOrigin.device);
    plans = await store.load();
    expect(plans.map((p) => p.name), ['Editado (2)', 'A']);
    await expectLater(store.update(before.first), throwsStateError);
    expect((await store.load()).length, 2);
  });

  test('删除示例覆盖只隐藏对应示例，保留本地训练且隔离账号', () async {
    final exercise = (await ExerciseCatalogItem.load()).first;
    final store = makeStore('alice');
    await store.update(
      LocalWorkoutPlan(
        id: 'demo:0',
        name: '示例',
        exercises: [WorkoutDraftExercise(exercise)],
        origin: WorkoutPlanOrigin.catalog,
      ),
    );
    await store.add(
      LocalWorkoutPlan(name: '本地', exercises: [WorkoutDraftExercise(exercise)]),
    );
    await store.delete('demo:0', origin: WorkoutPlanOrigin.catalog);
    expect((await store.load()).single.name, '本地');
    expect(await store.hiddenDemoIds(), {'demo:0'});
    expect(await makeStore('bob').hiddenDemoIds(), isEmpty);
    await expectLater(
      store.update(
        LocalWorkoutPlan(
          id: 'demo:0',
          name: '旧示例',
          exercises: [WorkoutDraftExercise(exercise)],
          origin: WorkoutPlanOrigin.catalog,
        ),
      ),
      throwsStateError,
    );
  });
  test('复制避开可见示例重名，副本置顶且组数据独立', () async {
    final exercise = (await ExerciseCatalogItem.load()).first;
    final original = LocalWorkoutPlan(
      name: 'Pernas',
      exercises: [WorkoutDraftExercise(exercise)],
    );
    final occupiedDemo = LocalWorkoutPlan(
      id: 'demo:5',
      name: 'Pernas (2)',
      exercises: [WorkoutDraftExercise(exercise)],
      origin: WorkoutPlanOrigin.catalog,
    );
    final store = makeStore('alice');
    await store.add(original);
    final saved = (await store.load()).single;
    await store.duplicate(saved, demoPlans: [occupiedDemo]);
    var plans = await store.load();
    expect(plans.map((p) => p.name), ['Pernas (3)', 'Pernas']);
    expect(plans.first.id, isNot(saved.id));
    expect(plans.first.setCount, saved.setCount);
    expect(
      plans.first.exercises.first.sets.first.weight,
      saved.exercises.first.sets.first.weight,
    );
    final copy = plans.first;
    copy.exercises.first.sets.first.weight = 42.5;
    await store.update(copy);
    expect(
      (await store.load()).last.exercises.first.sets.first.weight,
      saved.exercises.first.sets.first.weight,
    );
    await store.duplicate(saved, demoPlans: [occupiedDemo]);
    plans = await store.load();
    expect(plans.map((p) => p.name), ['Pernas (4)', 'Pernas (3)', 'Pernas']);
    await store.duplicate(plans[1], demoPlans: [occupiedDemo]);
    expect((await store.load()).first.name, 'Pernas (3) (2)');
    expect((await makeStore('alice').load()).length, 4);
  });
  test('训练记录复制保留完成组，普通模板 JSON 不携带会话状态', () async {
    final exercise = (await ExerciseCatalogItem.load()).first;
    final plan = LocalWorkoutPlan(
      name: 'Treino',
      exercises: [
        WorkoutDraftExercise.withSets(exercise, [
          WorkoutDraftSet(amount: 8, weight: 20, completed: true),
          WorkoutDraftSet(amount: 8, weight: 20),
        ]),
      ],
    );

    final copy = plan.copy();
    expect(copy.exercises.single.sets.first.completed, isTrue);
    final templateSets =
        (plan.toJson()['exercises'] as List).single['sets'] as List;
    expect(templateSets.first.containsKey('completed'), isFalse);
    final sessionSets =
        (plan.toJson(includeCompletion: true)['exercises'] as List)
                .single['sets']
            as List;
    expect(sessionSets.first['completed'], isTrue);
    expect(sessionSets.last.containsKey('completed'), isFalse);
  });

  test('来源跟着接口走，与 id 写法无关', () async {
    final exercise = (await ExerciseCatalogItem.load()).first;
    // 同一串 UUID：写成示例就不许同步，写成设备模板才同步。
    const uuid = '8b1f4c62-5d3a-4c88-9b21-7f0d2e6a9c15';

    final catalogApi = _RecordingTemplateApi();
    final catalogStore = LocalWorkoutStore('alice', api: catalogApi);
    await catalogStore.save(
      LocalWorkoutPlan(
        id: uuid,
        name: '示例',
        exercises: [WorkoutDraftExercise(exercise)],
        origin: WorkoutPlanOrigin.catalog,
      ),
    );
    expect(catalogApi.calls, isEmpty, reason: '示例只留在本地，不能写服务器');
    final saved = (await catalogStore.load()).single;
    expect(saved.id, uuid);
    expect(saved.origin, WorkoutPlanOrigin.catalog);

    final deviceApi = _RecordingTemplateApi();
    final deviceStore = LocalWorkoutStore('bob', api: deviceApi);
    await deviceStore.save(
      LocalWorkoutPlan(
        id: uuid,
        name: '本地',
        exercises: [WorkoutDraftExercise(exercise)],
      ),
    );
    expect(deviceApi.calls, ['createOrUpdate']);
  });

  test('旧数据没有 origin 字段时按 id 约定回退来源', () async {
    final key =
        'activity.workouts.v1.${base64Url.encode(utf8.encode('user:alice'))}';
    final exercise = (await ExerciseCatalogItem.load()).first;
    final legacyRemote = LocalWorkoutPlan(
      id: '65b0f0a4-1e8b-4f6a-9a2c-0d1e2f3a4b5c',
      name: '远端',
      exercises: [WorkoutDraftExercise(exercise)],
    ).toJson()..remove('origin');
    final legacyCatalog = LocalWorkoutPlan(
      id: 'demo:9',
      name: '示例',
      exercises: [WorkoutDraftExercise(exercise)],
    ).toJson()..remove('origin');
    SharedPreferences.setMockInitialValues({
      key: jsonEncode([
        legacyRemote,
        legacyCatalog,
        {'id': 'demo:10', 'deleted': true},
      ]),
    });

    final plans = await makeStore('alice').load();
    // 远端行的 id 形状仍然指向服务器，替身里没有它 → 被清掉；
    // 示例留在本地，墓碑也照旧可读。
    expect(plans.map((p) => p.name), ['示例']);
    expect(plans.single.origin, WorkoutPlanOrigin.catalog);
    expect(await makeStore('alice').hiddenDemoIds(), {'demo:10'});
  });
}
