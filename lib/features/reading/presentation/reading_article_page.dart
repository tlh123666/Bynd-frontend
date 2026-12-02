import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../domain/reading_article.dart';
import 'reading_metric_card.dart';
import 'reading_style.dart';
import 'reading_widgets.dart';

typedef ReadingDestinationHandler =
    void Function(BuildContext context, ReadingDestination destination);

class ReadingArticlePage extends StatelessWidget {
  const ReadingArticlePage({
    required this.article,
    required this.onDestination,
    required this.loadMetric,
    super.key,
  });

  static Future<void> open(
    BuildContext context, {
    required ReadingArticle article,
    required ReadingDestinationHandler onDestination,
    required ReadingMetricLoader loadMetric,
    Widget Function(Widget child)? wrapRoute,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) {
        final page = ReadingArticlePage(
          article: article,
          loadMetric: loadMetric,
          onDestination: onDestination,
        );
        return wrapRoute?.call(page) ?? page;
      },
    ),
  );

  final ReadingArticle article;
  final ReadingDestinationHandler onDestination;
  final ReadingMetricLoader loadMetric;

  @override
  Widget build(BuildContext context) {
    final locale = context.l10n.localeName;
    final copy = article.copy(locale);
    final topic = article.topic.label(locale);
    final firstHeading = copy.blocks.indexWhere(
      (block) => block.kind == ReadingBlockKind.heading,
    );
    return ReadingScaffold(
      title: topic,
      body: (inset) => SingleChildScrollView(
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: MediaQuery.sizeOf(context).height * .92,
              child: IgnorePointer(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      article.cover,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.4),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x4D121418),
                            Color(0x0D121418),
                            Color(0xA6121418),
                            AppColors.homeCanvas,
                          ],
                          stops: [0, .2, .58, 1],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                ReadingStyle.edge,
                inset + 250,
                ReadingStyle.edge,
                40 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      topic.toUpperCase(),
                      style: ReadingStyle.small.copyWith(
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.82,
                        color: ReadingStyle.topicColor(article.topic),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      header: true,
                      child: Text(copy.title, style: ReadingStyle.title),
                    ),
                    const SizedBox(height: 12),
                    Text(copy.summary, style: ReadingStyle.summary),
                    const SizedBox(height: 14),
                    ReadingDuration(minutes: article.minutes, compact: true),
                    const SizedBox(height: 14),
                    for (final (index, block) in copy.blocks.indexed) ...[
                      if (index == firstHeading && article.metric != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 30, bottom: 4),
                          child: ReadingMetricCard(
                            metric: article.metric!,
                            load: loadMetric,
                          ),
                        ),
                      _block(block),
                    ],
                    const SizedBox(height: 36),
                    SelectionContainer.disabled(
                      child: AppFrostedSurface(
                        fit: StackFit.loose,
                        borderRadius: ReadingStyle.cardRadius,
                        tintColor: AppColors.sheetGlassTint,
                        blurSigma: 14,
                        saturation: 1.5,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () =>
                                onDestination(context, article.destination),
                            borderRadius: ReadingStyle.cardRadius,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 18,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      copy.action,
                                      style: ReadingStyle.label.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Icon(
                                    Icons.chevron_right,
                                    size: 16,
                                    color: AppColors.textHalf,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _block(ReadingBlock block) => switch (block.kind) {
    ReadingBlockKind.paragraph => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(block.text, style: ReadingStyle.paragraph),
    ),
    ReadingBlockKind.heading => Padding(
      padding: const EdgeInsets.only(top: 34),
      child: Semantics(
        header: true,
        child: Text(block.text, style: ReadingStyle.heading),
      ),
    ),
    ReadingBlockKind.quote => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 6),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.glassLow,
          borderRadius: ReadingStyle.cardRadius,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Text(
            block.text,
            style: ReadingStyle.heading.copyWith(
              fontWeight: FontWeight.w300,
              height: 1.4,
            ),
          ),
        ),
      ),
    ),
  };
}
