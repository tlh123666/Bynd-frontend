import 'package:html/dom.dart';
import 'package:html/parser.dart' show parseFragment;
import 'package:markdown/markdown.dart' show markdownToHtml;

import '../../../core/auth/auth_session.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../domain/reading_article.dart';
import 'reading_library.dart';

class RemoteReadingLibrary {
  RemoteReadingLibrary(AppConfig config, this.locale)
    : _api = ApiClient.configured(config: config),
      _token = AuthSession.instance.accessToken;

  final ApiClient _api;
  final String locale;
  final String? _token;

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String> query = const {},
  ]) => _api.request(
    'GET',
    path,
    queryParameters: {'locale': locale, ...query},
    requiresAuth: _token != null,
    expectedAccessToken: _token,
  );

  Future<List<ReadingArticle>> load() async {
    final bundled = await ReadingLibrary.load();
    final bySlug = {for (final item in bundled) item.id: item};
    final articles = <String, ReadingArticle>{};
    const limit = 50;
    try {
      for (var page = 1; ; page++) {
        final response = await _get(ApiEndpoints.readingPublications, {
          'type': 'article',
          'page': '$page',
          'limit': '$limit',
        });
        final items = (response['items'] as List?) ?? const [];
        for (final item in items.cast<Map<String, dynamic>>()) {
          final id = item['id'] as String;
          articles[id] = _article(item, bySlug[item['slug']]);
        }
        final total = (response['pagination'] as Map?)?['total'] as num?;
        if (items.length < limit || (total != null && page * limit >= total)) {
          return articles.values.toList(growable: false);
        }
      }
    } on ApiException catch (error) {
      final status = error.statusCode;
      if (error.code == 'account_changed' ||
          error.code == 'authentication_required' ||
          (status != null && status < 500 && status != 404)) {
        rethrow;
      }
      return bundled;
    }
  }

  ReadingArticle _article(Map<String, dynamic> json, ReadingArticle? bundled) {
    final category = json['category'] as Map?;
    final topic =
        bundled?.topic ??
        switch (category?['slug']) {
          'sono' || 'sleep' => ReadingTopic.sleep,
          'recuperacao' || 'recovery' => ReadingTopic.recovery,
          'treino' ||
          'training' ||
          'activity' ||
          'movement' => ReadingTopic.training,
          'forca' || 'strength' => ReadingTopic.strength,
          'ritmo' || 'rhythm' => ReadingTopic.rhythm,
          'ciclo' || 'cycle' || 'womens-health' => ReadingTopic.cycle,
          'mente' || 'mind' || 'stress' => ReadingTopic.mind,
          'mapa' || 'map' => ReadingTopic.map,
          'membership' => ReadingTopic.membership,
          _ => ReadingTopic.science,
        };
    final copy = ReadingCopy(
      title: json['title'] as String,
      summary: json['summary'] as String? ?? '',
      keywords: [
        ...?bundled?.copy(locale).keywords,
        if (json['searchKeywords'] case final String keywords) keywords,
      ],
      blocks: const [],
      action: bundled?.copy(locale).action ?? '',
    );
    final url = json['coverUrl'] as String?;
    final uri = url == null || url.isEmpty ? null : _api.baseUrl.resolve(url);
    return ReadingArticle(
      id: json['slug'] as String,
      publicationId: json['id'] as String,
      category: category?['name'] as String?,
      topic: topic,
      cover: bundled?.cover ?? 'assets/images/reading/ler2-hrv.webp',
      coverUrl: uri != null && (uri.scheme == 'https' || uri.scheme == 'http')
          ? uri
          : null,
      minutes: (json['estimatedReadMinutes'] as num?)?.toInt() ?? 0,
      destination: bundled?.destination,
      metric: bundled?.metric,
      portuguese: copy,
      english: copy,
    );
  }

  Future<ReadingCopy> article(ReadingArticle article) async {
    final copy = article.copy(locale);
    final id = article.publicationId;
    if (id == null) return copy;
    final response = await _get(ApiEndpoints.readingContent(id));
    final body = response['body'] as String?;
    if (body == null || body.trim().isEmpty) {
      throw const ApiException('Article content is unavailable');
    }
    return ReadingCopy(
      title: response['title'] as String? ?? copy.title,
      summary: copy.summary,
      keywords: copy.keywords,
      blocks: readingContentBlocks(body, response['contentFormat'] as String?),
      action: copy.action,
    );
  }

  void dispose() => _api.close();
}

List<ReadingBlock> readingContentBlocks(String body, String? format) {
  final html = switch (format) {
    'markdown' => markdownToHtml(body),
    'html' => body,
    _ => null,
  };
  if (html == null) {
    return [
      for (final line in body.split(RegExp(r'\n\s*\n')))
        if (line.trim().isNotEmpty)
          ReadingBlock(ReadingBlockKind.paragraph, line.trim()),
    ];
  }
  final root = parseFragment(html);
  for (final unsafe in root.querySelectorAll('script,style,iframe,template')) {
    unsafe.remove();
  }
  final blocks = <ReadingBlock>[];
  void append(Node node) {
    final tag = node is Element ? node.localName : null;
    if (const {
      'div',
      'section',
      'article',
      'ol',
      'ul',
      'main',
      'body',
    }.contains(tag)) {
      node.nodes.forEach(append);
      return;
    }
    final text = node.text?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text == null || text.isEmpty) return;
    final kind = switch (tag) {
      'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6' => ReadingBlockKind.heading,
      'blockquote' => ReadingBlockKind.quote,
      _ => ReadingBlockKind.paragraph,
    };
    blocks.add(ReadingBlock(kind, tag == 'li' ? '• $text' : text));
  }

  root.nodes.forEach(append);
  return blocks;
}
