import 'package:shared_preferences/shared_preferences.dart';

/// 逐指标共享偏好（客户 12-01 口径：每个成员按指标选择共享内容，随时可关闭）。
///
/// **现状说明（不要对外说成已生效的服务端授权）**：后端 community 模块目前
/// 没有按指标授权接口，`GET /groups/:id/atlas` 返回的是
/// `personal_in_group_context` 的个人洞察，群目标只有集体进度。所以本类
/// 先把偏好落在本机，UI 明确标注「guardadas neste aparelho」。
/// 等后端提供 `GET/PUT /me/community/groups/:id/metric-consents` 后，
/// 只需替换 [GroupMetricConsentStore] 的实现，UI 与模型不用改。
enum GroupMetric {
  sleep('sleep'),
  recovery('recovery'),
  steps('steps'),
  workout('workout');

  const GroupMetric(this.key);

  final String key;

  static GroupMetric? fromKey(String key) {
    for (final metric in values) {
      if (metric.key == key) return metric;
    }
    return null;
  }
}

class GroupMetricConsent {
  const GroupMetricConsent(this.enabled);

  /// 默认全关：授权必须由用户主动打开，而不是默认替用户同意。
  static const none = GroupMetricConsent(<GroupMetric>{});

  final Set<GroupMetric> enabled;

  bool isEnabled(GroupMetric metric) => enabled.contains(metric);

  GroupMetricConsent toggled(GroupMetric metric) {
    final next = <GroupMetric>{...enabled};
    if (!next.remove(metric)) next.add(metric);
    return GroupMetricConsent(next);
  }

  List<String> get keys => <String>[
    for (final metric in GroupMetric.values)
      if (enabled.contains(metric)) metric.key,
  ];

  static GroupMetricConsent fromKeys(Iterable<String> keys) {
    final enabled = <GroupMetric>{};
    for (final key in keys) {
      final metric = GroupMetric.fromKey(key);
      if (metric != null) enabled.add(metric);
    }
    return GroupMetricConsent(enabled);
  }
}

/// 持久化边界。实现方需要明确告诉 UI 是否只是本机存储，
/// 避免把「本地偏好」伪装成「服务端授权」。
abstract class GroupMetricConsentStore {
  bool get isDeviceOnly;

  Future<GroupMetricConsent> load(String groupId);

  Future<void> save(String groupId, GroupMetricConsent consent);
}

class LocalGroupMetricConsentStore implements GroupMetricConsentStore {
  const LocalGroupMetricConsentStore();

  static const _prefix = 'bynd.community.metric_consent.';

  @override
  bool get isDeviceOnly => true;

  @override
  Future<GroupMetricConsent> load(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getStringList('$_prefix$groupId');
    if (keys == null) return GroupMetricConsent.none;
    return GroupMetricConsent.fromKeys(keys);
  }

  @override
  Future<void> save(String groupId, GroupMetricConsent consent) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('$_prefix$groupId', consent.keys);
  }
}

/// 测试用内存实现，也方便以后替换为远端实现时保持同一契约。
class InMemoryGroupMetricConsentStore implements GroupMetricConsentStore {
  InMemoryGroupMetricConsentStore({this.deviceOnly = true});

  final bool deviceOnly;
  final Map<String, GroupMetricConsent> _values = {};

  @override
  bool get isDeviceOnly => deviceOnly;

  @override
  Future<GroupMetricConsent> load(String groupId) async =>
      _values[groupId] ?? GroupMetricConsent.none;

  @override
  Future<void> save(String groupId, GroupMetricConsent consent) async {
    _values[groupId] = consent;
  }
}
