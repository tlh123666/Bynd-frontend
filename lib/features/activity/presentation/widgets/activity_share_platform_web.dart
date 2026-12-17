import 'dart:js_interop';
import 'dart:typed_data';
import 'package:flutter/services.dart' show PlatformException;
import 'package:web/web.dart' as web;

Future<String?> shareImageAction(String action, Uint8List bytes) async {
  // share_plus uses the browser's native share sheet or its file fallback.
  if (action == 'instagram' || action == 'whatsapp') return 'system_share';
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'image/png'),
  );
  if (action == 'copy') {
    try {
      final item = web.ClipboardItem({'image/png': blob}.jsify()! as JSObject);
      await web.window.navigator.clipboard.write([item].toJS).toDart;
      return 'copied';
    } catch (_) {
      throw PlatformException(code: 'copy_failed');
    }
  }
  if (action != 'save') throw PlatformException(code: 'unsupported');
  final url = web.URL.createObjectURL(blob);
  try {
    web.HTMLAnchorElement()
      ..href = url
      ..download = 'bynd-workout.png'
      ..click();
    return 'saved';
  } finally {
    Future<void>.delayed(
      const Duration(seconds: 4),
      () => web.URL.revokeObjectURL(url),
    );
  }
}
