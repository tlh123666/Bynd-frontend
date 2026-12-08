import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Keeps the title sharp while softening the scrolling content behind it.
class AppHeaderScrim extends StatelessWidget {
  const AppHeaderScrim({required this.reveal, required this.tint, super.key});

  final double reveal;
  final Color tint;

  static const _blurLevels = [1.0, 2.0, 4.0, 8.0, 14.0, 22.0];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Stack(
      fit: StackFit.expand,
      children: [
        for (final (index, target) in _blurLevels.indexed)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: constraints.maxHeight * (1 - index / 7),
            child: ClipRect(
              child: BackdropFilter(
                // Gaussian variances add where the clipped layers overlap.
                // Vary the blur directly so no Opacity layer isolates the backdrop.
                filter: _blur(index, target),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                for (final alpha in [.72, .5, .15, 0.0])
                  tint.withValues(alpha: alpha * reveal),
              ],
              stops: const [0, .5, .8, 1],
            ),
          ),
        ),
      ],
    ),
  );

  ImageFilter _blur(int index, double target) {
    final previous = index == 0 ? 0.0 : _blurLevels[index - 1];
    final sigma = reveal * math.sqrt(target * target - previous * previous);
    return ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
  }
}
