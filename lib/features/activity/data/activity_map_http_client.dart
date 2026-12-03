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

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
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

  @override
  void close() {
    if (_ownsClient) _client.close();
  }
}
