import 'package:flutter/material.dart';

/// The reference's page gradient plus a fixed 380px blue-grey top glow.
class AppReferenceBackground extends StatelessWidget {
  const AppReferenceBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF182026), Color(0xFF151B20), Color(0xFF111519)],
        stops: [0, .45, 1],
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 380,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xB32C3C4A),
                    Color(0x6B24313C),
                    Color(0x261C262E),
                    Color(0x00000000),
                  ],
                  stops: [0, 140 / 380, 260 / 380, 1],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}
