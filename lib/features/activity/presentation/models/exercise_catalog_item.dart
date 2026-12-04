import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';

/// 原型目录的静态动作资料，不包含用户训练或设备数据。
/// 来源：bynd-app/src/exercicios.js；原型注明肌肉数据源为 Unlicense。
class ExerciseCatalogItem {
  static const _cacheKey = 'activity.exercise_catalog.cache.v1';
  const ExerciseCatalogItem({
    required this.id,
    required this.name,
    required this.muscles,
    required this.equipment,
    required this.group,
    required this.tip,
    required this.level,
    required this.unit,
    required this.bodyweight,
  });
  final String id, name, equipment, group, tip, level, unit;
  final bool bodyweight;
  final List<String> muscles;

  /// 编译时包含目录，避免开发服务器或离线缓存遗漏新资源导致加载失败。
  static Future<List<ExerciseCatalogItem>>? _loading;
  static List<ExerciseCatalogItem>? _loadedItems;
  static String? _loadedToken;

  factory ExerciseCatalogItem.fromJson(Map<String, dynamic> json) =>
      ExerciseCatalogItem(
        id: json['id'] as String,
        name: json['name'] as String,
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
    if (_loadedToken != token) {
      _loadedToken = token;
      _loading = null;
      _loadedItems = null;
    }
    final cached = _loadedItems;
    if (cached != null) return Future<List<ExerciseCatalogItem>>.value(cached);
    return _loading ??= _loadFromApi().then((items) {
      _loadedItems = items;
      return items;
    });
  }

  static Future<List<ExerciseCatalogItem>> _loadFromApi() async {
    try {
      final data = await ApiClient.configured().request(
        'GET',
        ApiEndpoints.exerciseCatalog,
        // Activity sheets must fall back to the local catalog promptly when
        // the catalog service is unreachable; a global 15s connect timeout
        // leaves the exercise picker and strength entry appearing stuck.
        responseTimeout: const Duration(seconds: 3),
      );
      final rows = data['items'];
      if (rows is! List || rows.isEmpty) throw const FormatException();
      final items = _parseRows(rows);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(rows));
      } catch (_) {
        // A cache write failure does not invalidate the live API response.
      }
      return items;
    } catch (_) {
      String? cached;
      try {
        cached = (await SharedPreferences.getInstance()).getString(_cacheKey);
      } catch (_) {
        // Use the bundled seed when local preferences are unavailable.
      }
      if (cached != null) {
        try {
          final rows = jsonDecode(cached);
          if (rows is List && rows.isNotEmpty) return _parseRows(rows);
        } catch (_) {
          // Fall through to the bundled seed if the local cache is damaged.
        }
      }
      final decoded = jsonDecode(
        await rootBundle.loadString('assets/data/exercise_catalog.json'),
      );
      if (decoded is! List) {
        throw const FormatException('Invalid exercise catalog');
      }
      return _parseRows(decoded);
    }
  }

  static List<ExerciseCatalogItem> _parseRows(List<dynamic> rows) => rows
      .whereType<Map>()
      .map(
        (row) => ExerciseCatalogItem.fromJson(Map<String, dynamic>.from(row)),
      )
      .toList(growable: false);
}
