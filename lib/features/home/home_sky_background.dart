import 'package:flutter/material.dart';

import '../../design_system/tokens/app_home_style.dart';

/// The mountain image and dark overlay are from the current Home stylesheet.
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
          stops: [0, .65, 1],
        ).createShader(bounds),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/home-azul-montanha.webp',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              color: const Color(0xD1FFFFFF),
              colorBlendMode: BlendMode.modulate,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x610E1118),
                    Color(0x1A0E1118),
                    Color(0x4010141E),
                    Color(0xCC121620),
                    AppHomeStyle.canvas,
                  ],
                  stops: [0, .2, .45, .71, 1],
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
