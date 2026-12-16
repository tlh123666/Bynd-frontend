import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../domain/models/activity_type.dart';
import '../domain/services/activity_training_scope.dart';

const _activityDirectoryResponseTimeout = Duration(seconds: 10);

/// Loads the server-owned activity directory and keeps the last good snapshot.
///
/// The network payload is the source of names, icons, grouping and
/// `isTraining`. A persisted copy of the last successful response is used
/// when offline; there is no bundled activity catalog fallback.
class ActivityTypeDirectoryService {
  ActivityTypeDirectoryService({ApiClient? client})
    : _client = client ?? ApiClient.configured();

  static const _cacheKeyPrefix = 'activity.activity_type_directory.v1';
  static final Map<String, Future<ActivityTypeDirectoryData>> _inFlight = {};

  @visibleForTesting
  static Future<ActivityTypeDirectoryData> Function({required String locale})?
  testLoader;

  @visibleForTesting
  static Future<int?> Function({required String locale})? testVersionLoader;

  final ApiClient _client;

  Future<ActivityTypeDirectoryData> load({required String locale}) async {
    final data = await _fetch(locale);
    ActivityDirectoryStore.instance.applySnapshot(data);
    return data;
  }

  Future<ActivityTypeDirectoryData> _fetch(String locale) async {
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

  /// 读取服务端目录版本；拿不到时返回 null（调用方按「未知」处理，不重拉）。
  ///
  /// 这个请求刻意不重试：它只是缓存校验，失败时继续用本地快照即可，
  /// 为一次比对重试三次会拖慢首屏。
  Future<int?> loadVersion({required String locale}) async {
    final override = testVersionLoader;
    if (override != null) return override(locale: locale);
    // 目录本身被测试桩替换时，服务端版本没有意义。
    if (testLoader != null) return null;
    try {
      final data = await _client.request(
        'GET',
        ApiEndpoints.workoutActivitiesVersion,
        queryParameters: {'locale': locale},
        responseTimeout: _activityDirectoryResponseTimeout,
      );
      final version = data['version'];
      return version is num ? version.toInt() : null;
    } on ApiException catch (error) {
      if (error.code == 'authentication_required' ||
          error.code == 'account_changed') {
        rethrow;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<ActivityTypeDirectoryData> _load(String locale) async {
    await _clearLegacyCaches();
    final data = await _requestWithRetry(locale);
    final directory = ActivityTypeDirectoryData.fromJson(data);
    if (directory.types.isEmpty) {
      throw const FormatException('Activity directory is empty');
    }
    unawaited(
      ActivityDirectoryStore.instance.rememberRaw(_localeKey(locale), data),
    );
    return directory;
  }

  /// Retries transient transport failures so a single dropped request does not
  /// leave the app on a stale or empty directory. Authentication and client
  /// errors are final: retrying them would only delay the error message.
  Future<Map<String, dynamic>> _requestWithRetry(String locale) async {
    const attempts = 3;
    Object? lastError;
    for (var attempt = 0; attempt < attempts; attempt++) {
      try {
        return await _client.request(
          'GET',
          ApiEndpoints.workoutActivities,
          queryParameters: {'locale': locale},
          responseTimeout: _activityDirectoryResponseTimeout,
        );
      } catch (error) {
        lastError = error;
        final status = error is ApiException ? error.statusCode : null;
        final retryable =
            error is! ApiException ||
            (error.code != 'authentication_required' &&
                error.code != 'account_changed' &&
                (status == null || status >= 500 || status == 429));
        if (!retryable || attempt == attempts - 1) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 300 * (attempt + 1)));
      }
    }
    throw lastError!;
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
    matchStructure: _matchStructure(json['matchStructure']),
    hasRouteToggle: json['gpsMode'] == 'optional',
    usesStrengthSets: json['usesStrengthSets'] == true,
    workoutPickerOverride: json['showWorkoutPicker'] as bool?,
    launchMode: _launchMode(json['launchMode']),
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

ActivityLaunchMode _launchMode(Object? value) {
  if (value is String) {
    for (final mode in ActivityLaunchMode.values) {
      if (mode.name == value) return mode;
    }
  }
  // 未知/缺省值收敛到通用准备页：呼吸页需要独立的计时资源，猜错代价更高。
  return ActivityLaunchMode.preparation;
}

ActivityLivePageFamily _livePageFamily(Object? value) {
  if (value is String) {
    for (final family in ActivityLivePageFamily.values) {
      if (family.name == value) return family;
    }
  }
  return ActivityLivePageFamily.overview;
}

ActivityMatchStructure _matchStructure(Object? value) {
  if (value is! Map) return const ActivityMatchStructure.continuous();
  final format = value['format'];
  if (format == 'rounds') return const ActivityMatchStructure.rounds();
  if (format != 'periods') return const ActivityMatchStructure.continuous();

  final count = value['segmentCount'];
  final unit = value['segmentUnit'];
  if (count is! num || count < 2 || unit is! String) {
    return const ActivityMatchStructure.continuous();
  }
  ActivityMatchSegmentUnit? segmentUnit;
  for (final candidate in ActivityMatchSegmentUnit.values) {
    if (candidate.name == unit) {
      segmentUnit = candidate;
      break;
    }
  }
  if (segmentUnit == null) return const ActivityMatchStructure.continuous();
  return ActivityMatchStructure.periods(
    segmentCount: count.toInt(),
    segmentUnit: segmentUnit,
  );
}

String? _optionalString(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}

/// App-wide snapshot of the server activity directory.
///
/// Every surface that renders or classifies an activity resolves it here first,
/// so operator renames, new activities and `isTraining` changes reach the home
/// counters, history rows and report labels without opening the picker. The
/// last successful payload is persisted (with its timestamp) so a cold start
/// still has a directory and a failed refresh can keep serving the previous one.
class ActivityDirectoryStore {
  ActivityDirectoryStore._();

  static final ActivityDirectoryStore instance = ActivityDirectoryStore._();

  static const _snapshotKeyPrefix = 'activity.directory.snapshot.v2';

  /// A snapshot older than this is refreshed on next use.
  @visibleForTesting
  static Duration refreshAfter = const Duration(hours: 12);

  /// Snapshot older than this is still usable offline, but never treated as
  /// fresh.
  static const _hardExpiry = Duration(days: 30);

  /// 版本比对的最小间隔。目录变更不频繁，进首页就查一次版本已足够，
  /// 再密只是在消耗请求配额。
  @visibleForTesting
  static Duration versionCheckInterval = const Duration(minutes: 2);

  ActivityTypeDirectoryData? _snapshot;
  String? _locale;
  DateTime? _savedAt;
  DateTime? _versionCheckedAt;
  final _pending = <String, Future<ActivityTypeDirectoryData>>{};
  String? _requestedLanguage;
  Object? _lastError;

  ActivityTypeDirectoryData? get snapshot => _snapshot;
  List<ActivityType> get types => _snapshot?.types ?? const <ActivityType>[];
  bool get isReady => _snapshot != null;
  int get version => _snapshot?.version ?? 0;
  Object? get lastError => _lastError;

  ActivityType? findById(String? id) {
    if (id == null || id.isEmpty) return null;
    return _flatIndex?[id];
  }

  Map<String, ActivityType>? _flatIndex;

  /// Publishes a freshly loaded snapshot and mirrors its `isTraining` flags to
  /// the statistics scope.
  void applySnapshot(ActivityTypeDirectoryData data, {DateTime? savedAt}) {
    _snapshot = data;
    _locale = _language(data.locale);
    _savedAt = savedAt ?? DateTime.now();
    _versionCheckedAt = savedAt == null ? _savedAt : null;
    _flatIndex = {for (final type in data.types) type.id: type};
    _lastError = null;
    ActivityTrainingScope.applyDirectory(data.types);
  }

  /// Persists the raw payload so the next cold start can render immediately.
  Future<void> rememberRaw(String locale, Map<String, dynamic> raw) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _snapshotKey(locale),
        jsonEncode({
          'savedAt': DateTime.now().toIso8601String(),
          'payload': raw,
        }),
      );
    } catch (_) {
      // Caching is an optimisation; a failed write must not fail the request.
    }
  }

  /// Reads the persisted snapshot for [locale] without hitting the network.
  Future<ActivityTypeDirectoryData?> cachedFor(String locale) async {
    final language = _language(locale);
    if (_snapshot != null && _locale == language) return _snapshot;
    final cached = await _readDisk(language);
    if (_locale == language) return _snapshot;
    if (cached == null) return null;
    if (_snapshot == null &&
        (_requestedLanguage == null || _requestedLanguage == language)) {
      applySnapshot(cached.data, savedAt: cached.savedAt);
    }
    return cached.data;
  }

  /// Background callers can continue with the last known directory offline.
  Future<ActivityTypeDirectoryData?> ensureLoaded({
    required String locale,
    bool force = false,
  }) async {
    try {
      return await loadChecked(locale: locale, force: force);
    } catch (_) {
      return cachedFor(locale);
    }
  }

  /// The picker handles authentication failures separately from offline data.
  Future<ActivityTypeDirectoryData> loadChecked({
    required String locale,
    bool force = false,
  }) async {
    final language = _language(locale);
    _requestedLanguage = language;
    final key = force ? '$language:force' : language;
    final request = _pending.putIfAbsent(key, () => _resolve(language, force));
    try {
      return await request;
    } catch (error) {
      if (_requestedLanguage == language) _lastError = error;
      rethrow;
    } finally {
      if (identical(_pending[key], request)) _pending.remove(key);
    }
  }

  Future<ActivityTypeDirectoryData> _resolve(
    String language,
    bool force,
  ) async {
    final service = ActivityTypeDirectoryService();
    if (!force && _locale != language) {
      final cached = await _readDisk(language);
      if (cached != null &&
          _requestedLanguage == language &&
          _locale != language) {
        applySnapshot(cached.data, savedAt: cached.savedAt);
      }
    }
    final current = _locale == language ? _snapshot : null;
    if (!force && current != null && !_isStale) {
      if (!_versionCheckDue) return current;
      final version = await service.loadVersion(locale: language);
      if (version == null || version == current.version) {
        if (identical(current, _snapshot)) {
          _versionCheckedAt = DateTime.now();
          _lastError = null;
        }
        return current;
      }
    }
    final data = await service._fetch(language);
    if (_requestedLanguage == language) applySnapshot(data);
    return data;
  }

  bool get _versionCheckDue {
    final checkedAt = _versionCheckedAt;
    if (checkedAt == null) return true;
    return DateTime.now().difference(checkedAt) >= versionCheckInterval;
  }

  bool get _isStale {
    final savedAt = _savedAt;
    if (savedAt == null) return true;
    return DateTime.now().difference(savedAt) >= refreshAfter;
  }

  Future<({ActivityTypeDirectoryData data, DateTime savedAt})?> _readDisk(
    String language,
  ) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_snapshotKey(language));
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final payload = decoded['payload'];
      final savedAt = DateTime.tryParse('${decoded['savedAt'] ?? ''}');
      if (payload is! Map || savedAt == null) return null;
      if (DateTime.now().difference(savedAt) > _hardExpiry) return null;
      final data = ActivityTypeDirectoryData.fromJson(
        Map<String, dynamic>.from(payload),
      );
      if (data.types.isEmpty || _language(data.locale) != language) return null;
      return (data: data, savedAt: savedAt);
    } catch (_) {
      // A corrupt cache must not block the network load.
      return null;
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _snapshot = null;
    _flatIndex = null;
    _locale = null;
    _savedAt = null;
    _versionCheckedAt = null;
    _pending.clear();
    _lastError = null;
    _requestedLanguage = null;
    refreshAfter = const Duration(hours: 12);
    versionCheckInterval = const Duration(minutes: 2);
  }

  static String _snapshotKey(String locale) =>
      '$_snapshotKeyPrefix.${_language(locale)}';

  static String _language(String locale) {
    final language = locale.trim().split(RegExp('[-_]')).first.toLowerCase();
    return language.isEmpty ? 'en' : language;
  }
}

/// Resolves an activity from the current or cached server snapshot.
ActivityType? resolveActivityType(String? id) {
  if (id == null || id.isEmpty) return null;
  return ActivityDirectoryStore.instance.findById(id);
}

/// Activities offered by pickers from the current server directory snapshot.
List<ActivityType> selectableActivityTypes() {
  return ActivityDirectoryStore.instance.types;
}
