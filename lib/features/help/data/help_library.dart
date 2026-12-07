import 'dart:convert';

import 'package:flutter/services.dart';

class HelpArticle {
  const HelpArticle(this.json, {required this.group});
  final Map<String, dynamic> json;
  final HelpTopic group;

  String get id => json['id'] as String;
  List<String> _copy(bool english) =>
      (json[english ? 'en' : 'pt'] as List).cast<String>();
  String title(bool english) => _copy(english).first;
  Iterable<String> paragraphs(bool english) => _copy(english).skip(1);
  List<String> get actions =>
      (json['actions'] as List? ?? const []).cast<String>();
  bool get featureUnavailable => json['unavailable'] == true;

  bool matches(String query, bool english) {
    final copy = _searchText(
      [group.label(english), ..._copy(english)].join(' '),
    );
    return _searchText(query).split(RegExp(r'\s+')).every(copy.contains);
  }
}

class HelpTopic {
  const HelpTopic(this.json);
  final Map<String, dynamic> json;
  String get id => json['id'] as String;
  String label(bool english, {bool chip = false}) =>
      json[english
              ? 'en'
              : chip
              ? 'chip'
              : 'pt']
          as String;
  Iterable<HelpArticle> get articles => (json['articles'] as List)
      .cast<Map<String, dynamic>>()
      .map((record) => HelpArticle(record, group: this));
}

class HelpLibrary {
  HelpLibrary._(this.topics, this.chips, this.articles, this.popular);

  final List<HelpTopic> topics, chips;
  final List<HelpArticle> articles, popular;

  static HelpLibrary? _cached;

  static Future<HelpLibrary> load() async => _cached ??= await _load();

  static Future<HelpLibrary> _load() async {
    final data =
        jsonDecode(await rootBundle.loadString('assets/data/help-library.json'))
            as Map<String, dynamic>;
    final topics = [
      for (final json in (data['groups'] as List).cast<Map<String, dynamic>>())
        HelpTopic(json),
    ];
    final byTopic = {for (final topic in topics) topic.id: topic};
    final articles = [
      for (final topic in topics) ...topic.articles,
      HelpArticle(
        data['extra'] as Map<String, dynamic>,
        group: byTopic['comecando']!,
      ),
    ];
    final byId = {for (final article in articles) article.id: article};
    return HelpLibrary._(
      topics,
      [for (final id in data['topics'] as List) byTopic[id]!],
      articles,
      [for (final id in data['featured'] as List) byId[id]!],
    );
  }
}

String _searchText(String text) {
  var result = text.toLowerCase();
  const groups = ['aàáâãä', 'eèéêë', 'iìíîï', 'oòóôõö', 'uùúûü', 'cç'];
  for (final letters in groups) {
    result = result.replaceAll(RegExp('[${letters.substring(1)}]'), letters[0]);
  }
  return result.replaceAll(RegExp(r'[\u0300-\u036f]'), '').trim();
}
