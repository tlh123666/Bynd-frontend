import 'package:flutter/material.dart';

import '../../../../design_system/tokens/app_typography.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_location_controller.dart';
import '../localization/activity_gps_localizations.dart';

/// 运动开始前的全屏倒计时，定位等待提示保留独立的取消入口。
class ActivityCountdownView extends StatelessWidget {
  const ActivityCountdownView({
    required this.count,
    required this.goLabel,
    required this.onCancel,
    this.location,
    super.key,
  });

  final int count;
  final String goLabel;
  final ActivityLocationController? location;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // 原站顶部渐变按像素衰减，其余区域使用独立的纵向渐变。
          final fadeStop = (380 / constraints.maxHeight).clamp(0.0, 1.0);
          return DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xff182026),
                  Color(0xff151b20),
                  Color(0xff111519),
                ],
                stops: [0, .45, 1],
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: const [
                    Color.fromRGBO(44, 60, 74, .7),
                    Color.fromRGBO(36, 49, 60, .42),
                    Color.fromRGBO(28, 38, 46, .15),
                    Colors.transparent,
                  ],
                  stops: [
                    0,
                    fadeStop * 140 / 380,
                    fadeStop * 260 / 380,
                    fadeStop,
                  ],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRect(
                      child: SizedBox(
                        width: 192,
                        height: 96,
                        child: AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 450),
                          transitionBuilder: (child, animation) {
                            return AnimatedBuilder(
                              animation: animation,
                              child: child,
                              builder: (context, child) {
                                final progress = const Cubic(
                                  .7,
                                  0,
                                  .2,
                                  1,
                                ).transform(animation.value);
                                // 新数字从下方进入，旧数字向上离开。
                                final direction =
                                    animation.status == AnimationStatus.reverse
                                    ? -1.0
                                    : 1.0;
                                return FractionalTranslation(
                                  translation: Offset(
                                    0,
                                    direction * (1 - progress),
                                  ),
                                  child: child,
                                );
                              },
                            );
                          },
                          child: Center(
                            key: ValueKey(count),
                            child: Text(
                              count > 0 ? '$count' : goLabel,
                              style: TextStyle(
                                fontFamily: AppFontFamilies.urbanist,
                                fontSize: count > 0 ? 96 : 48,
                                fontWeight: FontWeight.w300,
                                height: 1,
                                color: count > 0
                                    ? const Color(0xfff4f5f7)
                                    : const Color(0xff9cc4ff),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (location != null)
                      ListenableBuilder(
                        listenable: location!,
                        builder: (context, _) => location!.hasFreshPosition
                            ? const SizedBox.shrink()
                            : Column(
                                children: [
                                  Text(
                                    activityGpsLabel(
                                      context.l10n,
                                      location!.status,
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: onCancel,
                                    child: Text(context.l10n.activityCancel),
                                  ),
                                ],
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
