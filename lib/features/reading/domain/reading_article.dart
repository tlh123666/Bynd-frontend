enum ReadingTopic {
  sleep('Sono', 'Sleep'),
  recovery('Recuperação', 'Recovery'),
  training('Treino', 'Training'),
  strength('Força', 'Strength'),
  science('Ciência', 'Science'),
  rhythm('Ritmo', 'Rhythm'),
  cycle('Saúde da mulher', 'Women’s health'),
  mind('Mente', 'Mind'),
  map('Mapa', 'Map'),
  membership('BYND ONE', 'BYND ONE');

  const ReadingTopic(this.pt, this.en);

  final String pt;
  final String en;

  String label(String locale) => locale.startsWith('en') ? en : pt;
}

enum ReadingDestination {
  activities,
  recovery,
  signals,
  sleep,
  cycle,
  mind,
  map,
  plan,
}

enum ReadingMetric {
  activeMinutes,
  recovery,
  hrv,
  deepSleep,
  regularity,
  restingHeartRate,
  stress,
  workouts,
}

enum ReadingBlockKind { paragraph, heading, quote }

class ReadingBlock {
  const ReadingBlock(this.kind, this.text);

  final ReadingBlockKind kind;
  final String text;
}

class ReadingCopy {
  const ReadingCopy({
    required this.title,
    required this.summary,
    required this.keywords,
    required this.blocks,
    required this.action,
  });

  factory ReadingCopy.fromJson(Map<String, dynamic> json) => ReadingCopy(
    title: json['title'] as String,
    summary: json['summary'] as String,
    keywords: List<String>.unmodifiable(
      (json['keywords'] as List).cast<String>(),
    ),
    blocks: List.unmodifiable([
      for (final row in json['blocks'] as List)
        ReadingBlock(
          ReadingBlockKind.values.byName((row as List)[0] as String),
          row[1] as String,
        ),
    ]),
    action: json['action'] as String,
  );

  final String title, summary, action;
  final List<String> keywords;
  final List<ReadingBlock> blocks;
}

class ReadingArticle {
  const ReadingArticle({
    required this.id,
    required this.topic,
    required this.cover,
    required this.minutes,
    required this.destination,
    required this.portuguese,
    required this.english,
    this.metric,
    this.publicationId,
    this.category,
    this.coverUrl,
  });

  factory ReadingArticle.fromJson(Map<String, dynamic> json) => ReadingArticle(
    id: json['id'] as String,
    topic: ReadingTopic.values.byName(json['topic'] as String),
    cover: 'assets/images/reading/${json['cover']}',
    minutes: json['minutes'] as int,
    destination: ReadingDestination.values.byName(
      json['destination'] as String,
    ),
    metric: switch (json['metric']) {
      final String name => ReadingMetric.values.byName(name),
      _ => null,
    },
    portuguese: ReadingCopy.fromJson(json['pt'] as Map<String, dynamic>),
    english: ReadingCopy.fromJson(json['en'] as Map<String, dynamic>),
  );

  final String id, cover;
  final ReadingTopic topic;
  final int minutes;
  final ReadingDestination? destination;
  final ReadingMetric? metric;
  final String? publicationId, category;
  final Uri? coverUrl;
  final ReadingCopy portuguese, english;

  String topicLabel(String locale) => category ?? topic.label(locale);

  ReadingCopy copy(String locale) =>
      locale.startsWith('en') ? english : portuguese;

  bool matches(String query, String locale) {
    final copy = this.copy(locale);
    return _fold(
      [
        copy.title,
        copy.summary,
        topicLabel(locale),
        ...copy.keywords,
      ].join(' '),
    ).contains(_fold(query.trim()));
  }
}

String _fold(String text) {
  var normalized = text.toLowerCase();
  const accents = {
    '[àáâãä]': 'a',
    '[èéêë]': 'e',
    '[ìíîï]': 'i',
    '[òóôõö]': 'o',
    '[ùúûü]': 'u',
    'ç': 'c',
    'ñ': 'n',
    r'[\u0300-\u036f]': '',
  };
  for (final entry in accents.entries) {
    normalized = normalized.replaceAll(RegExp(entry.key), entry.value);
  }
  return normalized;
}
