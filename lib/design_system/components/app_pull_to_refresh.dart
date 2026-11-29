import 'package:flutter/widgets.dart';

import 'elastic_refresh_container.dart';

/// 旧调用入口保留兼容，刷新逻辑统一委托给弹性容器。
class AppPullToRefresh extends StatelessWidget {
  const AppPullToRefresh({
    required this.child,
    required this.onRefresh,
    this.successLabel,
    super.key,
  });

  final Widget child;
  final Future<void> Function() onRefresh;
  final String? successLabel;

  @override
  Widget build(BuildContext context) => ElasticRefreshContainer(
    childIsScrollable: true,
    onRefresh: onRefresh,
    successLabel: successLabel,
    child: child,
  );
}
