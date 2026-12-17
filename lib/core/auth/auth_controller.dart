import 'dart:async';
import 'package:flutter/foundation.dart';
import '../network/api_client.dart';
import 'auth_api.dart';
import 'auth_session.dart';
import 'auth_tokens.dart';
import 'token_store.dart';
import 'google_identity.dart';
import 'apple_identity.dart';
import 'face_id.dart';

enum AuthStatus { restoring, locked, anonymous, authenticated }

enum AuthExitReason { none, signedOut, expired, unauthorized }

/// Owns session publication, secure persistence and navigation revision. A late
/// restore, login or rejected request cannot restore a signed-out account.
class AuthController extends ChangeNotifier {
  AuthController({
    required AuthApi api,
    required TokenStore store,
    AuthSession? session,
    DateTime Function()? clock,
    GoogleIdentity? google,
    AppleIdentity? apple,
    FaceIdAccess faceId = const PlatformFaceId(),
  }) : this._(
         api,
         store,
         session ?? AuthSession.instance,
         clock ?? DateTime.now,
         google,
         apple,
         faceId,
       );

  AuthController._(
    this._api,
    this._store,
    this._session,
    this._clock,
    this.google,
    this.apple,
    this.faceId,
  ) {
    _observedToken = _session.accessToken;
    _session.addListener(_sessionChanged);
  }
  final AuthApi _api;
  final TokenStore _store;
  final AuthSession _session;
  final DateTime Function() _clock;
  final GoogleIdentity? google;
  final AppleIdentity? apple;
  final FaceIdAccess faceId;
  AuthTokens? _tokens;
  AuthTokens? _lockedTokens;
  AuthStatus _status = AuthStatus.restoring;
  AuthExitReason exitReason = AuthExitReason.none;
  bool _disposed = false, _expectedClear = false;
  String? _observedToken, _expectedToken;
  int _epoch = 0, sessionRevision = 0;
  Timer? _expiryTimer;
  Future<void>? _restoring;
  Future<void>? _checkingApple;
  Future<void> _pending = Future.value();
  AuthStatus get status => _status;
  AuthTokens? get tokens => _tokens;
  String? get email => _tokens?.email;
  String? get userId => _tokens?.userId;
  Future<void> recordAppOpen() async {
    final token = accessToken;
    if (isAuthenticated && token != null) await _api.recordAppOpen(token);
  }

  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get supportsGoogle => google?.supported ?? false;
  bool get supportsApple => apple?.supported ?? false;
  bool get faceIdEnabled => _tokens?.faceIdEnabled ?? false;
  bool get didSignOut => exitReason != AuthExitReason.none;
  String? get accessToken =>
      _tokens == null || _tokens!.isAccessTokenExpired(_clock())
      ? null
      : _tokens!.accessToken;

  Future<void> _serialize(Future<void> Function() work) {
    final future = _pending.then((_) => work());
    _pending = future.catchError((Object _) {});
    return future;
  }

  bool _current(int epoch) => !_disposed && epoch == _epoch;
  Future<void> restore() => _restoring ??= _restore();
  Future<void> _restore() async {
    final epoch = _epoch;
    AuthTokens? stored;
    try {
      stored = await _store.read();
    } catch (_) {
      stored = null;
    }
    if (!_current(epoch)) return;
    final authorized =
        stored != null &&
        !stored.isAccessTokenExpired(_clock()) &&
        await _appleAuthorizationValid(stored);
    if (!_current(epoch)) return;
    if (!authorized || stored.isAccessTokenExpired(_clock())) {
      await _serialize(() async {
        if (!_current(epoch)) return;
        await _safeClear();
        await _clearSession();
      });
      if (_current(epoch)) {
        _tokens = null;
        if (stored != null) {
          exitReason = stored.isAccessTokenExpired(_clock())
              ? AuthExitReason.expired
              : AuthExitReason.unauthorized;
        }
        _setStatus(AuthStatus.anonymous);
      }
      return;
    }
    if (stored.faceIdEnabled) {
      _lockedTokens = stored;
      _setStatus(AuthStatus.locked);
      return;
    }
    try {
      await _commit(stored, epoch);
    } catch (_) {
      if (_current(epoch)) {
        _tokens = null;
        _setStatus(AuthStatus.anonymous);
      }
    }
  }

  Future<bool> unlockWithFaceId(String reason) async {
    final stored = _lockedTokens;
    final epoch = _epoch;
    if (stored == null ||
        !await faceId.authenticate(reason) ||
        !_current(epoch)) {
      return false;
    }
    if (stored.isAccessTokenExpired(_clock())) {
      await _endSession(AuthExitReason.expired);
      return false;
    }
    await _commit(stored, epoch);
    if (_current(epoch)) _lockedTokens = null;
    return isAuthenticated;
  }

  Future<bool> setFaceId(bool enabled, String reason) async {
    final current = _tokens;
    if (current == null || !await faceId.authenticate(reason)) return false;
    return _saveSettings(current.accessToken, faceIdEnabled: enabled);
  }

  Future<String> loadAccountEmail() => _api.accountEmail(_requireToken());

  Future<void> requestAccountEmailCodes(String email) =>
      _api.requestAccountEmailCodes(_requireToken(), email);

  Future<void> changeAccountEmail(
    String email,
    String currentCode,
    String newCode,
  ) async {
    final token = _requireToken();
    final saved = await _api.changeAccountEmail(
      token,
      email,
      currentCode,
      newCode,
    );
    await _saveSettings(token, email: saved);
  }

  String _requireToken() {
    final token = accessToken;
    if (token == null) throw const ApiException('Authentication required');
    return token;
  }

  Future<bool> _saveSettings(
    String token, {
    String? email,
    bool? faceIdEnabled,
  }) async {
    var saved = false;
    await _serialize(() async {
      final current = _tokens;
      final epoch = _epoch;
      if (current == null || accessToken != token) return;
      final updated = current.withSettings(
        email: email,
        faceIdEnabled: faceIdEnabled,
      );
      await _store.write(updated);
      if (!_current(epoch)) return;
      _tokens = updated;
      saved = true;
      notifyListeners();
    });
    return saved;
  }

  Future<EmailCodeResult> requestEmailCode(String email) =>
      _api.requestEmailCode(email.trim().toLowerCase());
  Future<void> loginWithEmailCode({
    required String email,
    required String code,
    required bool consent,
    String? termsVersion,
  }) async {
    final epoch = ++_epoch;
    final result = await _api.loginWithEmailCode(
      email: email.trim().toLowerCase(),
      code: code.trim(),
      consent: consent,
      termsVersion: termsVersion,
    );
    if (!_current(epoch)) {
      throw const ApiException('Sign-in cancelled', code: 'request_cancelled');
    }
    await _commit(result, epoch);
  }

  Future<bool> loginWithGoogle({
    required bool consent,
    String? termsVersion,
  }) async {
    if (!supportsGoogle) {
      throw const ApiException(
        'Google unavailable',
        code: 'google_unavailable',
      );
    }
    final epoch = ++_epoch;
    final idToken = await google!.getIdToken();
    if (idToken == null) return false;
    if (!_current(epoch)) {
      throw const ApiException('Sign-in cancelled', code: 'request_cancelled');
    }
    final result = await _api.loginWithGoogle(
      idToken: idToken,
      consent: consent,
      termsVersion: termsVersion,
    );
    if (!_current(epoch)) {
      throw const ApiException('Sign-in cancelled', code: 'request_cancelled');
    }
    await _commit(result, epoch);
    return true;
  }

  Future<bool> loginWithApple({
    required bool consent,
    String? termsVersion,
  }) async {
    if (!supportsApple) {
      throw const ApiException('Apple unavailable', code: 'apple_unavailable');
    }
    final epoch = ++_epoch;
    final credential = await apple!.getCredential();
    if (credential == null) return false;
    if (!_current(epoch)) {
      throw const ApiException('Sign-in cancelled', code: 'request_cancelled');
    }
    final result = await _api.loginWithApple(
      idToken: credential.idToken,
      authorizationCode: credential.authorizationCode,
      nonce: credential.nonce,
      name: credential.name,
      consent: consent,
      termsVersion: termsVersion,
    );
    if (result.appleUserId.isEmpty) {
      throw const ApiException(
        'Missing Apple session metadata',
        code: 'invalid_response',
      );
    }
    if (!_current(epoch)) {
      throw const ApiException('Sign-in cancelled', code: 'request_cancelled');
    }
    await _commit(result, epoch);
    return true;
  }

  Future<bool> _appleAuthorizationValid(AuthTokens tokens) async {
    if (tokens.appleUserId.isEmpty || !supportsApple) return true;
    try {
      return await apple!
          .isAuthorized(tokens.appleUserId)
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // A temporary OS/network error is not proof of revocation. Try again on
      // the next foreground transition; the existing BYND expiry still applies.
      return true;
    }
  }

  // A suspended app may resume before the expiry timer gets CPU time.
  Future<void> resumeSession() async {
    final current = _tokens ?? _lockedTokens;
    if (current != null && current.isAccessTokenExpired(_clock())) {
      await _endSession(AuthExitReason.expired);
      return;
    }
    await checkAppleAuthorization();
  }

  Future<void> checkAppleAuthorization() => _checkingApple ??=
      _checkAppleAuthorization().whenComplete(() => _checkingApple = null);

  Future<void> _checkAppleAuthorization() async {
    final tokens = _tokens;
    final epoch = _epoch;
    if (tokens == null || !isAuthenticated) return;
    final authorized = await _appleAuthorizationValid(tokens);
    if (!authorized && _current(epoch) && identical(tokens, _tokens)) {
      await _endSession(AuthExitReason.unauthorized);
    }
  }

  Future<void> _commit(AuthTokens tokens, int epoch) => _serialize(() async {
    if (!_current(epoch)) return;
    if (tokens.isAccessTokenExpired(_clock())) {
      throw const ApiException(
        'Expired login response',
        code: 'invalid_response',
      );
    }
    final previous = _tokens;
    try {
      await _store.write(tokens);
      if (!_current(epoch)) return;
      _expectedToken = tokens.accessToken;
      await _session.setAccessToken(tokens.accessToken);
      if (!_current(epoch)) return;
      _tokens = tokens;
      _lockedTokens = null;
      exitReason = AuthExitReason.none;
      _scheduleExpiry(tokens);
      _setStatus(AuthStatus.authenticated, force: true);
    } catch (_) {
      if (_current(epoch)) {
        try {
          if (previous != null) {
            await _store.write(previous);
          } else {
            await _safeClear();
          }
        } catch (_) {}
      }
      rethrow;
    } finally {
      _expectedToken = null;
    }
  });
  void _scheduleExpiry(AuthTokens tokens) {
    _expiryTimer?.cancel();
    final remaining = DateTime.fromMillisecondsSinceEpoch(
      tokens.accessTokenExpiresAt * 1000,
      isUtc: true,
    ).subtract(AuthTokens.expirySkew).difference(_clock().toUtc());
    _expiryTimer = Timer(remaining.isNegative ? Duration.zero : remaining, () {
      unawaited(_endSession(AuthExitReason.expired));
    });
  }

  Future<bool> deleteAccount({required String expectedAccessToken}) async {
    if (!isAuthenticated || accessToken != expectedAccessToken) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
    final epoch = _epoch;
    final manualAppleRevocation = await _api.deleteAccount(
      expectedAccessToken: expectedAccessToken,
    );
    if (!_current(epoch)) {
      throw const ApiException('Account changed', code: 'account_changed');
    }
    await _endSession(AuthExitReason.signedOut);
    return manualAppleRevocation;
  }

  Future<void> logout() => _endSession(AuthExitReason.signedOut);
  Future<void> _endSession(AuthExitReason reason) async {
    final epoch = ++_epoch;
    _expiryTimer?.cancel();
    _tokens = null;
    _lockedTokens = null;
    exitReason = reason;
    // Cleanup must run even if a new sign-in starts and then fails.
    // A later successful commit is serialized behind this deletion.
    final cleanup = _serialize(_safeClear);
    final sessionCleanup = _clearSession();
    _setStatus(AuthStatus.anonymous, force: true);
    await Future.wait([cleanup, sessionCleanup]);
    try {
      if (_current(epoch)) await google?.signOut();
    } catch (_) {}
  }

  void _sessionChanged() {
    final token = _session.accessToken;
    final previous = _observedToken;
    _observedToken = token;
    if (token == previous ||
        (_expectedClear && token == null) ||
        (token != null && token == _expectedToken)) {
      return;
    }
    if ((_status == AuthStatus.authenticated &&
            token != _tokens?.accessToken) ||
        (previous != null && token == null)) {
      _epoch++;
      _tokens = null;
      _lockedTokens = null;
      _expiryTimer?.cancel();
      exitReason = AuthExitReason.unauthorized;
      unawaited(_serialize(_safeClear));
      _setStatus(AuthStatus.anonymous, force: true);
    }
  }

  void handleUnauthorized() {
    if (_status == AuthStatus.restoring && _tokens == null) return;
    unawaited(_endSession(AuthExitReason.unauthorized));
  }

  Future<void> _clearSession() async {
    _expectedClear = true;
    try {
      await _session.signOut();
    } catch (_) {
      if (kDebugMode) debugPrint('BYND: secure session cleanup unavailable.');
    } finally {
      _expectedClear = false;
    }
  }

  Future<void> _safeClear() async {
    try {
      await _store.clear();
    } catch (_) {
      if (kDebugMode) debugPrint('BYND: secure session cleanup unavailable.');
    }
  }

  void _setStatus(AuthStatus value, {bool force = false}) {
    if (_disposed || (_status == value && !force)) return;
    _status = value;
    sessionRevision++;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _expiryTimer?.cancel();
    _session.removeListener(_sessionChanged);
    _api.close();
    super.dispose();
  }
}
