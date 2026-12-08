import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../domain/models/activity_type.dart';
import '../domain/services/activity_training_scope.dart';

const _activityDirectoryResponseTimeout = Duration(seconds: 10);

/// Loads the server-owned activity directory without local data or a bundled
/// fallback, so the picker cannot silently show stale hardcoded options.
class ActivityTypeDirectoryService {
  ActivityTypeDirectoryService({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  static const _cacheKeyPrefix = 'activity.activity_type_directory.v1';
  static final Map<String, Future<ActivityTypeDirectoryData>> _inFlight = {};

  @visibleForTesting
  static Future<ActivityTypeDirectoryData> Function({required String locale})?
  testLoader;

  final ApiClient _client;

  Future<ActivityTypeDirectoryData> load({required String locale}) async {
    final override = testLoader;
    if (override != null) return override(locale: locale);
    final keyLocale = _localeKey(locale);
    final pending = _inFlight[keyLocale];
    if (pending != null) return pending;

    final request = _load(locale);
    _inFlight[keyLocale] = request;
    try {
      return await request;
    } finally {
      if (identical(_inFlight[keyLocale], request)) {
        _inFlight.remove(keyLocale);
      }
    }
  }

  Future<ActivityTypeDirectoryData> _load(String locale) async {
    await _clearLegacyCaches();
    final data = await _client.request(
      'GET',
      ApiEndpoints.workoutActivities,
      queryParameters: {'locale': locale},
      responseTimeout: _activityDirectoryResponseTimeout,
    );
    final directory = ActivityTypeDirectoryData.fromJson(data);
    if (directory.types.isEmpty) {
      throw const FormatException('Activity directory is empty');
    }
    // The server catalog is operator-editable. Publish its isTraining flags
    // so every statistics surface follows the same source of truth.
    ActivityTrainingScope.applyDirectory(directory.types);
    return directory;
  }

  Future<void> _clearLegacyCaches() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      for (final key in preferences.getKeys()) {
        if (key.startsWith(_cacheKeyPrefix)) await preferences.remove(key);
      }
    } catch (_) {
      // Preference cleanup must not hide a successful server request.
    }
  }

  static String _localeKey(String locale) {
    final language = locale.trim().split(RegExp('[-_]')).first.toLowerCase();
    return language.isEmpty ? 'en' : language;
  }
}

class ActivityTypeDirectoryData {
  const ActivityTypeDirectoryData({
    required this.locale,
    required this.version,
    required this.categories,
  });

  final String locale;
  final int version;
  final List<ActivityTypeDirectoryCategory> categories;

  List<ActivityType> get types => List<ActivityType>.unmodifiable(
    categories.expand((category) => category.items),
  );

  ActivityType? findById(String id) {
    for (final category in categories) {
      for (final type in category.items) {
        if (type.id == id) return type;
      }
    }
    return null;
  }

  factory ActivityTypeDirectoryData.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'];
    if (rawCategories is! List) {
      throw const FormatException('Invalid activity directory categories');
    }
    final categories = <ActivityTypeDirectoryCategory>[];
    for (final rawCategory in rawCategories) {
      if (rawCategory is! Map) continue;
      final categoryJson = Map<String, dynamic>.from(rawCategory);
      final rawItems = categoryJson['items'];
      if (rawItems is! List) continue;
      final categoryCode = categoryJson['categoryCode'];
      final category = _activityCategory(categoryCode);
      final items = rawItems
          .whereType<Map>()
          .map(
            (item) => _activityType(
              Map<String, dynamic>.from(item),
              categoryFallback: category,
            ),
          )
          .toList(growable: false);
      if (items.isNotEmpty) {
        categories.add(
          ActivityTypeDirectoryCategory(category: category, items: items),
        );
      }
    }
    return ActivityTypeDirectoryData(
      locale: json['locale'] is String ? json['locale'] as String : 'en',
      version: json['version'] is num ? (json['version'] as num).toInt() : 0,
      categories: List.unmodifiable(categories),
    );
  }
}

class ActivityTypeDirectoryCategory {
  const ActivityTypeDirectoryCategory({
    required this.category,
    required this.items,
  });

  final ActivityCategory category;
  final List<ActivityType> items;
}

ActivityType _activityType(
  Map<String, dynamic> json, {
  required ActivityCategory categoryFallback,
}) {
  final id = json['activityId'];
  if (id is! String || id.trim().isEmpty) {
    throw const FormatException('Activity directory item has no activityId');
  }
  final name = _optionalString(json['name']);
  if (name == null) {
    throw const FormatException('Activity directory item has no name');
  }
  final category = _activityCategory(
    json['categoryCode'],
    fallback: categoryFallback,
  );
  final livePageFamily = _livePageFamily(json['livePageFamily']);
  final rawAliases = json['searchAliases'];
  final rawMetrics = json['supportedMetrics'];
  final rawTraining = json['isTraining'];
  final rawMet = json['defaultMet'];

  return ActivityType(
    id: id,
    category: category,
    livePageFamily: livePageFamily,
    hasRouteToggle: json['gpsMode'] == 'optional',
    usesStrengthSets: json['usesStrengthSets'] == true,
    displayName: name,
    description: _optionalString(json['description']),
    iconKey: _optionalString(json['iconKey']),
    searchAliases: rawAliases is List
        ? List.unmodifiable(rawAliases.whereType<String>())
        : const [],
    gpsMode: _optionalString(json['gpsMode']),
    primaryMetric: _optionalString(json['primaryMetric']),
    speedDisplay: _optionalString(json['speedDisplay']),
    supportedMetrics: rawMetrics is List
        ? List.unmodifiable(rawMetrics.whereType<String>())
        : const [],
    colorKey: _optionalString(json['colorKey']),
    defaultMet: rawMet is num ? rawMet.toDouble() : null,
    isTrainingOverride: rawTraining is bool ? rawTraining : null,
  );
}

ActivityCategory _activityCategory(
  Object? value, {
  ActivityCategory fallback = ActivityCategory.other,
}) {
  if (value is! String) return fallback;
  for (final category in ActivityCategory.values) {
    if (category.name == value) return category;
  }
  return fallback;
}

ActivityLivePageFamily _livePageFamily(Object? value) {
  if (value is String) {
    for (final family in ActivityLivePageFamily.values) {
      if (family.name == value) return family;
    }
  }
  return ActivityLivePageFamily.overview;
}

String? _optionalString(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}
