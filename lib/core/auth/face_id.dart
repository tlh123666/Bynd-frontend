import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract interface class FaceIdAccess {
  bool get platformSupported;
  Future<bool> available();
  Future<bool> authenticate(String reason);
}

class PlatformFaceId implements FaceIdAccess {
  const PlatformFaceId();
  static const _channel = MethodChannel('com.bynd/face_id');

  @override
  bool get platformSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<bool> available() => _call('available');

  @override
  Future<bool> authenticate(String reason) => _call('authenticate', reason);

  Future<bool> _call(String method, [String? reason]) async {
    if (!platformSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(method, reason) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
