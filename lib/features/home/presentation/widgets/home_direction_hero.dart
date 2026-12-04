import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/home_models.dart';

class HomeDirectionHero extends StatefulWidget {
  const HomeDirectionHero({
    required this.snapshot,
    required this.viewportHeight,
    required this.onDirection,
    this.notices,
    super.key,
  });

  final HomeSnapshot snapshot;
  final double viewportHeight;
  final VoidCallback onDirection;
  final Widget? notices;

  @override
  State<HomeDirectionHero> createState() => _HomeDirectionHeroState();
}

class _HomeDirectionHeroState extends State<HomeDirectionHero> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = widget.snapshot.title.isEmpty
        ? l.homeUnknownDirection
        : widget.snapshot.title;
    final body = widget.snapshot.paragraphs.isEmpty
        ? l.homeNoDirection
        : widget.snapshot.paragraphs.join('\n\n');
    final top = (widget.viewportHeight * .13).clamp(26.0, 110.0).toDouble();
    final minHeight = math.max(340.0, widget.viewportHeight - 158);
    final previewLines = widget.viewportHeight < 735 ? 4 : 8;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppHomeStyle.gutter),
      child: LayoutBuilder(
        builder: (context, limits) {
          final measure = TextPainter(
            text: TextSpan(text: body, style: AppHomeStyle.body),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: previewLines,
          )..layout(maxWidth: limits.maxWidth);
          final hasMore = measure.didExceedMaxLines;
          measure.dispose();
          return AnimatedSize(
            alignment: Alignment.topCenter,
            duration: AppMotion.enabled(context)
                ? AppMotion.homeExpand
                : Duration.zero,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: top),
                    Text(title, style: AppHomeStyle.title),
                    const SizedBox(height: 12),
                    Text(
                      body,
                      style: AppHomeStyle.body,
                      maxLines: _expanded ? null : previewLines,
                      overflow: _expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                    ),
                    if (hasMore)
                      TextButton(
                        onPressed: () => setState(() => _expanded = !_expanded),
                        child: Text(
                          _expanded ? l.homeShowLess : l.homeShowMore,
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
                            label: l.homeDirection,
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
