import 'dart:async';

import 'package:http/http.dart' as http;

/// Bounds the whole tile download, including a response body that stalls.
class ActivityMapHttpClient extends http.BaseClient {
  ActivityMapHttpClient({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;
  // Keep a bounded copy of successful tiles across layer retries. The native
  // flutter_map cache is disabled here because its directory setup can stall.
  final Map<Uri, ({List<int> bytes, Map<String, String> headers})> _tileCache =
      {};
  static const _maxCachedTiles = 256;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final cached = _tileCache.remove(request.url);
    if (cached != null) {
      _tileCache[request.url] = cached;
      return http.StreamedResponse(
        Stream.value(cached.bytes),
        200,
        headers: cached.headers,
        contentLength: cached.bytes.length,
        request: request,
      );
    }
    final abort = Completer<void>();
    final upstreamAbort = request is http.Abortable
        ? request.abortTrigger
        : null;
    final forwarded =
        http.AbortableRequest(
            request.method,
            request.url,
            abortTrigger: upstreamAbort == null
                ? abort.future
                : Future.any([abort.future, upstreamAbort]),
          )
          ..headers.addAll(request.headers)
          ..followRedirects = request.followRedirects
          ..maxRedirects = request.maxRedirects
          ..persistentConnection = request.persistentConnection
          ..bodyBytes = await request.finalize().toBytes();
    try {
      final response = await (() async {
        final response = await _client.send(forwarded);
        final bytes = await response.stream.toBytes();
        if (response.statusCode == 200 &&
            (response.headers['content-type'] ?? '').startsWith('image/') &&
            _looksLikeImage(bytes)) {
          _tileCache[request.url] = (bytes: bytes, headers: response.headers);
          if (_tileCache.length > _maxCachedTiles) {
            _tileCache.remove(_tileCache.keys.first);
          }
        }
        return http.StreamedResponse(
          Stream.value(bytes),
          response.statusCode,
          headers: response.headers,
          contentLength: bytes.length,
          isRedirect: response.isRedirect,
          persistentConnection: response.persistentConnection,
          reasonPhrase: response.reasonPhrase,
          request: request,
        );
      })().timeout(timeout);
      return response;
    } on TimeoutException {
      // A plain cancellation is silently rendered as a transparent tile by
      // flutter_map. Keep a timeout distinguishable so fallback/retry runs.
      abort.complete();
      rethrow;
    }
  }

  bool _looksLikeImage(List<int> bytes) {
    if (bytes.length < 12) return false;
    final png =
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71 &&
        bytes[4] == 13 &&
        bytes[5] == 10;
    final jpeg = bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
    final webp =
        bytes[0] == 82 &&
        bytes[1] == 73 &&
        bytes[2] == 70 &&
        bytes[3] == 70 &&
        bytes[8] == 87 &&
        bytes[9] == 69 &&
        bytes[10] == 66 &&
        bytes[11] == 80;
    return png || jpeg || webp;
  }

  @override
  void close() {
    _tileCache.clear();
    if (_ownsClient) _client.close();
  }
}
