import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../domain/reading_article.dart';
import 'reading_article_page.dart';
import 'reading_metric_card.dart';
import 'reading_style.dart';
import 'reading_widgets.dart';

class ReadingPage extends StatefulWidget {
  const ReadingPage({
    required this.articles,
    required this.onDestination,
    required this.loadMetric,
    this.wrapRoute,
    this.loadArticle,
    super.key,
  });

  final List<ReadingArticle> articles;
  final ReadingDestinationHandler onDestination;
  final ReadingMetricLoader loadMetric;
  final Widget Function(Widget child)? wrapRoute;
  final Future<ReadingCopy> Function(ReadingArticle)? loadArticle;

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  final _search = TextEditingController();
  String? _topic;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topics = {
      for (final topic in ReadingTopic.values)
        for (final article in widget.articles.where((a) => a.topic == topic))
          article.topicLabel(l10n.localeName): topic,
    };
    final results = widget.articles
        .where(
          (article) =>
              (_topic == null ||
                  _topic == article.topicLabel(l10n.localeName)) &&
              article.matches(_search.text, l10n.localeName),
        )
        .toList();

    return ReadingScaffold(
      title: l10n.readingTitle,
      body: (inset) => ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          0,
          inset + 12,
          0,
          40 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ReadingStyle.edge),
            child: TextField(
              controller: _search,
              maxLines: 1,
              textInputAction: TextInputAction.search,
              style: ReadingStyle.label.copyWith(color: AppColors.textPrimary),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.search,
                  size: 18,
                  color: AppColors.textHalf,
                ),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.readingClearSearch,
                        onPressed: () => setState(_search.clear),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                hintText: l10n.readingSearch(widget.articles.length),
                hintStyle: ReadingStyle.label.copyWith(
                  color: AppColors.textHalf,
                ),
                filled: true,
                fillColor: ReadingStyle.controlSurface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: ReadingStyle.edge),
            child: Row(
              children: [
                _chip(null, l10n.readingAll),
                for (final topic in topics.keys) ...[
                  const SizedBox(width: 6),
                  _chip(topic, topic),
                ],
              ],
            ),
          ),
          if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 34, 24, 16),
              child: Text(
                l10n.readingEmpty,
                textAlign: TextAlign.center,
                style: ReadingStyle.label,
              ),
            )
          else
            for (final topic in topics.keys)
              if (results.any(
                (article) => article.topicLabel(l10n.localeName) == topic,
              )) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 36, 20, 14),
                  child: Row(
                    children: [
                      AppSvgIcon(
                        ReadingStyle.topicIcon(topics[topic]!),
                        size: 19,
                        color: AppColors.textPrimary,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(topic, style: ReadingStyle.section),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final article in results.where(
                  (a) => a.topicLabel(l10n.localeName) == topic,
                ))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ReadingStyle.cardInset,
                      0,
                      ReadingStyle.cardInset,
                      6,
                    ),
                    child: ReadingCard(
                      article: article,
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        ReadingArticlePage.open(
                          context,
                          article: article,
                          loadMetric: widget.loadMetric,
                          onDestination: widget.onDestination,
                          wrapRoute: widget.wrapRoute,
                          loadArticle: widget.loadArticle,
                        );
                      },
                    ),
                  ),
              ],
        ],
      ),
    );
  }

  Widget _chip(String? topic, String label) {
    final selected = _topic == topic;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: selected
              ? AppColors.textPrimary
              : ReadingStyle.controlSurface,
          foregroundColor: selected
              ? AppColors.homeCanvas
              : AppColors.textSecondary,
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          shape: const StadiumBorder(),
          textStyle: ReadingStyle.small,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () => setState(() => _topic = topic),
        child: Text(label),
      ),
    );
  }
}
