import 'package:flutter/material.dart';

import '../../design_system/tokens/app_home_style.dart';

/// Canyon cover and transparent fade from the home hero.
class HomeSkyBackground extends StatelessWidget {
  const HomeSkyBackground({super.key});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, .75, 1],
        ).createShader(bounds),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              AppHomeStyle.heroImage,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              color: const Color(0xD1FFFFFF),
              colorBlendMode: BlendMode.modulate,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppHomeStyle.heroVeil),
            ),
          ],
        ),
      ),
    ],
  );
}
