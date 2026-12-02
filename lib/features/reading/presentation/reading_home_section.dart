import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../data/reading_library.dart';
import '../domain/reading_article.dart';
import 'reading_article_page.dart';
import 'reading_metric_card.dart';
import 'reading_page.dart';
import 'reading_style.dart';
import 'reading_widgets.dart';

class ReadingHomeSection extends StatefulWidget {
  const ReadingHomeSection({
    required this.onDestination,
    required this.loadMetric,
    this.wrapRoute,
    super.key,
  });

  final ReadingDestinationHandler onDestination;
  final ReadingMetricLoader loadMetric;
  final Widget Function(Widget child)? wrapRoute;

  @override
  State<ReadingHomeSection> createState() => _ReadingHomeSectionState();
}

class _ReadingHomeSectionState extends State<ReadingHomeSection> {
  late Future<List<ReadingArticle>> _catalog = ReadingLibrary.load();

  void _open(Widget route) => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => widget.wrapRoute?.call(route) ?? route),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return FutureBuilder(
      future: _catalog,
      builder: (context, snapshot) {
        final articles = snapshot.data;
        if (articles == null) {
          return snapshot.hasError
              ? AppButton(
                  label: l.readingRetry,
                  onPressed: () => setState(() {
                    _catalog = ReadingLibrary.load();
                  }),
                )
              : const SizedBox.shrink();
        }
        if (articles.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 14, 8),
                child: Row(
                  children: [
                    const AppSvgIcon(
                      ReadingStyle.bookIcon,
                      size: 19,
                      color: AppColors.textPrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l.readingTitle,
                          style: ReadingStyle.section,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _open(
                        ReadingPage(
                          articles: articles,
                          onDestination: widget.onDestination,
                          loadMetric: widget.loadMetric,
                          wrapRoute: widget.wrapRoute,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        textStyle: ReadingStyle.label,
                      ),
                      label: Text(l.readingViewAll),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right, size: 14),
                    ),
                  ],
                ),
              ),
              for (final article in articles.take(2))
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    ReadingStyle.cardInset,
                    0,
                    ReadingStyle.cardInset,
                    6,
                  ),
                  child: ReadingCard(
                    article: article,
                    onTap: () => _open(
                      ReadingArticlePage(
                        article: article,
                        onDestination: widget.onDestination,
                        loadMetric: widget.loadMetric,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
