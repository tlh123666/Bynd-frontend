import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import 'local_workout_store.dart';

/// Authenticated template API adapter. Templates are owner scoped on server.
class WorkoutTemplateApi {
  WorkoutTemplateApi({ApiClient? client})
    : _client = client ?? ApiClient.configured();
  final ApiClient _client;

  Future<List<LocalWorkoutPlan>> list() async {
    final token = _token;
    final data = await _client.request(
      'GET',
      ApiEndpoints.workoutTemplates,
      expectedAccessToken: token,
    );
    final rows = data['items'];
    if (rows is! List) throw const FormatException('Invalid workout templates');
    final plans = <LocalWorkoutPlan>[];
    for (final row in rows) {
      final parsed = await LocalWorkoutPlan.fromJson(row);
      if (parsed == null) {
        throw const FormatException('Invalid workout template');
      }
      plans.add(parsed);
    }
    return plans;
  }

  Future<LocalWorkoutPlan> create(LocalWorkoutPlan plan) async {
    final data = await _client.request(
      'POST',
      ApiEndpoints.workoutTemplates,
      expectedAccessToken: _token,
      body: _body(plan),
    );
    return _withServerId(plan, data);
  }

  /// Resolves an ambiguous POST retry to the existing owner-scoped template
  /// and turns subsequent edits into a PUT on its canonical server ID.
  Future<LocalWorkoutPlan> createOrUpdate(LocalWorkoutPlan plan) async {
    try {
      return await create(plan);
    } on ApiException catch (error) {
      if (error.statusCode != 409) rethrow;
      final existing = (await list()).where(
        (item) => item.clientRequestId == plan.clientRequestId,
      );
      if (existing.length != 1) rethrow;
      return update(plan.copy(id: existing.single.id));
    }
  }

  Future<LocalWorkoutPlan> update(LocalWorkoutPlan plan) async {
    final data = await _client.request(
      'PUT',
      ApiEndpoints.workoutTemplate(plan.id),
      expectedAccessToken: _token,
      body: _body(plan),
    );
    return _withServerId(plan, data);
  }

  Future<void> delete(String id) async {
    await _client.request(
      'DELETE',
      ApiEndpoints.workoutTemplate(id),
      expectedAccessToken: _token,
    );
  }

  String get _token {
    final token = AuthSession.instance.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Authentication is required');
    }
    return token;
  }

  Map<String, Object?> _body(LocalWorkoutPlan plan) => {
    'clientRequestId': plan.clientRequestId,
    'name': plan.name.trim(),
    'exercises': [
      for (final exercise in plan.exercises)
        {
          'id': exercise.exercise.id,
          'sets': [
            for (final set in exercise.sets)
              {'amount': set.amount, 'weight': set.weight},
          ],
        },
    ],
  };

  LocalWorkoutPlan _withServerId(
    LocalWorkoutPlan plan,
    Map<String, dynamic> data,
  ) {
    final id = data['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Template ID missing');
    }
    return plan.copy(id: id);
  }
}
