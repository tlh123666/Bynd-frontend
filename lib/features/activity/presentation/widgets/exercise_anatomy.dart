import 'package:flutter/material.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../design_system/design_system.dart';
import '../models/exercise_catalog_item.dart';

/// Loads exercise artwork from the authenticated exercise image endpoint.
///
/// The artwork is drawn for a dark surface but with dark fills (about #2a2e35)
/// and a 3.2px light outline, which is exactly what the design reference
/// renders. At thumbnail size that outline shrinks under a pixel, so the
/// drawing reads as a barely-there smudge on the near-black rows: measured
/// contrast is about 1.5:1 against #151110.
///
/// [artworkLift] applies `out = 1.6 * in + 30` to the colour channels only,
/// which is a monotonic curve: the outline saturates to white while the fills
/// move to a mid grey, and the shading and the muscle highlight survive. That
/// takes the thumbnail to roughly 4.6:1 without inventing a flat silhouette.
class ExerciseAnatomy extends StatelessWidget {
  /// Colour-only lift, so alpha (and therefore the transparent background) is
  /// untouched. Values are 0-255, matching `ColorFilter.matrix`.
  @visibleForTesting
  static const artworkLift = ColorFilter.matrix(<double>[
    1.6, 0, 0, 0, 30, //
    0, 1.6, 0, 0, 30, //
    0, 0, 1.6, 0, 30, //
    0, 0, 0, 1, 0, //
  ]);

  const ExerciseAnatomy({
    required this.exercise,
    this.animate = false,
    this.size,
    super.key,
  });
  final ExerciseCatalogItem exercise;
  final bool animate;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final token = AuthSession.instance.accessToken;
    if (exercise.iconUrl.trim().isEmpty || token == null || token.isEmpty) {
      return _fallbackIcon(size);
    }
    // 关闭动画或系统开启减少动态效果时，始终使用原型的静态姿势。
    final motion =
        animate &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    // 列表维持小尺寸静态图；详情使用 600px 高清素材，避免放大模糊。
    final variant = motion ? 'motion-hd' : (animate ? 'still-hd' : 'still');
    final imageKey = ValueKey<String>(
      'anatomy-${exercise.id}-${motion ? 'motion' : 'still'}',
    );
    final remoteUrl = ApiClient.configured()
        .endpoint(
          exercise.iconUrl,
          queryParameters: {
            'variant': animate
                ? variant
                : (variant == 'still' ? 'thumbnail' : variant),
          },
        )
        .toString();
    return Image.network(
      remoteUrl,
      headers: {'Authorization': 'Bearer $token'},
      key: imageKey,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true,
      // 只在图片本身有帧时套滤镜：errorBuilder 的兜底图标保持 muted 色。
      frameBuilder: (_, child, frame, _) =>
          frame == null ? child : ColorFiltered(colorFilter: artworkLift, child: child),
      errorBuilder: (_, _, _) => _fallbackIcon(size),
    );
  }

  Widget _fallbackIcon(double? size) => SizedBox(
    width: size,
    height: size,
    child: Icon(
      Icons.fitness_center,
      size: size == null ? 48 : size * .5,
      color: AppColors.textMuted,
    ),
  );
}
