import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/auth/auth_session.dart';
import '../presentation/models/exercise_catalog_item.dart';
import '../presentation/models/workout_draft_exercise.dart';
import 'workout_template_api.dart';

/// 保存在当前设备的训练模板，不代表已完成的运动或服务器数据。
class LocalWorkoutPlan {
  LocalWorkoutPlan({
    String? id,
    String? clientRequestId,
    required this.name,
    required this.exercises,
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

  static Future<LocalWorkoutPlan?> fromJson(Object? value) async {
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
            !(set['weight'] as num).isFinite) {
          throw const FormatException('Invalid active set');
        }
        sets.add(
          WorkoutDraftSet(
            amount: set['amount'] as int,
            weight: (set['weight'] as num).toDouble(),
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
    );
  }

  int get setCount => exercises.fold(0, (sum, item) => sum + item.sets.length);
  double get liftedWeight =>
      exercises.fold(0, (sum, item) => sum + item.liftedWeight);

  Map<String, Object> toJson() => {
    'id': id,
    'clientRequestId': clientRequestId,
    'name': name,
    'exercises': [
      for (final item in exercises)
        {
          'id': item.exercise.id,
          'sets': [
            for (final set in item.sets)
              {'amount': set.amount, 'weight': set.weight},
          ],
        },
    ],
  };

  /// 保存和开始时复制，避免多个页面共享可变的组数。
  LocalWorkoutPlan copy({String? id, String? name}) => LocalWorkoutPlan(
    id: id ?? this.id,
    clientRequestId: clientRequestId,
    name: name ?? this.name,
    exercises: [for (final item in exercises) item.copy()],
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
  WorkoutTemplateApi get _templateApi => _api ?? WorkoutTemplateApi();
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
    if (_userId == null || AuthSession.instance.accessToken == null) {
      return local;
    }
    try {
      final api = _templateApi;
      var remote = await api.list();
      for (final plan in local.where(
        (item) => !item.id.startsWith('demo:') && !_isRemoteId(item.id),
      )) {
        final existing = remote.where(
          (item) => item.clientRequestId == plan.clientRequestId,
        );
        if (existing.isEmpty) remote.add(await api.createOrUpdate(plan));
      }
      final remoteIds = remote.map((plan) => plan.id).toSet();
      if (remote.isNotEmpty || local.any((plan) => _isRemoteId(plan.id))) {
        await _mutate((plans, _) {
          for (final old in local.where(
            (plan) => !plan.id.startsWith('demo:') && !_isRemoteId(plan.id),
          )) {
            plans.removeWhere((plan) => plan.id == old.id);
          }
          plans.removeWhere(
            (plan) => _isRemoteId(plan.id) && !remoteIds.contains(plan.id),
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
          plans.removeWhere((plan) => _isRemoteId(plan.id));
        });
      }
      final (plans, _) = await _readState();
      return plans;
    } catch (_) {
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
        if (value['id'] is! String ||
            !(value['id'] as String).startsWith('demo:')) {
          throw const FormatException('Invalid deleted workout');
        }
        hidden.add(value['id'] as String);
        continue;
      }
      if (value is! Map ||
          value['name'] is! String ||
          value['exercises'] is! List) {
        throw const FormatException('Invalid workout');
      }
      final id = value['id'] ?? 'legacy:$index';
      if (id is! String || id.isEmpty || !ids.add(id)) {
        throw const FormatException('Invalid workout id');
      }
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
        ),
      );
    }
    return (plans, hidden);
  }

  Future<void> add(LocalWorkoutPlan plan) => save(plan);

  /// 同一标识覆盖已有模板；旧版本无标识数据在首次写入时安全迁移。
  Future<void> save(LocalWorkoutPlan plan) {
    if (_userId != null &&
        !plan.id.startsWith('demo:') &&
        !_isRemoteId(plan.id)) {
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
    if (_userId != null && !snapshot.id.startsWith('demo:')) {
      if (AuthSession.instance.accessToken == null) {
        throw StateError(
          'Authentication is required to save a workout template',
        );
      }
      final api = _templateApi;
      snapshot = _isRemoteId(snapshot.id)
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
        if (index < 0 &&
            (!snapshot.id.startsWith('demo:') ||
                hidden.contains(snapshot.id)) &&
            !_isRemoteId(snapshot.id)) {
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
    if (snapshot.id.startsWith('demo:')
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

  Future<void> delete(String id) async {
    if (_userId != null && !id.startsWith('demo:')) {
      if (AuthSession.instance.accessToken == null) {
        throw StateError(
          'Authentication is required to delete a workout template',
        );
      }
      final api = _templateApi;
      if (_isRemoteId(id)) {
        await api.delete(id);
      } else {
        final local = (await _readState()).$1.where((plan) => plan.id == id);
        if (local.length != 1) throw StateError('Workout no longer exists');
        final remote = await api.list();
        final matches = remote.where(
          (plan) => plan.clientRequestId == local.single.clientRequestId,
        );
        if (matches.length == 1) await api.delete(matches.single.id);
      }
    }
    await _mutate((plans, hidden) {
      final index = plans.indexWhere((p) => p.id == id);
      if (index >= 0) plans.removeAt(index);
      if (id.startsWith('demo:')) {
        hidden.add(id);
      } else if (index < 0) {
        throw StateError('Workout no longer exists');
      }
    });
  }

  bool _isRemoteId(String id) => RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(id);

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
        change(plans, hidden);
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(
          _key,
          jsonEncode([
            for (final item in plans) item.toJson(),
            for (final id in hidden) {'id': id, 'deleted': true},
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
