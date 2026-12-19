import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../auth/auth_session.dart';
import '../config/app_config.dart';
import '../localization/app_locale_controller.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.code = 'api_error',
    this.statusCode,
    this.serverCode,
    this.retryAfter,
  });
  final String message;
  final String code;
  final int? statusCode, serverCode;
  final Duration? retryAfter;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokenProvider,
    this.connectTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 30),
    this.onUnauthorized,
    this.enableLogging = false,
    String Function()? localeProvider,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _localeProvider = localeProvider ?? (() => 'pt-BR');

  factory ApiClient.configured({
    AppConfig? config,
    AuthSession? session,
    AppLocaleController? locale,
    Future<String?> Function()? tokenProvider,
    http.Client? client,
  }) {
    final settings = config ?? AppConfig.current;
    final auth = session ?? AuthSession.instance;
    final language = locale ?? AppLocaleController.instance;
    return ApiClient(
      baseUrl: settings.apiV1BaseUrl,
      tokenProvider: tokenProvider ?? () async => auth.accessToken,
      connectTimeout: settings.connectTimeout,
      receiveTimeout: settings.receiveTimeout,
      localeProvider: () => language.acceptLanguage,
      onUnauthorized: tokenProvider == null ? auth.invalidate : null,
      enableLogging: settings.enableNetworkLogs,
      client: client,
    );
  }
  final Uri baseUrl;
  final Future<String?> Function() tokenProvider;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Future<void> Function(String rejectedToken)? onUnauthorized;
  final bool enableLogging;
  final String Function() _localeProvider;
  final http.Client _client;

  Uri endpoint(String path, {Map<String, String>? queryParameters}) {
    final relative = Uri.parse(path);
    if (relative.hasScheme || relative.hasAuthority || relative.hasFragment) {
      throw ArgumentError(
        'API paths must be relative to the configured backend',
      );
    }
    var suffix = path.startsWith('/') ? path : '/$path';
    if (baseUrl.path.replaceFirst(RegExp(r'/+$'), '').endsWith('/api/v1')) {
      suffix = suffix.replaceFirst(RegExp(r'^/api/v1(?=/|\?|$)'), '');
    }
    final uri = Uri.parse(
      '${baseUrl.toString().replaceFirst(RegExp(r'/+$'), '')}$suffix',
    );
    return queryParameters == null
        ? uri
        : uri.replace(
            queryParameters: {...uri.queryParameters, ...queryParameters},
          );
  }

  // Check again after transport, before exposing private data to callers.
  void _checkSession(String sent, String? current) {
    if (sent != current) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
  }

  Future<Never> _unauthorized(String token) async {
    try {
      await onUnauthorized?.call(token);
    } catch (_) {
      // Preserve the authentication error even if local cleanup fails.
    }
    throw const ApiException(
      'Sua sessão expirou. Entre novamente.',
      code: 'authentication_required',
      statusCode: 401,
    );
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParameters,
    bool requiresAuth = true,
    String? expectedAccessToken,
    Duration? responseTimeout,
  }) async {
    final token = requiresAuth ? await tokenProvider() : null;
    if (expectedAccessToken != null && token != expectedAccessToken) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
    if (requiresAuth && (token == null || token.isEmpty)) {
      throw const ApiException(
        'Entre na sua conta para continuar.',
        code: 'authentication_required',
      );
    }
    final url = endpoint(path, queryParameters: queryParameters);
    try {
      final request = http.Request(method, url)
        ..headers.addAll({
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Accept-Language': _localeProvider(),
        });
      if (body != null) request.body = jsonEncode(body);
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(responseTimeout ?? connectTimeout),
      ).timeout(receiveTimeout);
      if (kDebugMode && enableLogging) {
        debugPrint('[BYND HTTP] $method ${url.path} -> ${response.statusCode}');
      }
      if (token != null) {
        if (response.statusCode == 401) await _unauthorized(token);
        _checkSession(token, await tokenProvider());
      }
      // Preserve the status of empty or HTML gateway errors for retry policies.
      Map<String, dynamic> envelope;
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! Map<String, dynamic>) throw const FormatException();
        envelope = decoded;
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) rethrow;
        envelope = const {};
      }
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          (envelope['code'] != null &&
              envelope['code'] != 0 &&
              envelope['code'] != 200)) {
        throw ApiException(
          response.statusCode == 409
              ? 'Os dados mudaram. Atualize e tente novamente.'
              : response.statusCode == 404
              ? 'Este recurso não está mais disponível.'
              : 'Não foi possível concluir. Tente novamente.',
          code: 'http_${response.statusCode}',
          statusCode: response.statusCode,
          serverCode: int.tryParse('${envelope['code']}'),
          retryAfter: _retryAfter(response.headers['retry-after']),
        );
      }
      return (envelope['data'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'O servidor demorou para responder. Tente novamente.',
        code: 'request_timeout',
      );
    } on FormatException {
      throw const ApiException(
        'A resposta do servidor não pôde ser lida.',
        code: 'invalid_response',
      );
    } catch (_) {
      throw const ApiException(
        'Sem conexão com o servidor. Tente novamente.',
        code: 'network_error',
      );
    }
  }

  Future<Map<String, dynamic>> uploadFile(
    String path, {
    required List<int> bytes,
    required String filename,
    String fieldName = 'file',
    String? expectedAccessToken,
  }) async {
    final token = await tokenProvider();
    if (expectedAccessToken != null && token != expectedAccessToken) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Entre na sua conta para continuar.',
        code: 'authentication_required',
      );
    }
    final request = http.MultipartRequest('POST', endpoint(path))
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Accept-Language': _localeProvider(),
      })
      ..files.add(
        http.MultipartFile.fromBytes(fieldName, bytes, filename: filename),
      );
    try {
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(connectTimeout),
      ).timeout(receiveTimeout);
      if (response.statusCode == 401) await _unauthorized(token);
      _checkSession(token, await tokenProvider());
      final envelope =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          (envelope['code'] != null &&
              envelope['code'] != 0 &&
              envelope['code'] != 200)) {
        throw ApiException(
          'Não foi possível concluir. Tente novamente.',
          code: 'http_${response.statusCode}',
          statusCode: response.statusCode,
        );
      }
      return (envelope['data'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'O servidor demorou para responder. Tente novamente.',
        code: 'request_timeout',
      );
    } on FormatException {
      throw const ApiException(
        'A resposta do servidor não pôde ser lida.',
        code: 'invalid_response',
      );
    } catch (_) {
      throw const ApiException(
        'Sem conexão com o servidor. Tente novamente.',
        code: 'network_error',
      );
    }
  }

  /// POST 一个 SSE 端点，逐行交出事件流。
  ///
  /// 与 [request] 的区别是生命周期：SSE 的 preparing/generating/saving 阶段
  /// 都可能长时间没有字节，所以这里不走 receiveTimeout——断流由上层用
  /// generationId 调 cancel 端点处理，超时杀连接会把还活着的对话掐死。
  /// 非 2xx 的响应不是流：读完 body 按 envelope 抛 [ApiException]。
  Stream<String> postSseLines(
    String path, {
    required Object body,
    String? expectedAccessToken,
    Future<void>? abortTrigger,
  }) async* {
    final token = await tokenProvider();
    if (expectedAccessToken != null && token != expectedAccessToken) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Entre na sua conta para continuar.',
        code: 'authentication_required',
      );
    }
    final request =
        http.AbortableRequest(
            'POST',
            endpoint(path),
            abortTrigger: abortTrigger,
          )
          ..body = jsonEncode(body)
          ..headers.addAll({
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'text/event-stream',
            'Accept-Language': _localeProvider(),
          });
    final response = await _client.send(request);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final raw = await response.stream.bytesToString();
      if (response.statusCode == 401) await _unauthorized(token);
      _checkSession(token, await tokenProvider());
      var message = 'Não foi possível concluir. Tente novamente.';
      int? serverCode;
      try {
        final envelope = jsonDecode(raw) as Map<String, dynamic>;
        serverCode = int.tryParse('${envelope['code']}');
        final data = envelope['data'];
        if (envelope['msg'] case final String detail when detail.isNotEmpty) {
          message = detail;
        }
        if (data is Map &&
            data['message'] is String &&
            (data['message'] as String).isNotEmpty) {
          message = data['message'] as String;
        }
      } catch (_) {
        /* 非 JSON 错误体按通用文案处理 */
      }
      throw ApiException(
        message,
        code: 'http_${response.statusCode}',
        statusCode: response.statusCode,
        serverCode: serverCode,
      );
    }
    final lines = response.stream
        .cast<List<int>>()
        .transform(const Utf8Decoder())
        .transform(const LineSplitter());
    await for (final line in lines) {
      _checkSession(token, await tokenProvider());
      yield line;
    }
  }

  void close() => _client.close();

  static Duration? _retryAfter(String? value) {
    final seconds = int.tryParse(value ?? '');
    return seconds == null || seconds < 0
        ? null
        : Duration(seconds: seconds.clamp(0, 3600));
  }
}
