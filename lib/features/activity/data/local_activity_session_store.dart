import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// 按账号保存真实会话快照；未知的设备指标不会填入模拟值。
class LocalActivitySessionStore {
  LocalActivitySessionStore(String? userId)
    : _key =
          'activity.sessions.v1.${base64Url.encode(utf8.encode(userId == null ? 'guest:' : 'user:$userId'))}';
  final String _key;
  static Future<void>? _writes;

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

  Future<void> save(Map<String, Object?> session) {
    final serialized = jsonEncode(session);
    return _mutate((rows) => rows.insert(0, jsonDecode(serialized)));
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
