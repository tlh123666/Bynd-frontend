import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/auth/auth_session.dart';
import '../presentation/models/exercise_catalog_item.dart';
import '../presentation/models/workout_draft_exercise.dart';
import 'workout_template_api.dart';

/// 模板的来源，决定保存和删除时是否需要访问服务器。
///
/// 以前靠 id 的写法推断来源（`demo:` 前缀是示例、UUID 形状是服务器模板），
/// 于是 id 的编码方式变成了接口契约：服务端换一种 id 写法，客户端就会把
/// 只读示例当成用户自己的模板，甚至尝试 PUT 到别人的路径上。来源是「哪个
/// 接口返回的」这个事实，与 id 长什么样无关，所以显式携带。
enum WorkoutPlanOrigin {
  /// 本设备创建，尚未同步；登录状态下保存需要先创建到服务器。
  device,

  /// 服务器上属于当前用户的模板。
  remote,

  /// 服务端下发的只读示例：不写服务器，编辑后以同一 id 覆盖本地副本，
  /// 删除只是在本地隐藏。
  catalog,
}

/// 服务器模板的 id 形状，只用于识别本次改版前写入的旧数据。
final _remoteIdPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

WorkoutPlanOrigin? _originFromJson(Object? raw) {
  if (raw is! String) return null;
  for (final value in WorkoutPlanOrigin.values) {
    if (value.name == raw) return value;
  }
  return null;
}

/// IDs used by the first catalog API version. Keep the mapping so local copies
/// and hidden-template markers continue to match the stable server IDs.
const _legacyCatalogIds = <String, String>{
  'demo:1': 'catalog-legs-glutes',
  'demo:2': 'catalog-upper-body',
  'demo:3': 'catalog-full-body',
  'demo:4': 'catalog-legs',
  'demo:5': 'catalog-upper-body-core',
  'demo:6': 'catalog-light-mobility',
};

String _canonicalCatalogId(String id) => _legacyCatalogIds[id] ?? id;

/// 旧版本没有 origin 字段，只能按当时的编码约定反推来源：UUID 是服务器模板，
/// `demo:` 前缀是示例。仅用于读历史数据，新写入一律带 origin。
WorkoutPlanOrigin _legacyOrigin(String id) {
  if (_remoteIdPattern.hasMatch(id)) return WorkoutPlanOrigin.remote;
  if (id.startsWith('demo:')) return WorkoutPlanOrigin.catalog;
  return WorkoutPlanOrigin.device;
}

/// 保存在当前设备的训练模板，不代表已完成的运动或服务器数据。
class LocalWorkoutPlan {
  LocalWorkoutPlan({
    String? id,
    String? clientRequestId,
    required this.name,
    required this.exercises,
    this.origin = WorkoutPlanOrigin.device,
  }) : id = id ?? _newId(),
       clientRequestId = clientRequestId ?? id ?? _newId();
  static String _newId() {
    // Web 的位移按 32 位处理，不能用 1 << 32 作为随机数上界。
    final random = Random.secure();
    final suffix = List.generate(
      12,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return 'local:${DateTime.now().microsecondsSinceEpoch}:$suffix';
  }

  final String id;
  final String clientRequestId;
  final String name;
  final List<WorkoutDraftExercise> exercises;
  final WorkoutPlanOrigin origin;

  static Future<LocalWorkoutPlan?> fromJson(
    Object? value, {
    WorkoutPlanOrigin origin = WorkoutPlanOrigin.device,
  }) async {
    if (value == null) return null;
    if (value is! Map ||
        value['name'] is! String ||
        value['exercises'] is! List) {
      throw const FormatException('Invalid active workout');
    }
    final catalog = {
      for (final item in await ExerciseCatalogItem.load()) item.id: item,
    };
    final exercises = <WorkoutDraftExercise>[];
    for (final row in value['exercises'] as List) {
      if (row is! Map || row['id'] is! String || row['sets'] is! List) {
        throw const FormatException('Invalid active exercise');
      }
      final exercise = catalog[row['id']];
      if (exercise == null) {
        throw const FormatException('Unknown active exercise');
      }
      final sets = <WorkoutDraftSet>[];
      for (final set in row['sets'] as List) {
        if (set is! Map ||
            set['amount'] is! int ||
            set['weight'] is! num ||
            (set['amount'] as int) < 1 ||
            (set['weight'] as num) < 0 ||
            !(set['weight'] as num).isFinite ||
            (set['completed'] != null && set['completed'] is! bool)) {
          throw const FormatException('Invalid active set');
        }
        sets.add(
          WorkoutDraftSet(
            amount: set['amount'] as int,
            weight: (set['weight'] as num).toDouble(),
            completed: set['completed'] == true,
          ),
        );
      }
      if (sets.isEmpty) throw const FormatException('Empty active exercise');
      exercises.add(WorkoutDraftExercise.withSets(exercise, sets));
    }
    final id = value['id'];
    final clientRequestId = value['clientRequestId'];
    return LocalWorkoutPlan(
      id: id is String ? id : null,
      clientRequestId: clientRequestId is String
          ? clientRequestId
          : id is String
          ? id
          : null,
      name: value['name'] as String,
      exercises: exercises,
      origin: _originFromJson(value['origin']) ?? origin,
    );
  }

  int get setCount => exercises.fold(0, (sum, item) => sum + item.sets.length);
  double get liftedWeight =>
      exercises.fold(0, (sum, item) => sum + item.liftedWeight);

  Map<String, Object> toJson({
    bool includeCompletion = false,
    bool completeAllSets = false,
  }) => {
    'id': id,
    'clientRequestId': clientRequestId,
    'origin': origin.name,
    'name': name,
    'exercises': [
      for (final item in exercises)
        {
          'id': item.exercise.id,
          'sets': [
            for (final set in item.sets)
              {
                'amount': set.amount,
                'weight': set.weight,
                if (includeCompletion && (set.completed || completeAllSets))
                  'completed': true,
              },
          ],
        },
    ],
  };

  /// 保存和开始时复制，避免多个页面共享可变的组数。
  LocalWorkoutPlan copy({
    String? id,
    String? name,
    WorkoutPlanOrigin? origin,
  }) => LocalWorkoutPlan(
    id: id ?? this.id,
    clientRequestId: clientRequestId,
    name: name ?? this.name,
    exercises: [for (final item in exercises) item.copy()],
    origin: origin ?? this.origin,
  );
}

class LocalWorkoutStore {
  LocalWorkoutStore(String? userId, {WorkoutTemplateApi? api})
    : _userId = userId,
      // ignore: prefer_initializing_formals
      _api = api,
      _key =
          'activity.workouts.v1.${base64Url.encode(utf8.encode(userId == null ? 'guest:' : 'user:$userId'))}';
  final String? _userId;
  // 可注入模板 API：生产走真实 HTTP，测试可注入内存实现验证本地存储逻辑。
  final WorkoutTemplateApi? _api;
  // A store remains bound to its owner even across awaited local reads.
  final int _sessionRevision = AuthSession.instance.revision;
  void _checkOwner() {
    if (_userId != null && AuthSession.instance.revision != _sessionRevision) {
      throw StateError('Workout account changed');
    }
  }

  WorkoutTemplateApi get _templateApi {
    _checkOwner();
    return _api ?? WorkoutTemplateApi();
  }

  final String _key;
  static Future<void>? _writes;

  Future<List<dynamic>> _readEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) throw const FormatException('Invalid workout list');
    return decoded;
  }

  Future<List<LocalWorkoutPlan>> load() async {
    final local = (await _readState()).$1;
    _checkOwner();
    if (_userId == null || AuthSession.instance.accessToken == null) {
      return local;
    }
    try {
      final api = _templateApi;
      var remote = await api.list();
      _checkOwner();
      for (final plan in local.where(
        (item) => item.origin == WorkoutPlanOrigin.device,
      )) {
        final existing = remote.where(
          (item) => item.clientRequestId == plan.clientRequestId,
        );
        if (existing.isEmpty) {
          remote.add(await api.createOrUpdate(plan));
          _checkOwner();
        }
      }
      final remoteIds = remote.map((plan) => plan.id).toSet();
      if (remote.isNotEmpty ||
          local.any((plan) => plan.origin == WorkoutPlanOrigin.remote)) {
        await _mutate((plans, _) {
          for (final old in local.where(
            (plan) => plan.origin == WorkoutPlanOrigin.device,
          )) {
            plans.removeWhere((plan) => plan.id == old.id);
          }
          plans.removeWhere(
            (plan) =>
                plan.origin == WorkoutPlanOrigin.remote &&
                !remoteIds.contains(plan.id),
          );
          for (final item in remote.reversed) {
            final index = plans.indexWhere((plan) => plan.id == item.id);
            if (index < 0) {
              plans.insert(0, item);
            } else {
              plans[index] = item;
            }
          }
        });
      } else {
        await _mutate((plans, _) {
          plans.removeWhere((plan) => plan.origin == WorkoutPlanOrigin.remote);
        });
      }
      final (plans, _) = await _readState();
      _checkOwner();
      return plans;
    } catch (_) {
      _checkOwner();
      return local;
    }
  }

  Future<Set<String>> hiddenDemoIds() async => (await _readState()).$2;

  Future<(List<LocalWorkoutPlan>, Set<String>)> _readState() async {
    final decoded = await _readEntries();
    final catalog = {
      for (final item in await ExerciseCatalogItem.load()) item.id: item,
    };
    final plans = <LocalWorkoutPlan>[];
    final hidden = <String>{};
    final ids = <String>{};
    for (var index = 0; index < decoded.length; index++) {
      final value = decoded[index];
      if (value is Map && value['deleted'] == true) {
        // 只有示例会被隐藏；本地或服务器模板删除是直接移除，留下墓碑说明
        // 数据被改坏了，宁可报错也不能默默吞掉。
        final storedId = value['id'];
        if (storedId is! String ||
            (_originFromJson(value['origin']) ?? _legacyOrigin(storedId)) !=
                WorkoutPlanOrigin.catalog) {
          throw const FormatException('Invalid deleted workout');
        }
        hidden.add(_canonicalCatalogId(storedId));
        continue;
      }
      if (value is! Map ||
          value['name'] is! String ||
          value['exercises'] is! List) {
        throw const FormatException('Invalid workout');
      }
      final storedId = value['id'] ?? 'legacy:$index';
      if (storedId is! String || storedId.isEmpty) {
        throw const FormatException('Invalid workout id');
      }
      final origin =
          _originFromJson(value['origin']) ?? _legacyOrigin(storedId);
      final id = origin == WorkoutPlanOrigin.catalog
          ? _canonicalCatalogId(storedId)
          : storedId;
      if (!ids.add(id)) throw const FormatException('Invalid workout id');
      final exercises = <WorkoutDraftExercise>[];
      for (final row in value['exercises'] as List) {
        if (row is! Map || row['id'] is! String || row['sets'] is! List) {
          throw const FormatException('Invalid exercise');
        }
        final exercise = catalog[row['id']];
        if (exercise == null) throw const FormatException('Unknown exercise');
        final sets = <WorkoutDraftSet>[];
        for (final set in row['sets'] as List) {
          if (set is! Map ||
              set['amount'] is! int ||
              set['weight'] is! num ||
              (set['amount'] as int) < 1 ||
              (set['weight'] as num) < 0 ||
              !(set['weight'] as num).isFinite) {
            throw const FormatException('Invalid set');
          }
          sets.add(
            WorkoutDraftSet(
              amount: set['amount'] as int,
              weight: (set['weight'] as num).toDouble(),
            ),
          );
        }
        if (sets.isEmpty) throw const FormatException('Empty exercise');
        exercises.add(WorkoutDraftExercise.withSets(exercise, sets));
      }
      if (exercises.isEmpty) throw const FormatException('Empty workout');
      plans.add(
        LocalWorkoutPlan(
          id: id,
          clientRequestId: value['clientRequestId'] is String
              ? value['clientRequestId'] as String
              : id,
          name: value['name'] as String,
          exercises: exercises,
          origin: origin,
        ),
      );
    }
    return (plans, hidden);
  }

  Future<void> add(LocalWorkoutPlan plan) => save(plan);

  /// 同一标识覆盖已有模板；旧版本无标识数据在首次写入时安全迁移。
  Future<void> save(LocalWorkoutPlan plan) {
    if (_userId != null && plan.origin == WorkoutPlanOrigin.device) {
      if (AuthSession.instance.accessToken == null) {
        throw StateError(
          'Authentication is required to save a workout template',
        );
      }
      return _savePendingThenCreate(plan);
    }
    return _saveRemoteThenLocal(
      plan,
      (snapshot) => _mutate((plans, hidden) {
        if (snapshot.id != plan.id) {
          plans.removeWhere((item) => item.id == plan.id);
        }
        final index = plans.indexWhere((p) => p.id == snapshot.id);
        if (index < 0) {
          plans.insert(0, snapshot);
        } else {
          plans[index] = snapshot;
        }
        hidden.remove(snapshot.id);
      }),
    );
  }

  Future<void> _savePendingThenCreate(LocalWorkoutPlan plan) async {
    Future<void> persist(LocalWorkoutPlan snapshot) => _mutate((plans, hidden) {
      if (snapshot.id != plan.id) {
        plans.removeWhere((item) => item.id == plan.id);
      }
      final index = plans.indexWhere((item) => item.id == snapshot.id);
      if (index < 0) {
        plans.insert(0, snapshot);
      } else {
        plans[index] = snapshot;
      }
      hidden.remove(snapshot.id);
    });

    final pending = plan.copy();
    await persist(pending);
    final created = await _templateApi.createOrUpdate(pending);
    await persist(created);
  }

  Future<void> _saveRemoteThenLocal(
    LocalWorkoutPlan plan,
    Future<void> Function(LocalWorkoutPlan) persist,
  ) async {
    var snapshot = plan.copy();
    if (_userId != null && snapshot.origin != WorkoutPlanOrigin.catalog) {
      if (AuthSession.instance.accessToken == null) {
        throw StateError(
          'Authentication is required to save a workout template',
        );
      }
      final api = _templateApi;
      snapshot = snapshot.origin == WorkoutPlanOrigin.remote
          ? await api.update(snapshot)
          : await api.createOrUpdate(snapshot);
    }
    await persist(snapshot);
  }

  /// 编辑已删除的本地模板时拒绝覆盖，避免旧页面重新创建已删除的数据。
  Future<void> update(LocalWorkoutPlan plan) {
    return _saveRemoteThenLocal(
      plan,
      (snapshot) => _mutate((plans, hidden) {
        if (snapshot.id != plan.id) {
          plans.removeWhere((item) => item.id == plan.id);
        }
        final index = plans.indexWhere((p) => p.id == snapshot.id);
        // 服务器模板可能只存在于服务端（本地被清过），允许写回本地；
        // 本地模板和已隐藏的示例不允许凭空重建，否则会悄悄复活已删除的数据。
        if (index < 0 &&
            snapshot.origin != WorkoutPlanOrigin.remote &&
            (snapshot.origin != WorkoutPlanOrigin.catalog ||
                hidden.contains(snapshot.id))) {
          throw StateError('Workout no longer exists');
        }
        if (index < 0) {
          plans.insert(0, snapshot);
        } else {
          plans[index] = snapshot;
        }
      }),
    );
  }

  /// 确认替换期间若模板被其他页面修改，拒绝覆盖新数据。
  Future<void> replaceIfUnchanged(
    LocalWorkoutPlan original,
    LocalWorkoutPlan next,
  ) {
    final before = jsonEncode(original.toJson());
    final replacement = next.copy();
    if (replacement.id != original.id) {
      throw ArgumentError('Workout id changed');
    }
    return _saveRemoteThenLocal(
      replacement,
      (saved) => _mutate((plans, hidden) {
        final index = plans.indexWhere((plan) => plan.id == original.id);
        if (index < 0 || jsonEncode(plans[index].toJson()) != before) {
          throw StateError('Workout changed or no longer exists');
        }
        plans[index] = saved;
      }),
    );
  }

  Future<void> duplicate(
    LocalWorkoutPlan plan, {
    Iterable<LocalWorkoutPlan> demoPlans = const [],
  }) async {
    final snapshot = plan.copy();
    final demos = demoPlans.map((p) => p.copy()).toList();
    final current = await _readState();
    final plans = current.$1;
    final hidden = current.$2;
    if (snapshot.origin == WorkoutPlanOrigin.catalog
        ? hidden.contains(snapshot.id)
        : !plans.any((p) => p.id == snapshot.id)) {
      throw StateError('Workout no longer exists');
    }
    // 示例可能已被修改或隐藏，按当前实际可见的训练名称避开重名。
    final overriddenIds = plans.map((p) => p.id).toSet();
    final names = {
      for (final p in plans) p.name.trim().toLowerCase(),
      for (final p in demos)
        if (!hidden.contains(p.id) && !overriddenIds.contains(p.id))
          p.name.trim().toLowerCase(),
    };
    var n = 2;
    var name = '${snapshot.name} ($n)';
    while (names.contains(name.toLowerCase())) {
      n++;
      name = '${snapshot.name} ($n)';
    }
    final copy = LocalWorkoutPlan(
      name: name,
      exercises: snapshot.exercises.map((e) => e.copy()).toList(),
    );
    await save(copy);
  }

  /// 删除模板。
  ///
  /// [origin] 由调用方给出，而不是从 id 反推：示例可能是被本地覆盖过的副本，
  /// 也可能只存在于服务端目录里，靠字符串判断在 id 换写法那天就会出错。
  /// 示例只在本地隐藏（服务端目录是公共数据，用户删不掉）；本地模板顺带删掉
  /// 服务端对应行；服务器模板直接删服务端。
  Future<void> delete(String id, {required WorkoutPlanOrigin origin}) async {
    final local = (await _readState()).$1
        .where((plan) => plan.id == id)
        .toList();
    if (origin != WorkoutPlanOrigin.catalog && local.length != 1) {
      throw StateError('Workout no longer exists');
    }
    if (_userId != null && origin != WorkoutPlanOrigin.catalog) {
      if (AuthSession.instance.accessToken == null) {
        throw StateError(
          'Authentication is required to delete a workout template',
        );
      }
      final api = _templateApi;
      if (origin == WorkoutPlanOrigin.remote) {
        await api.delete(id);
      } else {
        final remote = await api.list();
        _checkOwner();
        final matches = remote.where(
          (plan) => plan.clientRequestId == local.single.clientRequestId,
        );
        if (matches.length == 1) await api.delete(matches.single.id);
      }
    }
    await _mutate((plans, hidden) {
      final index = plans.indexWhere((p) => p.id == id);
      if (index >= 0) plans.removeAt(index);
      if (origin == WorkoutPlanOrigin.catalog) {
        hidden.add(id);
      } else if (index < 0) {
        throw StateError('Workout no longer exists');
      }
    });
  }

  Future<void> _mutate(
    void Function(List<LocalWorkoutPlan>, Set<String>) change,
  ) {
    final result = Completer<void>();
    final finished = Completer<void>();
    // 串行化写入，避免并发保存互相覆盖。
    final previous = _writes;
    _writes = finished.future;
    Future<void> write() async {
      try {
        // 原数据读取失败时不能覆盖它，留待用户恢复。
        final (plans, hidden) = await _readState();
        _checkOwner();
        change(plans, hidden);
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(
          _key,
          jsonEncode([
            for (final item in plans) item.toJson(),
            // 墓碑只用于隐藏示例，来源因此总是 catalog。
            for (final id in hidden)
              {'id': id, 'deleted': true, 'origin': 'catalog'},
          ]),
        )) {
          throw StateError('Unable to save workout');
        }
        if (identical(_writes, finished.future)) _writes = null;
        finished.complete();
        result.complete();
      } catch (error, stack) {
        if (identical(_writes, finished.future)) _writes = null;
        finished.complete();
        result.completeError(error, stack);
      }
    }

    if (previous == null) {
      write();
    } else {
      previous.then((_) => write());
    }
    return result.future;
  }
}
