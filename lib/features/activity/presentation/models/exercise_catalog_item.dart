import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';

/// Exercise metadata returned by the server exercise catalog.
class ExerciseCatalogItem {
  static const _cacheKey = 'activity.exercise_catalog.cache.v1';
  static const _apiCacheLifetime = Duration(minutes: 15);
  static const _failedRequestRetryDelay = Duration(seconds: 30);
  const ExerciseCatalogItem({
    required this.id,
    required this.name,
    this.iconKey = '',
    this.iconUrl = '',
    required this.muscles,
    required this.equipment,
    required this.group,
    required this.tip,
    required this.level,
    required this.unit,
    required this.bodyweight,
  });
  final String id, name, iconKey, iconUrl, equipment, group, tip, level, unit;
  final bool bodyweight;
  final List<String> muscles;

  /// In-memory copy of the most recent API catalog response.
  static Future<List<ExerciseCatalogItem>>? _loading;
  static List<ExerciseCatalogItem>? _loadedItems;
  static String? _loadedToken;
  static DateTime? _loadedAt;
  static DateTime? _retryAfter;
  static bool _loadedFromApi = false;

  /// Optional in-memory fixture hook for tests. Production always uses the API
  /// or a previously persisted API response.
  @visibleForTesting
  static List<ExerciseCatalogItem>? testItems;

  @visibleForTesting
  static void resetForTesting() {
    testItems = null;
    _loading = null;
    _loadedItems = null;
    _loadedToken = null;
    _loadedAt = null;
    _retryAfter = null;
    _loadedFromApi = false;
  }

  static Future<ExerciseCatalogPage> loadPage({
    String? cursor,
    String? group,
    String query = '',
    int pageSize = 24,
  }) async {
    final boundedPageSize = pageSize.clamp(1, 50);
    final token = AuthSession.instance.accessToken;
    final fixture = testItems;
    if (fixture != null) {
      return _loadLocalPage(
        sourceItems: fixture,
        cursor: cursor,
        group: group,
        query: query,
        pageSize: boundedPageSize,
      );
    }
    _resetForToken(token);
    if (token == null || token.isEmpty) {
      final cached = await _loadCachedCatalog();
      return _loadLocalPage(
        sourceItems: cached,
        cursor: cursor,
        group: group,
        query: query,
        pageSize: boundedPageSize,
      );
    }
    try {
      final data = await ApiClient.configured().request(
        'GET',
        ApiEndpoints.exerciseCatalog,
        queryParameters: {
          'pageSize': '$boundedPageSize',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
          if (group != null && group.isNotEmpty) 'group': group,
          if (query.trim().isNotEmpty) 'q': query.trim(),
        },
        responseTimeout: const Duration(seconds: 3),
      );
      final rows = data['items'];
      if (rows is! List) throw const FormatException('Invalid exercise page');
      return ExerciseCatalogPage(
        items: rows.isEmpty ? const [] : _parseRows(rows),
        groups: (data['groups'] as List? ?? const []).cast<String>(),
        total: data['total'] is num
            ? (data['total'] as num).toInt()
            : rows.length,
        nextCursor: data['nextCursor'] as String?,
      );
    } catch (_) {
      final cached = await _loadCachedCatalog();
      return _loadLocalPage(
        sourceItems: cached,
        cursor: cursor,
        group: group,
        query: query,
        pageSize: boundedPageSize,
      );
    }
  }

  static Future<ExerciseCatalogPage> _loadLocalPage({
    List<ExerciseCatalogItem>? sourceItems,
    String? cursor,
    String? group,
    required String query,
    required int pageSize,
  }) async {
    final items = sourceItems ?? _loadedItems ?? await _loadCachedCatalog();
    final needle = _normalize(query);
    final filtered = items
        .where((item) {
          final groupMatches =
              group == null || group.isEmpty || item.group == group;
          final queryMatches =
              needle.isEmpty ||
              _normalize(
                '${item.name} ${item.equipment} ${item.muscles.join(' ')}',
              ).contains(needle);
          return groupMatches && queryMatches;
        })
        .toList(growable: false);
    final offset = cursor != null && cursor.startsWith('local:')
        ? int.tryParse(cursor.substring(6)) ?? 0
        : 0;
    final start = offset.clamp(0, filtered.length);
    final end = (start + pageSize).clamp(0, filtered.length);
    return ExerciseCatalogPage(
      items: filtered.sublist(start, end),
      groups: items.map((item) => item.group).toSet().toList(),
      total: filtered.length,
      nextCursor: end < filtered.length ? 'local:$end' : null,
    );
  }

  static String _normalize(String input) => input
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éêë]'), 'e')
      .replaceAll(RegExp('[íï]'), 'i')
      .replaceAll(RegExp('[óôõö]'), 'o')
      .replaceAll(RegExp('[úü]'), 'u')
      .replaceAll('ç', 'c')
      .trim();

  static Future<Map<String, dynamic>> _requestApiPage({
    String? cursor,
    required int pageSize,
  }) => ApiClient.configured().request(
    'GET',
    ApiEndpoints.exerciseCatalog,
    queryParameters: {
      'pageSize': '$pageSize',
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    },
    responseTimeout: const Duration(seconds: 3),
  );

  static Future<List<ExerciseCatalogItem>> _loadCachedCatalog() async {
    final memoryCache = _loadedItems;
    if (memoryCache != null) return memoryCache;
    final cached = (await SharedPreferences.getInstance()).getString(_cacheKey);
    if (cached == null) throw StateError('Exercise catalog unavailable');
    final rows = jsonDecode(cached);
    if (rows is! List || rows.isEmpty) {
      throw const FormatException('Invalid cached exercise catalog');
    }
    return _parseRows(rows);
  }

  factory ExerciseCatalogItem.fromJson(Map<String, dynamic> json) =>
      ExerciseCatalogItem(
        id: json['id'] as String,
        name: json['name'] as String,
        iconKey: (json['iconKey'] as String?) ?? (json['id'] as String),
        iconUrl: (json['iconUrl'] as String?) ?? '',
        muscles: (json['muscles'] as List).cast<String>(),
        equipment: json['equipment'] as String,
        group: json['group'] as String,
        tip: json['tip'] as String,
        level: json['level'] as String,
        unit: json['unit'] as String,
        bodyweight: json['bodyweight'] as bool,
      );

  static Future<List<ExerciseCatalogItem>> load() {
    final token = AuthSession.instance.accessToken;
    final fixture = testItems;
    if (fixture != null) return Future.value(fixture);
    _resetForToken(token);
    final cached = _loadedItems;
    final now = DateTime.now();
    if (cached != null) {
      // The catalog requires authentication. Keep the offline list while
      // signed out and refresh as soon as the access token changes.
      if (token == null || token.isEmpty) {
        return Future<List<ExerciseCatalogItem>>.value(cached);
      }
      final age = now.difference(
        _loadedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      );
      if (_loadedFromApi && age < _apiCacheLifetime) {
        return Future<List<ExerciseCatalogItem>>.value(cached);
      }
      if (!_loadedFromApi &&
          _retryAfter != null &&
          now.isBefore(_retryAfter!)) {
        return Future<List<ExerciseCatalogItem>>.value(cached);
      }
    }
    if (token == null || token.isEmpty) {
      return _loadCachedCatalog().then((items) {
        _loadedItems = items;
        _loadedAt = DateTime.now();
        _loadedFromApi = false;
        return items;
      });
    }

    final pending = _loading;
    if (pending != null) return pending;

    final requestedToken = token;
    final request = _loadFromApi();
    final tracked = request.then((result) {
      if (_loadedToken == requestedToken) {
        _loadedItems = result.items;
        _loadedAt = DateTime.now();
        _loadedFromApi = result.fromApi;
        _retryAfter = result.fromApi
            ? null
            : _loadedAt!.add(_failedRequestRetryDelay);
      }
      return result.items;
    });
    _loading = tracked;
    return tracked.whenComplete(() {
      if (identical(_loading, tracked)) _loading = null;
    });
  }

  static Future<_ExerciseCatalogLoadResult> _loadFromApi() async {
    try {
      final rows = <dynamic>[];
      String? cursor;
      do {
        final data = await _requestApiPage(cursor: cursor, pageSize: 50);
        final pageRows = data['items'];
        if (pageRows is! List) throw const FormatException();
        rows.addAll(pageRows);
        cursor = data['nextCursor'] as String?;
        if (rows.length > 5000) {
          throw const FormatException('Catalog too large');
        }
      } while (cursor != null && cursor.isNotEmpty);
      if (rows.isEmpty) throw const FormatException();
      final items = _parseRows(rows);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(rows));
      } catch (_) {
        // A cache write failure does not invalidate the live API response.
      }
      return _ExerciseCatalogLoadResult(items, fromApi: true);
    } catch (_) {
      return _ExerciseCatalogLoadResult(await _loadCachedCatalog());
    }
  }

  static void _resetForToken(String? token) {
    if (_loadedToken == token) return;
    _loadedToken = token;
    _loading = null;
    _loadedItems = null;
    _loadedAt = null;
    _retryAfter = null;
    _loadedFromApi = false;
  }

  static List<ExerciseCatalogItem> _parseRows(List<dynamic> rows) {
    final items = rows
        .whereType<Map>()
        .map(
          (row) => ExerciseCatalogItem.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList(growable: false);
    if (items.isEmpty) {
      throw const FormatException('Exercise catalog is empty');
    }
    final ids = <String>{};
    for (final item in items) {
      if (item.id.trim().isEmpty || !ids.add(item.id)) {
        throw const FormatException(
          'Exercise catalog contains an empty or duplicate ID',
        );
      }
    }
    return items;
  }
}

class _ExerciseCatalogLoadResult {
  const _ExerciseCatalogLoadResult(this.items, {this.fromApi = false});

  final List<ExerciseCatalogItem> items;
  final bool fromApi;
}

class ExerciseCatalogPage {
  const ExerciseCatalogPage({
    required this.items,
    required this.groups,
    required this.total,
    required this.nextCursor,
  });

  final List<ExerciseCatalogItem> items;
  final List<String> groups;
  final int total;
  final String? nextCursor;
}
