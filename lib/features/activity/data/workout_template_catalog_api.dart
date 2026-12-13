import 'package:flutter/foundation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import 'local_workout_store.dart';

class WorkoutTemplateCatalogPage {
  const WorkoutTemplateCatalogPage({
    required this.items,
    required this.total,
    required this.pageSize,
    required this.nextCursor,
  });

  final List<LocalWorkoutPlan> items;
  final int total;
  final int pageSize;
  final String? nextCursor;
}

/// Read-only shared examples; user-owned templates use WorkoutTemplateApi.
///
/// The endpoint, not the id format, is what makes an item a catalog example:
/// every row is returned as [WorkoutPlanOrigin.catalog]. Ids stay opaque — they
/// only have to be stable and non-empty — so the catalog can rename them
/// without the client misreading a shared example as one of the user's own
/// templates.
class WorkoutTemplateCatalogApi {
  WorkoutTemplateCatalogApi({ApiClient? client})
    : _client = client ?? ApiClient.configured();
  @visibleForTesting
  static Future<Map<String, dynamic>> Function({
    String? cursor,
    required int pageSize,
    required String locale,
  })?
  testLoader;

  final ApiClient _client;

  /// Defaults to the server's own default page (12): the shared catalog is a
  /// fixed seed, and pulling it in one response keeps a "load more" button off
  /// a screen the design never gave one. Cursor paging still works for callers
  /// that ask for a smaller page.
  Future<WorkoutTemplateCatalogPage> list({
    String? cursor,
    int pageSize = 12,
    String locale = 'pt-BR',
  }) async {
    final loader = testLoader;
    final data = loader == null
        ? await _client.request(
            'GET',
            ApiEndpoints.workoutTemplateCatalog,
            requiresAuth: false,
            queryParameters: {
              'pageSize': '$pageSize',
              if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
            },
          )
        : await loader(cursor: cursor, pageSize: pageSize, locale: locale);
    final rows = data['items'];
    final total = data['total'];
    final returnedPageSize = data['pageSize'];
    final nextCursor = data['nextCursor'];
    if (rows is! List ||
        total is! int ||
        returnedPageSize is! int ||
        (nextCursor != null && nextCursor is! String)) {
      throw const FormatException('Invalid workout template catalog');
    }
    final plans = <LocalWorkoutPlan>[];
    for (final row in rows) {
      if (row is! Map) {
        throw const FormatException('Invalid workout template catalog item');
      }
      final value = Map<String, dynamic>.from(row);
      final translations = value['translations'];
      if (translations is Map) {
        final names = Map<String, dynamic>.from(translations);
        final normalizedLocale = locale.replaceAll('_', '-');
        final language = normalizedLocale.split('-').first.toLowerCase();
        final localizedName =
            names[normalizedLocale] ?? names[language] ?? value['name'];
        if (localizedName is String && localizedName.isNotEmpty) {
          value['name'] = localizedName;
        }
      }
      // 只要求 id 是稳定的非空字符串：示例一旦被编辑或隐藏，本地副本和
      // 隐藏记录都按这个 id 对齐，缺失或每次变化都会把用户的操作丢掉。
      final id = value['id'];
      if (id is! String || id.isEmpty) {
        throw const FormatException('Invalid workout template catalog item');
      }
      final plan = await LocalWorkoutPlan.fromJson(
        value,
        origin: WorkoutPlanOrigin.catalog,
      );
      if (plan == null) {
        throw const FormatException('Invalid workout template catalog item');
      }
      plans.add(plan);
    }
    return WorkoutTemplateCatalogPage(
      items: plans,
      total: total,
      pageSize: returnedPageSize,
      nextCursor: nextCursor as String?,
    );
  }
}
