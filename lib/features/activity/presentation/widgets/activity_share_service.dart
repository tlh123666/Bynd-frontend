import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// 独立渲染分享卡片，预览棋盘格不属于导出节点。
class ActivityShareService {
  const ActivityShareService();
  static const _native = MethodChannel('com.bynd.activity/share_image');

  Future<Uint8List> capture(GlobalKey key) async {
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      throw StateError('Card is not ready');
    }
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('PNG encoding failed');
      return bytes.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<String?> invokeNative(String action, Uint8List bytes) =>
      _native.invokeMethod<String>(action, {'png': bytes});

  Future<void> share(Uint8List bytes, Rect? origin) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png')],
        fileNameOverrides: const ['bynd-workout.png'],
        sharePositionOrigin: origin,
      ),
    );
  }
}
