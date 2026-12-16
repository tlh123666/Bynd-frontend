import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../design_system/tokens/app_colors.dart';
import '../../domain/models/activity_type.dart';

/// 使用 BYND 原型的线性图形绘制活动图标；自定义项目使用传入的兜底图标。
class ActivityTypeIcon extends StatelessWidget {
  const ActivityTypeIcon({
    required this.type,
    required this.fallback,
    this.iconKey,
    this.size = 20,
    this.color = AppColors.textSecondary,
    super.key,
  });

  final ActivityType type;
  final IconData fallback;
  final String? iconKey;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final path = _paths[iconKey ?? type.iconKey ?? _legacyKey(type.id)];
    if (path != null) {
      return SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f4f5f7" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">$path</svg>',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        excludeFromSemantics: true,
      );
    }
    return Icon(fallback, size: size, color: color);
  }

  String? _legacyKey(String id) => switch (id) {
    'corrida' || 'esteira' || 'carrinho-corrida' => 'runner',
    'caminhada' ||
    'passear-cao' ||
    'carrinho-bebe' ||
    'carregar-bebe' ||
    'trajeto' => 'walking',
    'ciclismo' || 'mountain-bike' || 'spinning' || 'assault-bike' => 'bike',
    'musculacao' || 'powerlifting' || 'strongman' => 'dumbbell',
    'natacao' || 'natacao-aberta' || 'hidroginastica' => 'swimming',
    'sauna' => 'flame',
    'crossfit' => 'kettlebell',
    'trilha' => 'mountain',
    'triatlo' => 'runner',
    'futebol' => 'ball',
    'respiracao' || 'yoga' || 'yoga-quente' || 'meditacao' => 'lotus',
    'pilates' => 'stretch',
    _ => null,
  };
}

// Paths from bynd-app/src/components/{Icons,IconesAtividade}.jsx.
const _paths = {
  'runner':
      '<circle cx="14.5" cy="4.6" r="1.6" /> <path d="M7.5 9.2 11 7.6l3 1.6 1.6 2.8 2.6.6M11 7.6l-1.6 5.2 3.2 2.6-1 4.6M9.4 12.8 7.6 16l-3.1.6" />',
  'walking':
      '<circle cx="12.5" cy="4.6" r="1.6" /><path d="m10 21 1.5-5.5-2-2.5.8-4.5 2.7.4 2 3M10.3 8.5 8 10.5l-.5 3M13.5 15.5l1 5.5" />',
  'bike':
      '<circle cx="6" cy="16" r="3.5" /><circle cx="18" cy="16" r="3.5" /><path d="M6 16l4-7h5l3 7M10 9l2.5 7H6M14 6.5h2.5" />',
  'mountain': '<path d="M3 20 9.5 8l3.5 6 2-3 6 9zM8 11.5l1.5 1.5L11 11.5" />',
  'elliptical': '<path d="M6.5 4.5v6.5a5.5 5.5 0 0 0 11 0V4.5" />',
  'rowing':
      '<path d="M3 17c3 1.5 6 1.5 9 0s6-1.5 9 0M6 13.5 18 6M15.5 4.5l4 3" />',
  'snow':
      '<path d="M4 18 20 8M6 20 21 11M8 6.5a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6zM8 6.5l2 5 4-1.5" />',
  'pulse': '<path d="M3 12h4l2-5 4 10 2-5h6" />',
  'kettlebell':
      '<path d="M9 8.5a3 3 0 1 1 6 0" /><path d="M7.3 9.5h9.4l1.3 7.5a2.5 2.5 0 0 1-2.5 3H8.5a2.5 2.5 0 0 1-2.5-3z" />',
  'functional':
      '<circle cx="12" cy="4.6" r="1.6" /><path d="M14.5 8.5 11 12.5l3 1.5-2 6.5M11 12.5 8 15.5l-3 .5M12.5 7l-2 .5" />',
  'dumbbell': '<path d="M3.5 12h17M6.5 8.5v7M9 7v10M15 7v10M17.5 8.5v7" />',
  'glove':
      '<path d="M7 11V7.5A3.5 3.5 0 0 1 10.5 4h3A4.5 4.5 0 0 1 18 8.5V13a4 4 0 0 1-4 4H9.5A2.5 2.5 0 0 1 7 14.5zM7 11H5.5a1.5 1.5 0 0 0 0 3H7M9 17v3h7v-3M11 9h4" />',
  'dance':
      '<circle cx="13" cy="4.5" r="1.7" /><path d="M13 7l-1 5 3 3 1 6M12 12l-4 2-2 5M13 7.5l4 3 3-1M13 7.5 9 6 6 8" />',
  'ball':
      '<circle cx="12" cy="12" r="8.5" /><path d="M12 7.5l4 2.9-1.5 4.7h-5L8 10.4zM12 3.5v4M16 10.4l4-1.2M14.5 15.1l2.4 3.6M9.5 15.1l-2.4 3.6M8 10.4l-4-1.2" />',
  'racket':
      '<ellipse cx="14.5" cy="9.5" rx="5.5" ry="6" transform="rotate(40 14.5 9.5)" /><path d="M10.6 13.8 4 20.4M9.2 12.4l2.4 2.4" /><circle cx="5.5" cy="6" r="1.6" />',
  'surfboard':
      '<path d="M5 19C9 15 15 7 19 4c-1 4-7 11-12 16zM3 14c3 0 5 1.5 6.5 3M14 21c0-3-1-5-3-6.5" />',
  'swimming':
      '<circle cx="16.5" cy="7" r="1.6" /><path d="m6 12 4.5-3 3 2.6 2.5-1.6M3.5 16.5c2.8-1.8 5.7 1.8 8.5 0s5.7 1.8 8.5 0" />',
  'waves':
      '<path d="M4 9.5c2.7-2 5.3 2 8 0s5.3 2 8 0M4 14.5c2.7-2 5.3 2 8 0s5.3 2 8 0" />',
  'lotus':
      '<path d="M12 18.5c-3.5 0-7-2-8-5.5 3 0 5.5 1.2 8 5.5zm0 0c3.5 0 7-2 8-5.5-3 0-5.5 1.2-8 5.5zm0 0c-2-2.6-2.6-6.3 0-11 2.6 4.7 2 8.4 0 11z" />',
  'stretch':
      '<circle cx="7" cy="5.5" r="1.6" /><path d="M5 20.5 8 13l4 1.5 6.5-1.5M8 13l-.5-4.5 4 3M11.5 11.5 15 7" />',
  'flame':
      '<path d="M12 21a6 6 0 0 0 6-6c0-3.5-2.5-5.5-3.5-8.5-1 2-2 2.8-3.2 3.4C11 7.5 10 5 10 3c-3 2.5-4 6.5-4 9.5A6 6 0 0 0 12 21z" /><path d="M12 21a2.5 2.5 0 0 1-2.5-2.5c0-1.5 1.2-2.4 2.5-4 1.3 1.6 2.5 2.5 2.5 4A2.5 2.5 0 0 1 12 21z" />',
  'ice':
      '<path d="M12 3v18M4.2 7.5l15.6 9M4.2 16.5l15.6-9M9.5 4.5 12 6.5l2.5-2M9.5 19.5 12 17.5l2.5 2" />',
  'home': '<path d="M4 11 12 4l8 7M6.5 9.5V20h11V9.5M10 20v-5h4v5" />',
};
