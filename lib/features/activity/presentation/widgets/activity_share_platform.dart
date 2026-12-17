import 'package:flutter/services.dart';

const _channel = MethodChannel('com.bynd.activity/share_image');

Future<String?> shareImageAction(String action, Uint8List bytes) =>
    _channel.invokeMethod<String>(action, {'png': bytes});
