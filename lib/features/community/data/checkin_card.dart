import 'package:flutter/material.dart';

/// 群聊里的「Check-in de hoje」卡片。
///
/// 后端 `CreateGroupMessageRequest` 只有 `content` 一个正文类型，所以卡片
/// 用「可读多行文本」承载：第一行是稳定标记，后面每行 `标签 · 数值`，
/// 最后一行 `✎ 一句话`。旧客户端显示成整齐文本，新客户端解析成卡片，
/// 两端都不会丢内容，也不需要改后端表结构或迁移。
enum CheckinMetricKey { sleep, recovery, steps, workout }

extension CheckinMetricKeyX on CheckinMetricKey {
  /// 线上消息里的固定标签（葡语，与原型一致，不随 App 语言变化）。
  String get wireLabel => switch (this) {
    CheckinMetricKey.sleep => 'Sono',
    CheckinMetricKey.recovery => 'Recuperação',
    CheckinMetricKey.steps => 'Passos',
    CheckinMetricKey.workout => 'Treino',
  };

  String label(String locale) {
    final en = locale.startsWith('en');
    final zh = locale.startsWith('zh');
    return switch (this) {
      CheckinMetricKey.sleep => zh ? '睡眠' : en ? 'Sleep' : 'Sono',
      CheckinMetricKey.recovery =>
        zh ? '恢复' : en ? 'Recovery' : 'Recuperação',
      CheckinMetricKey.steps => zh ? '步数' : en ? 'Steps' : 'Passos',
      CheckinMetricKey.workout =>
        zh ? '训练' : en ? 'Workout' : 'Treino',
    };
  }

  IconData get icon => switch (this) {
    CheckinMetricKey.sleep => Icons.bedtime_outlined,
    CheckinMetricKey.recovery => Icons.architecture_rounded,
    CheckinMetricKey.steps => Icons.directions_walk_outlined,
    CheckinMetricKey.workout => Icons.fitness_center_outlined,
  };

  static CheckinMetricKey? fromWire(String label) {
    for (final key in CheckinMetricKey.values) {
      if (key.wireLabel == label) return key;
    }
    return null;
  }
}

class CheckinMetric {
  const CheckinMetric({required this.key, this.value});

  final CheckinMetricKey key;

  /// 已格式化的数值；null 表示手环今天没有这个读数，不能分享。
  final String? value;

  bool get hasValue {
    final v = value?.trim();
    return v != null && v.isNotEmpty && v != '—';
  }
}

class CommunityCheckinCard {
  const CommunityCheckinCard({required this.metrics, this.note = ''});

  static const String marker = '✓ Check-in de hoje';
  static const String separator = ' · ';
  static const String notePrefix = '✎ ';

  final List<CheckinMetric> metrics;
  final String note;

  String encode() => [
    marker,
    for (final metric in metrics)
      if (metric.hasValue)
        '${metric.key.wireLabel}$separator${metric.value!.trim()}',
    if (note.trim().isNotEmpty) '$notePrefix${note.trim()}',
  ].join('\n');

  static CommunityCheckinCard? tryParse(String content) {
    final lines = content.trim().split('\n');
    if (lines.isEmpty || lines.first.trim() != marker) return null;
    final metrics = <CheckinMetric>[];
    var note = '';
    for (final raw in lines.skip(1)) {
      final line = raw.trim();
      if (line.startsWith(notePrefix)) {
        note = line.substring(notePrefix.length).trim();
        continue;
      }
      final split = line.indexOf(separator);
      if (split <= 0) continue;
      final key = CheckinMetricKeyX.fromWire(line.substring(0, split).trim());
      if (key == null) continue;
      metrics.add(
        CheckinMetric(key: key, value: line.substring(split + separator.length)),
      );
    }
    if (metrics.isEmpty) return null;
    return CommunityCheckinCard(metrics: metrics, note: note);
  }
}
