import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import 'local_workout_store.dart';

class WorkoutTemplatePage {
  const WorkoutTemplatePage({
    required this.items,
    required this.pageSize,
    required this.nextCursor,
  });

  final List<LocalWorkoutPlan> items;
  final int pageSize;
  final String? nextCursor;
}

/// Authenticated template API adapter. Templates are owner scoped on server.
class WorkoutTemplateApi {
  WorkoutTemplateApi({ApiClient? client})
    : _client = client ?? ApiClient.configured();
  final ApiClient _client;

  /// Loads all pages for existing callers that need a full local snapshot.
  /// Each HTTP response remains bounded to [defaultPageSize] rows.
  Future<List<LocalWorkoutPlan>> list() async {
    final revision = AuthSession.instance.revision;
    final items = <LocalWorkoutPlan>[];
    final seenCursors = <String>{};
    String? cursor;
    do {
      final page = await listPage(cursor: cursor);
      if (AuthSession.instance.revision != revision) {
        throw const ApiException('Account changed', code: 'account_changed');
      }
      items.addAll(page.items);
      cursor = page.nextCursor;
      if (cursor != null && !seenCursors.add(cursor)) {
        throw const FormatException('Repeated workout template cursor');
      }
    } while (cursor != null);
    return items;
  }

  static const defaultPageSize = 20;

  Future<WorkoutTemplatePage> listPage({
    String? cursor,
    int pageSize = defaultPageSize,
  }) async {
    if (pageSize < 1 || pageSize > defaultPageSize) {
      throw RangeError.range(pageSize, 1, defaultPageSize, 'pageSize');
    }
    final token = _token;
    final data = await _client.request(
      'GET',
      ApiEndpoints.workoutTemplates,
      expectedAccessToken: token,
      queryParameters: {
        'pageSize': '$pageSize',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final rows = data['items'];
    final returnedPageSize = data['pageSize'];
    final nextCursor = data['nextCursor'];
    if (rows is! List ||
        returnedPageSize is! int ||
        (nextCursor != null && nextCursor is! String)) {
      throw const FormatException('Invalid workout templates page');
    }
    final plans = <LocalWorkoutPlan>[];
    for (final row in rows) {
      final parsed = await LocalWorkoutPlan.fromJson(
        row,
        origin: WorkoutPlanOrigin.remote,
      );
      if (parsed == null) {
        throw const FormatException('Invalid workout template');
      }
      plans.add(parsed);
    }
    return WorkoutTemplatePage(
      items: plans,
      pageSize: returnedPageSize,
      nextCursor: nextCursor as String?,
    );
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
    // 服务端已接管这行数据，后续保存必须走 PUT 而不是再 POST 一次。
    return plan.copy(id: id, origin: WorkoutPlanOrigin.remote);
  }
}
