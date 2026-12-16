import '../../../../core/network/json_read.dart';

/// `/api/v1/me/ai/memories` 的响应体（backend `dto.MemoryListData`）。
///
/// 分类是「展示主题」，与记忆的推理 type 完全独立：同一条 preference
/// 可能落在 Treino，一条 confirmed_fact 可能落在 Saúde。不要从 type 猜分类，
/// 后端给什么就显示什么。
class AtlasMemoryList {
  const AtlasMemoryList({
    this.items = const [],
    this.categories = const [],
    this.hasMore = false,
    this.nextCursor,
    this.memoryEnabled = false,
    this.settingsVersion = 0,
  });

  final List<AtlasMemory> items;
  final List<AtlasMemoryCategory> categories;

  final bool hasMore;
  final String? nextCursor;
  final bool memoryEnabled;
  final int settingsVersion;

  factory AtlasMemoryList.fromJson(Map<String, dynamic> json) {
    return AtlasMemoryList(
      items: readObjectList(json, 'items', AtlasMemory.fromJson),
      categories: readObjectList(
        json,
        'categories',
        AtlasMemoryCategory.fromJson,
      ),
      hasMore: readBool(json, 'hasMore'),
      nextCursor: readNullableString(json, 'nextCursor'),
      memoryEnabled: readBool(json, 'memoryEnabled'),
      settingsVersion: readInt(json, 'settingsVersion'),
    );
  }

  /// 六个展示分类的固定顺序，与后端 `memoryCategories` 一致。
  /// 后端即使某类为 0 也会下发 key/count，这里仍按固定顺序兜底，
  /// 免得旧后端（没有 categories 字段）时 tab 条突然消失。
  List<AtlasMemoryCategory> get categoryTabs {
    const order = [
      'routine',
      'training',
      'goals',
      'health',
      'mood',
      'personal',
    ];
    final byKey = {for (final item in categories) item.key: item};
    return [
      for (final key in order)
        byKey[key] ?? AtlasMemoryCategory(key: key, count: 0),
    ];
  }
}

class AtlasMemoryCategory {
  const AtlasMemoryCategory({required this.key, required this.count});

  final String key;
  final int count;

  factory AtlasMemoryCategory.fromJson(Map<String, dynamic> json) {
    return AtlasMemoryCategory(
      key: readString(json, 'key'),
      count: readInt(json, 'count'),
    );
  }
}

/// 一条记忆。字段与 backend `dto.MemoryData` 一一对应。
class AtlasMemory {
  const AtlasMemory({
    required this.id,
    required this.category,
    required this.title,
    required this.detail,
    required this.displayState,
    required this.since,
    required this.requiresConfirmation,
    this.source = '',
    this.content = '',
    this.version = 0,
    this.status = '',
    this.type = '',
    this.key = '',
    this.confidence = 0,
    this.conversationId,
  });

  final String id;
  final String category;
  final String title;
  final String detail;

  /// current / past / candidate / scheduled / deleted。
  /// 只有 confirmed 事实才会是 current；健康类模型推断永不自动确认。
  final String displayState;

  /// ISO 时间戳（UTC）。日期格式化交给界面按当前语言做。
  final String since;
  final bool requiresConfirmation;

  final String source;
  final String content;
  final int version;
  final String status;
  final String type;
  final String key;
  final double confidence;
  final String? conversationId;

  bool get isPast => displayState == 'past';
  bool get isCandidate => displayState == 'candidate' || requiresConfirmation;
  bool get isScheduled => displayState == 'scheduled';
  bool get isModelInferred => source == 'model_inferred';

  factory AtlasMemory.fromJson(Map<String, dynamic> json) {
    return AtlasMemory(
      id: readString(json, 'id'),
      category: readString(json, 'category'),
      title: readString(json, 'title'),
      detail: readString(json, 'detail'),
      displayState: readString(json, 'displayState'),
      since: readString(json, 'since'),
      requiresConfirmation: readBool(json, 'requiresConfirmation'),
      source: readString(json, 'source'),
      content: readString(json, 'content'),
      version: readInt(json, 'version'),
      status: readString(json, 'status'),
      type: readString(json, 'type'),
      key: readString(json, 'key'),
      confidence: readDouble(json, 'confidence'),
      conversationId: readNullableString(json, 'conversationId'),
    );
  }
}
