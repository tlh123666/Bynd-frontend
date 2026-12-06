import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/home_models.dart';

class HomeDirectionHero extends StatefulWidget {
  const HomeDirectionHero({
    required this.snapshot,
    required this.minHeight,
    required this.onDirection,
    this.narrative,
    this.notices,
    super.key,
  });

  final HomeSnapshot snapshot;
  final double minHeight;
  final VoidCallback onDirection;
  final HomeNarrative? narrative;
  final Widget? notices;

  @override
  State<HomeDirectionHero> createState() => _HomeDirectionHeroState();
}

class _HomeDirectionHeroState extends State<HomeDirectionHero> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title =
        widget.narrative?.title ??
        (widget.snapshot.title.isEmpty
            ? l.homeUnknownDirection
            : widget.snapshot.title);
    final paragraphs =
        widget.narrative?.paragraphs ?? widget.snapshot.paragraphs;
    final recommendation =
        widget.narrative?.recommendation ?? widget.snapshot.recommendation;
    final body = [
      if (paragraphs.isEmpty) l.homeNoDirection else ...paragraphs,
      if (recommendation.isNotEmpty && !paragraphs.contains(recommendation))
        recommendation,
    ].join(' ');
    const previewLines = 5;
    const textInset = AppHomeStyle.gutter - AppHomeStyle.edge;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppHomeStyle.edge),
      child: LayoutBuilder(
        builder: (context, limits) {
          final measure = TextPainter(
            text: TextSpan(text: body, style: AppHomeStyle.directionBody),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: previewLines,
          )..layout(maxWidth: limits.maxWidth - textInset * 2);
          final hasMore = measure.didExceedMaxLines;
          final previewHeight = measure.height;
          final double expansionHeight;
          if (hasMore && _expanded) {
            measure.maxLines = null;
            measure.layout(maxWidth: limits.maxWidth - textInset * 2);
            expansionHeight = measure.height - previewHeight;
          } else {
            expansionHeight = 0;
          }
          measure.dispose();
          return AnimatedSize(
            alignment: Alignment.topCenter,
            duration: AppMotion.enabled(context)
                ? AppMotion.homeExpand
                : Duration.zero,
            curve: Curves.easeInOut,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: widget.minHeight + expansionHeight,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        textInset,
                        14,
                        textInset,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppHomeStyle.directionTitle),
                          const SizedBox(height: 14),
                          Text(
                            body,
                            style: AppHomeStyle.directionBody,
                            maxLines: _expanded ? null : previewLines,
                            overflow: _expanded
                                ? TextOverflow.visible
                                : TextOverflow.fade,
                          ),
                          if (hasMore)
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.only(right: 12),
                              ),
                              onPressed: () =>
                                  setState(() => _expanded = !_expanded),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _expanded ? l.homeShowLess : l.homeShowMore,
                                    style: AppHomeStyle.directionAction,
                                  ),
                                  const SizedBox(width: 5),
                                  Icon(
                                    _expanded
                                        ? Icons.expand_less_rounded
                                        : Icons.expand_more_rounded,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (widget.notices != null) ...[
                      const SizedBox(height: 26),
                      widget.notices!,
                    ],
                    if (widget.snapshot.title.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Center(
                          child: AppButton(
                            onPressed: widget.onDirection,
                            label: l.homeWhyAndWhatToDo,
                            trailingIcon: Icons.chevron_right_rounded,
                            height: 48,
                            horizontalPadding: 28,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
