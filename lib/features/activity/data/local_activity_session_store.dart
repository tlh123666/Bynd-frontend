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
        existing.insert(0, jsonDecode(serialized));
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
