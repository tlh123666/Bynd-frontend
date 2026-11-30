# 弹性下拉刷新

`ElasticRefreshContainer` 位于设计系统，调用方提供真实异步任务并负责保持已有数据；回调抛出异常时组件显示失败，不修改上次成功时间。页面背景和系统安全区应放在容器外。

普通内容：

```dart
Column(
  children: [
    const MyPageHeader(), // 固定导航栏放在刷新容器外。
    Expanded(
      child: ElasticRefreshContainer(
        onRefresh: repository.reload,
        child: const MyPageContent(),
      ),
    ),
  ],
)
```

已有滚动组件：

```dart
ElasticRefreshContainer(
  childIsScrollable: true,
  onRefresh: repository.reload,
  child: ListView.builder(
    physics: const AlwaysScrollableScrollPhysics(),
    itemCount: items.length,
    itemBuilder: (context, index) => Text(items[index].title),
  ),
)
```

容器为默认滚动物理配置夹紧行为，以避免 iOS 原生回弹与整体位移叠加；如果页面自行显式指定了 `BouncingScrollPhysics`，需要改为 `AlwaysScrollableScrollPhysics()`，让容器提供夹紧及回收期间的边界行为；显式指定 `ClampingScrollPhysics` 同样可能覆盖容器的回收控制。自定义 `scrollController` 用于容器创建的滚动视图；使用已有滚动视图时请直接传给该视图。嵌套滚动默认只处理距容器最近的纵向滚动通知，复杂嵌套需由页面明确选择触发区域。

固定导航栏由页面放在容器外；容器内可选的 `footer` 与内容一起移动。通过 `ElasticRefreshController.refresh()` 主动刷新。一个控制器同时只能绑定一个容器；刷新期间重复调用不会重复执行任务。与地图、拖动面板等交互重叠时，应由页面划分滚动触发区域，避免截获地图和面板手势。

运动准备页目前只刷新真实设备控制器的数据；没有真实设备刷新源或刷新失败时显示失败，不伪造天气、负荷或心率更新。

成功请求按“圆弧加载 → 品牌图标 → 成功提示”过渡，品牌默认复用 `AppLoadingIndicator`，也可以传入 `brandIcon`。`completionDuration` 控制品牌过渡展示时长；`indicatorColor`、`successColor`、`successBuilder`、`errorBuilder` 和 `showSuccessIndicator` 可按页面需要配置。完成时间在真实异步回调成功时记录，动画不会伪造刷新成功。开启系统减少动画时跳过品牌等待。
