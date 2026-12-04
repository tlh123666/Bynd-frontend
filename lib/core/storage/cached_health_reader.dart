import 'dart:convert';
import '../network/api_client.dart';
import 'account_cache.dart';

bool isTransientOfflineError(ApiException e) =>
    e.code == 'network_error' ||
    e.code == 'request_timeout' ||
    (e.statusCode ?? 0) >= 500;

/// Retains real server snapshots for offline viewing. Writes still require
/// server acknowledgement; authentication and permission errors never fall back.
class CachedHealthReader {
  CachedHealthReader(ApiClient client, {AccountCache? cache})
    : cache = cache ?? AccountCache(
        'health.reads.v1',
        backend: client.baseUrl.toString(),
      );
  final AccountCache cache;
  Future<Map<String, dynamic>> request(
    ApiClient client,
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final sorted = query?.entries.toList() ?? [];
    sorted.sort((a, b) => a.key.compareTo(b.key));
    final key = '$path:${jsonEncode(Map.fromEntries(sorted))}';
    try {
      final value = await client.request(
        method,
        path,
        queryParameters: query,
        body: body,
        expectedAccessToken: token,
      );
      if (method == 'GET') {
        await cache.read();
        await cache.merge({key: value});
      }
      return value;
    } on ApiException catch (e) {
      if (method != 'GET' || !isTransientOfflineError(e)) rethrow;
      final cached = (await cache.read())?[key];
      if (cached is Map) return Map<String, dynamic>.from(cached);
      rethrow;
    }
  }
}
