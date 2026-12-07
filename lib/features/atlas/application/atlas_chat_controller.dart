import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/atlas_repository.dart';
import '../data/models/attachment.dart';
import '../data/models/conversation.dart';
import 'atlas_greeting_store.dart';

/// ATLAS 聊天的状态机。
///
/// SSE 事件协议（后端 assistant/handler streamMessage）：
/// `start` {conversationId, requestId, generationId} →
/// `status` {phase: preparing|generating|validating|saving|completed…} →
/// `delta` {content}* → `content_done` → `done` {conversationId, message,
/// title} 或 `error` {code, message}。
///
/// 两个容易踩的坑都集中在这里处理：
/// * 同一回合的 generationId 就是发送时给的 clientRequestId（后端为对账
///   归一化过），取消接口必须用同一个值；
/// * error 事件里带业务码（如每日配额），必须透传给 UI，不能吞成「生成失败」。
class AtlasChatController extends ChangeNotifier {
  AtlasChatController(this._repository, {this.origin = 'home'});

  final AtlasRepository _repository;

  /// 打开来源（home/diary/community/signals）：发送首条消息时把该来源的
  /// 开场白并入对话历史。
  final String origin;

  Completer<void>? _abort;
  int _revision = 0;
  bool _disposed = false;
  bool _sending = false;
  String? _sendToken;
  AtlasMessage? _pendingMessage;
  ({
    String requestId,
    String conversationId,
    String content,
    String? statDate,
    String? locale,
    AtlasDraftAttachment? attachment,
  })?
  _retry;

  String? _conversationId;
  String? _generationId;
  final List<AtlasMessage> _messages = [];
  String _streamingText = '';
  String _phase = 'idle';
  String? _error;
  bool _loadingHistory = false;

  List<AtlasMessage> get messages => List.unmodifiable(_messages);
  String get streamingText => _streamingText;
  String get phase => _phase;
  String? get error => _error;
  bool get loadingHistory => _loadingHistory;
  bool get hasConversation => _conversationId != null;

  bool get isStreaming => _sending;

  Future<List<AtlasConversation>> loadHistory() async =>
      (await _repository.fetchConversations()).items;

  /// 打开一段已有对话并拉取历史消息。
  Future<void> openConversation(String conversationId) async {
    if (isStreaming) return;
    final revision = ++_revision;
    _retry = null;
    _conversationId = conversationId;
    _loadingHistory = true;
    _messages.clear();
    _streamingText = '';
    _error = null;
    notifyListeners();
    try {
      final history = await _repository.fetchMessages(conversationId);
      if (!_current(revision)) return;
      _messages
        ..clear()
        ..addAll(history);
    } on ApiException catch (error) {
      if (_current(revision)) _error = error.message;
    } finally {
      if (_current(revision)) {
        _loadingHistory = false;
        notifyListeners();
      }
    }
  }

  /// 新开一段对话：清空本地视图；conversationId 在第一次发送时才创建，
  /// 避免产生一堆空对话。
  void startNewConversation() {
    if (isStreaming) return;
    _revision++;
    _loadingHistory = false;
    _retry = null;
    _conversationId = null;
    _messages.clear();
    _streamingText = '';
    _error = null;
    notifyListeners();
  }

  Future<bool> send(
    String content, {
    String? statDate,
    String? locale,
    AtlasDraftAttachment? attachment,
  }) async {
    final text = content.trim();
    if (text.isEmpty || isStreaming || _loadingHistory) return false;
    final revision = ++_revision;
    final abort = Completer<void>();
    _abort = abort;
    _sending = true;
    _phase = 'preparing';
    _error = null;
    _streamingText = '';
    _generationId = null;
    notifyListeners();
    // 开场白并入对话历史：与源码一致，问候就是第一条助手消息。开场白
    // 来自页面级预取缓存（AtlasGreetingStore），点开之前就已存在。
    final greeting = AtlasGreetingStore.instance.greetingFor(origin);
    if (greeting != null && _messages.isEmpty) {
      AtlasGreetingStore.instance.completeTyping(origin);
      _messages.insert(
        0,
        AtlasMessage(
          id: 'greeting-${greeting.context}',
          role: 'assistant',
          content: greeting.asMessageText,
          status: 'completed',
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
    }
    final buffer = StringBuffer();
    var completed = false;
    String? event;
    try {
      final token = await _repository.accessToken();
      if (!_current(revision)) return false;
      if (token == null || token.isEmpty) {
        throw const ApiException(
          'Entre na sua conta para continuar.',
          code: 'authentication_required',
        );
      }
      _sendToken = token;
      final conversation =
          _conversationId ??
          (await _repository.createConversation(
            locale: locale,
            expectedAccessToken: token,
          )).id;
      if (!_current(revision)) return false;
      _conversationId = conversation;
      final retry = _retry;
      final requestId =
          retry != null &&
              retry.conversationId == conversation &&
              retry.content == text &&
              retry.statDate == statDate &&
              retry.locale == locale &&
              identical(retry.attachment, attachment)
          ? retry.requestId
          : 'flutter-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(0x100000000)}';
      _retry = (
        requestId: requestId,
        conversationId: conversation,
        content: text,
        statDate: statDate,
        locale: locale,
        attachment: attachment,
      );
      _generationId = requestId;
      final pending = AtlasMessage(
        id: 'local-user-$requestId',
        role: 'user',
        content: text,
        status: 'pending',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        attachment: attachment?.info,
      );
      _pendingMessage = pending;
      _messages.add(pending);
      notifyListeners();
      final lines = _repository.sendMessageSse(
        conversationId: conversation,
        content: text,
        clientRequestId: requestId,
        statDate: statDate,
        locale: locale,
        attachment: attachment,
        expectedAccessToken: token,
        abortTrigger: abort.future,
      );
      await for (final line in lines) {
        if (!_current(revision)) return false;
        if (line.startsWith('event:')) {
          event = line.substring(6).trim();
          continue;
        }
        if (!line.startsWith('data:')) continue;
        final payload = _safeDecode(line.substring(5).trim());
        switch (event) {
          case 'start':
            final generation = payload?['generationId'] as String?;
            if (generation != null && generation.isNotEmpty) {
              _generationId = generation;
            }
          case 'status':
            _phase = (payload?['phase'] as String?) ?? _phase;
          case 'delta':
            buffer.write(payload?['content'] as String? ?? '');
            _streamingText = buffer.toString();
          case 'content_done':
            break;
          case 'error':
            _error = _errorText(payload);
            if (payload?['code'] != 'REQUEST_PENDING') _retry = null;
            return false;
          case 'done':
            final turn = payload == null
                ? null
                : AtlasTurnResult.fromJson(payload);
            if (turn != null && turn.assistantMessage.content.isNotEmpty) {
              _messages.add(turn.assistantMessage);
              completed = true;
              _retry = null;
              _streamingText = '';
              return true;
            }
        }
        notifyListeners();
      }
      if (_current(revision)) _error = _errorText(null);
      return false;
    } on ApiException catch (error) {
      if (_current(revision)) _error = error.message;
      return false;
    } catch (_) {
      if (_current(revision)) _error = _errorText(null);
      return false;
    } finally {
      if (_current(revision)) {
        if (!completed) _messages.remove(_pendingMessage);
        _pendingMessage = null;
        _abort = null;
        _sending = false;
        _sendToken = null;
        _streamingText = '';
        _phase = 'idle';
        notifyListeners();
      }
    }
  }

  /// 停止生成：掐断本地流并通知服务端取消（generationId 是对账键）。
  Future<void> stop() async {
    if (!isStreaming || _phase == 'stopping') return;
    final revision = ++_revision;
    final generation = _generationId;
    final conversation = _conversationId;
    final displayed = _streamingText;
    final abort = _abort;
    final token = _sendToken;
    _retry = null;
    _phase = 'stopping';
    if (displayed.isNotEmpty) {
      _messages.add(
        AtlasMessage(
          id: 'local-assistant-stopped-$generation',
          role: 'assistant',
          content: displayed,
          status: 'stopped',
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
    } else {
      _messages.remove(_pendingMessage);
    }
    _pendingMessage = null;
    _streamingText = '';
    notifyListeners();
    try {
      if (conversation != null && generation != null && token != null) {
        await _repository
            .cancelGeneration(
              conversation,
              generation,
              displayed: String.fromCharCodes(displayed.runes.take(4000)),
              expectedAccessToken: token,
            )
            .timeout(const Duration(seconds: 2));
      }
    } catch (_) {
      // 取消失败不阻塞 UI：服务端的请求会自然结束并落库。
    } finally {
      if (abort != null && !abort.isCompleted) abort.complete();
      if (_current(revision)) {
        _abort = null;
        _sendToken = null;
        _sending = false;
        _phase = 'idle';
        notifyListeners();
      }
    }
  }

  bool _current(int revision) => !_disposed && revision == _revision;

  String _errorText(Map<String, dynamic>? payload) {
    final message = payload?['message'] as String?;
    if (message != null && message.isNotEmpty) return message;
    return 'A geração falhou. Tente novamente.';
  }

  Map<String, dynamic>? _safeDecode(String raw) {
    if (raw.isEmpty) return null;
    try {
      return jsonDecodeObject(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final abort = _abort;
    if (abort != null && !abort.isCompleted) abort.complete();
    super.dispose();
  }
}

Map<String, dynamic>? jsonDecodeObject(String raw) {
  // 独立小函数便于阅读：data: 行必须是 JSON 对象才算事件负载。
  final decoded = const JsonDecoder().convert(raw);
  return decoded is Map<String, dynamic> ? decoded : null;
}
