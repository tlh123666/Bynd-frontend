import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations_context.dart';

/// Stroke paths from the reference profile's .aji elements.
class ProfileReferenceIcon extends StatelessWidget {
  const ProfileReferenceIcon(this.icon, {super.key});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final path = icon == Icons.cake_outlined
        ? 'M4 20h16M5 20v-6h14v6M8 14v-3M12 14v-3M16 14v-3M8 8.5v-1M12 8.5v-1M16 8.5v-1'
        : icon == Icons.straighten
        ? 'M4 17 17 4l3 3L7 20zM8 13l1.5 1.5M11 10l1.5 1.5M14 7l1.5 1.5'
        : icon == Icons.monitor_weight_outlined
        ? 'M5 6h14l-1.5 13h-11zM9.5 11a2.5 2.5 0 0 1 5 0'
        : icon == Icons.calendar_today_outlined
        ? 'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4'
        : icon == Icons.schedule_outlined
        ? 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2'
        : 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4.5 20.5a7.5 7.5 0 0 1 15 0';
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="#f4f5f7" stroke-opacity=".72" '
      'stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">'
      '<path d="$path"/></svg>',
      width: 20,
      height: 20,
    );
  }
}

class ProfileReferenceGlyph extends StatelessWidget {
  const ProfileReferenceGlyph(this.kind, {super.key});
  final String kind;
  @override
  Widget build(BuildContext context) {
    final path = switch (kind) {
      'back' => 'm15 5-7 7 7 7',
      'next' => 'm9 6 6 6-6 6',
      'close' => 'm6 6 12 12M18 6 6 18',
      _ => 'm5 12 5 5 9-10',
    };
    final next = kind == 'next';
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="#f4f5f7" stroke-opacity="${next
          ? .35
          : kind == 'back'
          ? 1
          : .72}" stroke-width="${next || kind == 'check' ? 2 : 1.5}" stroke-linecap="round" stroke-linejoin="round"><path d="$path"/></svg>',
      width: next ? 14 : 24,
      height: next ? 14 : 24,
    );
  }
}

class ProfileReferenceHeader extends StatefulWidget {
  const ProfileReferenceHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.saving = false,
  });
  final String title;
  final VoidCallback? onBack;
  final bool saving;
  @override
  State<ProfileReferenceHeader> createState() => _ProfileReferenceHeaderState();
}

class _ProfileReferenceHeaderState extends State<ProfileReferenceHeader> {
  bool _closing = false;
  String get title => widget.title;
  bool get saving => widget.saving;
  void _back() {
    if (_closing || ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    widget.onBack?.call();
  }

  @override
  Widget build(BuildContext context) => AppPageHeader(
    height: AppSizes.touchTarget,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    leading: IconButton(
      tooltip: context.l10n.back,
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
      onPressed: widget.onBack == null || _closing ? null : _back,
      icon: const ProfileReferenceGlyph('back'),
    ),
    title: Text(
      title,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontFamily: AppFontFamilies.urbanist,
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
    ),
    trailing: saving
        ? const AppLoadingIndicator(size: 18, showLabel: false)
        : null,
  );
}

class ProfileReferenceAvatar extends StatelessWidget {
  const ProfileReferenceAvatar({
    super.key,
    required this.name,
    this.photo,
    this.size = 72,
  });
  final String name;
  final String? photo;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD9A88A), Color(0xFF7D5D4F)],
      ),
      image: photo?.startsWith('http') == true
          ? DecorationImage(image: NetworkImage(photo!), fit: BoxFit.cover)
          : null,
    ),
    child: photo?.startsWith('http') == true
        ? null
        : Text(
            name.trim().isEmpty
                ? 'B'
                : name.trim().characters.first.toUpperCase(),
            style: TextStyle(
              fontFamily: AppFontFamilies.urbanist,
              fontSize: size == 72 ? 30 : 48,
              fontWeight: FontWeight.w300,
              color: size == 72
                  ? const Color(0xFF1C2026)
                  : AppColors.textPrimary,
            ),
          ),
  );
}
