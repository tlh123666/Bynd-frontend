import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/local_timezone.dart';

/// 按账号保存真实会话快照；未知的设备指标不会填入模拟值。
class LocalActivitySessionStore {
  LocalActivitySessionStore(String? userId)
    : _identity = base64Url.encode(
        utf8.encode(userId == null ? 'guest:' : 'user:$userId'),
      ),
      _key =
          'activity.sessions.v1.${base64Url.encode(utf8.encode(userId == null ? 'guest:' : 'user:$userId'))}';
  final String _identity;
  final String _key;
  static Future<void>? _writes;
  static Future<void>? _activeWrites;

  String get _activeKey => 'activity.active-session.v1.$_identity';

  /// 返回账号内的记录；损坏的数据必须显式报错，不能被静默覆盖。
  Future<List<Map<String, dynamic>>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List ||
        decoded.any((row) => row is! Map<String, dynamic>)) {
      throw const FormatException('Invalid session list');
    }
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> save(Map<String, Object?> session) async {
    final normalized = _normalizeFinishedSession(session);
    final serialized = jsonEncode(normalized);
    final saved = (jsonDecode(serialized) as Map).cast<String, dynamic>();
    await _mutate((rows) => rows.insert(0, saved));
    return saved;
  }

  Map<String, Object?> _normalizeFinishedSession(Map<String, Object?> session) {
    final normalized = Map<String, Object?>.from(session);
    final id = normalized['sessionId'] is String
        ? normalized['sessionId'] as String
        : _newRequestId();
    normalized['sessionId'] = id;
    normalized['clientRequestId'] = id;
    normalized['schemaVersion'] = 2;
    normalized['timezone'] ??= localIanaTimezone(
      DateTime.tryParse('${normalized['startedAt'] ?? ''}'),
    );
    normalized['syncStatus'] ??= 'pending';
    normalized['syncAttempts'] ??= 0;
    normalized['syncUpdatedAt'] ??= DateTime.now().toUtc().toIso8601String();
    if (normalized['segments'] is! List) {
      final startedAt = normalized['startedAt'];
      final endedAt = normalized['endedAt'];
      if (startedAt is String && endedAt is String) {
        normalized['segments'] = [
          {
            'index': 0,
            'startAt': startedAt,
            'endAt': endedAt,
            'startReason': 'start',
            'endReason': 'finish',
          },
        ];
      }
    }
    return normalized;
  }

  String _newRequestId() {
    final random = Random.secure();
    return List<int>.generate(
      16,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<Map<String, dynamic>?> loadActive() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activeKey);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid active session');
    }
    return decoded;
  }

  Future<void> saveActive(Map<String, Object?> session) {
    final serialized = jsonEncode(session);
    return _mutateActive((prefs) async {
      if (!await prefs.setString(_activeKey, serialized)) {
        throw StateError('Unable to save active session');
      }
    });
  }

  Future<void> clearActive() => _mutateActive((prefs) async {
    await prefs.remove(_activeKey);
  });

  Future<void> _mutateActive(
    Future<void> Function(SharedPreferences prefs) change,
  ) {
    final result = Completer<void>();
    final finished = Completer<void>();
    final previous = _activeWrites;
    _activeWrites = finished.future;
    Future<void> write() async {
      try {
        await change(await SharedPreferences.getInstance());
        if (identical(_activeWrites, finished.future)) _activeWrites = null;
        finished.complete();
        result.complete();
      } catch (error, stack) {
        if (identical(_activeWrites, finished.future)) _activeWrites = null;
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

  /// 旧记录没有稳定标识时使用完整快照匹配；重复或已变化的记录拒绝写入。
  Future<void> update(
    Map<String, dynamic> original,
    Map<String, Object?> next,
  ) {
    final before = jsonEncode(original);
    final after = jsonEncode(next);
    return _mutate(
      (rows) => rows[_findUnique(rows, before)] = jsonDecode(after),
    );
  }

  // The history detail comes from the API even when this device uploaded it.
  Future<void> removeUploadedCopy(String remoteId) => _mutate(
    (rows) => rows.removeWhere(
      (row) =>
          row['syncStatus'] == 'uploaded' && row['remoteWorkoutId'] == remoteId,
    ),
  );

  /// Synced snapshots are offline fallbacks, not extra rows for a successful page.
  static bool showLocal(
    Map<String, dynamic> row, {
    required bool remoteAvailable,
  }) {
    final id = row['remoteWorkoutId'];
    return !remoteAvailable ||
        row['syncStatus'] != 'uploaded' ||
        id is! String ||
        id.isEmpty;
  }

  Future<void> delete(Map<String, dynamic> original) {
    final before = jsonEncode(original);
    return _mutate((rows) => rows.removeAt(_findUnique(rows, before)));
  }

  int _findUnique(List<dynamic> rows, String snapshot) {
    final matches = <int>[
      for (var i = 0; i < rows.length; i++)
        if (jsonEncode(rows[i]) == snapshot) i,
    ];
    if (matches.length != 1) {
      throw StateError('Session changed or is ambiguous');
    }
    return matches.single;
  }

  Future<void> _mutate(void Function(List<dynamic>) change) {
    final result = Completer<void>();
    final finished = Completer<void>();
    final previous = _writes;
    _writes = finished.future;
    Future<void> write() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_key);
        final existing = raw == null ? <dynamic>[] : jsonDecode(raw);
        if (existing is! List ||
            existing.any((row) => row is! Map<String, dynamic>)) {
          throw const FormatException('Invalid session list');
        }
        change(existing);
        if (!await prefs.setString(_key, jsonEncode(existing))) {
          throw StateError('Unable to save session');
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
