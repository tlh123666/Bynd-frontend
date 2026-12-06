import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../domain/reading_article.dart';
import 'reading_style.dart';

class ReadingCard extends StatelessWidget {
  const ReadingCard({required this.article, required this.onTap, super.key});

  final ReadingArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final copy = article.copy(l10n.localeName);
    final topic = article.topicLabel(l10n.localeName);

    return AppFrostedSurface(
      fit: StackFit.loose,
      borderRadius: ReadingStyle.cardRadius,
      tintColor: AppColors.sheetGlassTint,
      blurSigma: 14,
      saturation: 1.5,
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: .55,
                heightFactor: 1,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Colors.transparent,
                      Color(0xD9FFFFFF),
                      Color(0xD9FFFFFF),
                    ],
                    stops: [0, .75, 1],
                  ).createShader(bounds),
                  child: ReadingCover(article: article),
                ),
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            shape: const RoundedRectangleBorder(
              side: BorderSide(color: AppColors.sheetGlassBorder),
              borderRadius: ReadingStyle.cardRadius,
            ),
            child: InkWell(
              borderRadius: ReadingStyle.cardRadius,
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: ReadingStyle.cardHeight,
                ),
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                copy.title,
                                style: ReadingStyle.label,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          topic,
                          style: ReadingStyle.label.copyWith(
                            color: ReadingStyle.topicColor(article.topic),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: ReadingDuration(minutes: article.minutes),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReadingCover extends StatelessWidget {
  const ReadingCover({
    required this.article,
    this.alignment = Alignment.center,
    super.key,
  });

  final ReadingArticle article;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final asset = Image.asset(
      article.cover,
      fit: BoxFit.cover,
      alignment: alignment,
    );
    final url = article.coverUrl;
    if (url == null) return asset;
    return Image.network(
      url.toString(),
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: (_, _, _) => asset,
    );
  }
}

class ReadingDuration extends StatelessWidget {
  const ReadingDuration({
    required this.minutes,
    this.compact = false,
    super.key,
  });

  final int minutes;
  final bool compact;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: '$minutes',
      style: compact
          ? ReadingStyle.number.copyWith(fontSize: 17, letterSpacing: 0)
          : ReadingStyle.number,
      children: [
        TextSpan(
          text: ' ${context.l10n.readingDurationUnit}',
          style: compact
              ? ReadingStyle.small.copyWith(
                  fontWeight: FontWeight.w300,
                  color: AppColors.textHalf,
                  letterSpacing: 0,
                )
              : ReadingStyle.label.copyWith(letterSpacing: 0),
        ),
      ],
    ),
  );
}

class ReadingScaffold extends StatelessWidget {
  const ReadingScaffold({required this.title, required this.body, super.key});

  final String title;
  final Widget Function(double inset) body;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppColors.homeCanvas,
      body: AppGlassScrollHeader(
        height: top + 56,
        header: Padding(
          padding: EdgeInsets.only(top: top),
          child: AppPageHeader(
            leading: IconButton(
              onPressed: () => Navigator.maybePop(context),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.chevron_left, size: 26),
            ),
            title: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ReadingStyle.label.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        body: body,
      ),
    );
  }
}
