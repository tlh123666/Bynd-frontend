import 'package:flutter/foundation.dart';

/// 外部内容占用底部操作位时隐藏原按钮，保留导航布局及尺寸。
class AppBottomActionVisibility {
  AppBottomActionVisibility._();
  static final ValueNotifier<bool> replaced = ValueNotifier<bool>(false);
}
