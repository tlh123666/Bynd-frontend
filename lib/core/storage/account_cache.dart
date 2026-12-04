import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../auth/auth_session.dart';
import '../auth/auth_tokens.dart';
import '../config/app_config.dart';

/// Account- and backend-scoped encrypted cache. Never stores access tokens.
class AccountCache {
  AccountCache(
    this.namespace, {
    String? accountId,
    String? backend,
    FlutterSecureStorage? storage,
  }) : accountId = accountId ?? currentAccountId,
       backend = backend ?? AppConfig.current.apiBaseUrl.toString(),
       _storage = storage ?? const FlutterSecureStorage();
  final String namespace, backend;
  final String? accountId;
  final FlutterSecureStorage _storage;
  static final Map<String, Map<String, dynamic>> _memory = {};
  static final Map<String, Future<void>> _writes = {};
  static String? get currentAccountId {
    final token = AuthSession.instance.accessToken;
    return token == null ? null : AuthTokens.fromLegacyToken(token)?.userId;
  }

  String? get key => accountId == null
      ? null
      : 'bynd.cache.$namespace.${sha256.convert(utf8.encode('$backend|$accountId'))}';
  Map<String, dynamic>? get peek => key == null ? null : _memory[key];
  Future<Map<String, dynamic>?> read() async {
    if (key == null) return null;
    if (peek != null) return peek;
    try {
      final raw = await _storage.read(key: key!);
      if (raw == null) return null;
      final value = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      _memory[key!] = value;
      return value;
    } catch (_) {
      return null;
    }
  }

  Future<void> merge(Map<String, dynamic> values) async {
    final cacheKey = key;
    if (cacheKey == null) return;
    final value = {...?peek, ...values};
    if (namespace == 'health.reads.v1') {
      while (value.length > 180) { value.remove(value.keys.first); }
    }
    _memory[cacheKey] = value;
    final previous = _writes[cacheKey] ?? Future<void>.value();
    final write = previous.then((_) async {
      try { await _storage.write(key: cacheKey, value: jsonEncode(value)); }
      catch (_) { /* A cache failure must not erase the live reading. */ }
    });
    _writes[cacheKey] = write;
    await write;
    if (identical(_writes[cacheKey], write)) _writes.remove(cacheKey);
  }
}
