import 'dart:ui';

import 'package:flutter/material.dart';

/// 页面标题栏下方的磨砂层。
///
/// 单层 [BackdropFilter] 只能得到一块硬边矩形，文字滚到边界会被"切断"。Web 版
/// `cabecalho-padrao.js` 用 6 层带 mask 的模糊做渐进，Flutter 里 [ShaderMask] 包
/// [BackdropFilter] 会让模糊整个失效，所以这里改用"高度递减的多层模糊"：越靠上
/// 叠加的层数越多、模糊越强，边界是一级一级减弱而不是一刀切；最上面再压一层同色
/// 渐变，让文字在标题线附近彻底糊掉。
class AppHeaderScrim extends StatelessWidget {
  const AppHeaderScrim({required this.headerHeight, super.key});

  final double headerHeight;

  /// 由外到内：伸出标题栏的长度 + 该层的模糊半径。
  static const List<(double, double)> _layers = [
    (64, 4),
    (40, 9),
    (16, 16),
  ];

  static const double _fadeTail = 64;

  @override
  Widget build(BuildContext context) {
    // 全是 Positioned 子节点时 Stack 会塌成 0 尺寸，必须显式撑开；
    // 模糊层要越过标题线，所以不能裁。
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        for (final (tail, sigma) in _layers)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: headerHeight + tail,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: const ColoredBox(color: Color(0x01000000)),
              ),
            ),
          ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: headerHeight + _fadeTail,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xB8111519),
                  Color(0x80111519),
                  Color(0x26111519),
                  Color(0x00111519),
                ],
                stops: [0, .45, .78, 1],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
