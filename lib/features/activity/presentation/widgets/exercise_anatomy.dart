import 'package:flutter/material.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../design_system/design_system.dart';
import '../models/exercise_catalog_item.dart';

/// Loads exercise artwork from the authenticated exercise image endpoint.
///
/// The stored artwork (`exercise-anatomy/*.webp`) is a dark silhouette on a
/// transparent background (opaque pixels are about #303137), but every card and
/// list row showing it sits on a near-black surface: used as-is the contrast is
/// roughly 1.5:1 and a thumbnail is barely visible. The design reference draws
/// the same figure as a light outline on the same dark surface
/// (`stroke: #f4f5f7`), so [_artworkInk] borrows the silhouette's alpha and
/// paints it in that ink.
///
/// Drop [_artworkInk] once the stored artwork becomes a light outline: it would
/// then flatten the shading and the muscle highlight.
class ExerciseAnatomy extends StatelessWidget {
  static const _artworkInk = AppColors.textPrimary;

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
      color: _artworkInk,
      colorBlendMode: BlendMode.srcIn,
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
