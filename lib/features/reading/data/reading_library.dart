import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/reading_article.dart';

abstract final class ReadingLibrary {
  static const asset = 'assets/data/reading-library.json';

  static Future<List<ReadingArticle>> load({AssetBundle? bundle}) async {
    final items =
        jsonDecode(await (bundle ?? rootBundle).loadString(asset)) as List;
    return List.unmodifiable([
      for (final item in items)
        ReadingArticle.fromJson(item as Map<String, dynamic>),
    ]);
  }
}
