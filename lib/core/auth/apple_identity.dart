import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../network/api_client.dart';

class AppleIdentityCredential {
  const AppleIdentityCredential({
    required this.idToken,
    required this.authorizationCode,
    required this.nonce,
    this.name,
  });

  final String idToken;
  final String authorizationCode;
  final String nonce;
  final String? name;
}

abstract interface class AppleIdentity {
  bool get supported;
  Future<AppleIdentityCredential?> getCredential();
  Future<bool> isAuthorized(String userIdentifier);
}

class PlatformAppleIdentity implements AppleIdentity {
  @override
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<AppleIdentityCredential?> getCredential() async {
    if (!supported) {
      throw const ApiException('Apple unavailable', code: 'apple_unavailable');
    }
    final nonce = generateNonce();
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );
      final token = credential.identityToken;
      if (token == null ||
          token.isEmpty ||
          credential.authorizationCode.isEmpty) {
        throw const ApiException(
          'No Apple identity token',
          code: 'apple_configuration',
        );
      }
      final name = [credential.givenName, credential.familyName]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .join(' ');
      return AppleIdentityCredential(
        idToken: token,
        authorizationCode: credential.authorizationCode,
        nonce: nonce,
        name: name.isEmpty ? null : name,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      debugPrint('Apple sign-in failed: ${error.code} ${error.message}');
      throw const ApiException('Apple sign-in failed', code: 'apple_failed');
    } on PlatformException catch (error) {
      debugPrint(
        'Apple sign-in platform error: ${error.code} ${error.message}',
      );
      throw const ApiException('Apple sign-in failed', code: 'apple_failed');
    } on SignInWithAppleException {
      throw const ApiException('Apple sign-in failed', code: 'apple_failed');
    }
  }

  @override
  Future<bool> isAuthorized(String userIdentifier) async {
    if (!supported) return true;
    final state = await SignInWithApple.getCredentialState(userIdentifier);
    return state == CredentialState.authorized;
  }
}
