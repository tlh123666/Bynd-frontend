import 'dart:async';
import 'package:flutter/foundation.dart';
import '../auth/auth_session.dart';
import '../network/api_client.dart';

/// Keeps device registration alive across transient network failures and login
/// changes. Requests are serialized so an old account cannot reclaim a device.
class PushTokenRegistration {
  PushTokenRegistration({
    required this.session,
    required this.readToken,
    required this.send,
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 10),
      Duration(seconds: 30),
      Duration(minutes: 2),
    ],
  });
  final AuthSession session;
  final Future<String?> Function() readToken;
  final Future<void> Function(String method, String token, String accessToken)
  send;
  final List<Duration> retryDelays;
  Future<void> _pending = Future.value();
  Timer? _retry;
  int _revision = 0, _failures = 0;
  bool _started = false, _disposed = false;
  String? _boundToken, _boundAccessToken, _refreshedToken;

  void start() {
    if (_started || _disposed) return;
    _started = true;
    session.addListener(_authChanged);
    unawaited(sync());
  }

  void _authChanged() {
    unawaited(sync());
  }

  void tokenChanged(String token) {
    _refreshedToken = token;
    unawaited(sync());
  }

  Future<void> sync() {
    if (_disposed) return Future.value();
    final revision = ++_revision;
    final accessToken = session.accessToken;
    _retry?.cancel();
    _pending = _pending.then((_) => _run(revision, accessToken));
    return _pending;
  }

  bool _current(int revision) => !_disposed && revision == _revision;
  Future<void> _run(int revision, String? accessToken) async {
    if (!_current(revision)) return;
    try {
      if (_boundAccessToken != null && _boundAccessToken != accessToken) {
        await _removeBinding();
      }
      if (!_current(revision) || accessToken == null) return;
      final refreshed = _refreshedToken;
      _refreshedToken = null;
      final token =
          refreshed ?? await readToken().timeout(const Duration(seconds: 15));
      if (!_current(revision)) return;
      if (token == null || token.trim().isEmpty) {
        throw StateError('Push token unavailable');
      }
      if (_boundToken != null && _boundToken != token) {
        await _removeBinding();
        if (!_current(revision)) return;
      }
      // Record before the request: a timed-out POST may have reached the server.
      _boundAccessToken = accessToken;
      _boundToken = token;
      await send('POST', token, accessToken);
      if (_current(revision)) _failures = 0;
    } catch (_) {
      if (!_current(revision)) return;
      debugPrint('BYND push: device registration will retry.');
      if (retryDelays.isEmpty) return;
      final delay = retryDelays[_failures.clamp(0, retryDelays.length - 1)];
      _failures++;
      _retry = Timer(delay, () {
        if (_current(revision)) unawaited(sync());
      });
    }
  }

  Future<void> _removeBinding() async {
    try {
      await send('DELETE', _boundToken!, _boundAccessToken!);
    } on ApiException catch (error) {
      if (error.statusCode != 401 && error.statusCode != 403) rethrow;
      // A dead login cannot revoke the token; a new registration transfers it.
    }
    _boundToken = _boundAccessToken = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    _revision++;
    _retry?.cancel();
    if (_started) session.removeListener(_authChanged);
    await _pending;
  }
}
