import 'dart:async';

import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_typography.dart';
import 'app_frosted_surface.dart';
import 'app_icon.dart';

enum AppNoticeKind { success, error, warning, info }

/// 可直接放进页面，也可以通过 [AppNotice.show] 显示为浮动提醒。
class AppNotice extends StatelessWidget {
  const AppNotice({
    required this.kind,
    required this.message,
    this.title,
    super.key,
  });

  final AppNoticeKind kind;
  final String message;
  final String? title;

  static final _glassToasts = Expando<OverlayEntry>();

  /// Shows the reference diary's short feedback above the active sheet.
  static void showGlassToast(BuildContext context, String message) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final previous = _glassToasts[overlay];
    previous?.remove();
    previous?.dispose();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _GlassNoticeToast(
        message: message,
        onDismiss: () {
          if (_glassToasts[overlay] != entry) return;
          _glassToasts[overlay] = null;
          entry.remove();
          entry.dispose();
        },
      ),
    );
    _glassToasts[overlay] = entry;
    overlay.insert(entry);
  }

  static void show(
    BuildContext context, {
    required AppNoticeKind kind,
    required String message,
    String? title,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        content: AppNotice(kind: kind, message: message, title: title),
      ),
    );
  }

  static void success(BuildContext context, String message, {String? title}) =>
      show(
        context,
        kind: AppNoticeKind.success,
        message: message,
        title: title,
      );

  static void error(BuildContext context, String message, {String? title}) =>
      show(context, kind: AppNoticeKind.error, message: message, title: title);

  @override
  Widget build(BuildContext context) {
    final (accent, background, icon) = switch (kind) {
      AppNoticeKind.success => (
        AppColors.success,
        AppColors.successSurface,
        AppIcons.check,
      ),
      AppNoticeKind.error => (
        AppColors.error,
        AppColors.errorSurface,
        AppIcons.error,
      ),
      AppNoticeKind.warning => (
        AppColors.warning,
        AppColors.warningSurface,
        AppIcons.warning,
      ),
      AppNoticeKind.info => (
        AppColors.info,
        AppColors.infoSurface,
        AppIcons.info,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadii.controlBorder,
          border: Border.all(color: accent, width: AppBorders.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
              ),
              child: AppIcon(icon, size: AppSizes.iconSmall, color: accent),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: AppTypography.label.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                  ],
                  Text(
                    message,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassNoticeToast extends StatefulWidget {
  const _GlassNoticeToast({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  State<_GlassNoticeToast> createState() => _GlassNoticeToastState();
}

class _GlassNoticeToastState extends State<_GlassNoticeToast> {
  late final Timer _lifetime;

  @override
  void initState() {
    super.initState();
    _lifetime = Timer(const Duration(milliseconds: 1600), widget.onDismiss);
  }

  @override
  void dispose() {
    _lifetime.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Positioned(
      left: 16,
      right: 16,
      bottom: media.viewInsets.bottom + media.padding.bottom + 96,
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppMotion.enabled(context)
                ? const Duration(milliseconds: 250)
                : Duration.zero,
            builder: (_, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: Semantics(
              liveRegion: true,
              child: AppFrostedSurface(
                fit: StackFit.loose,
                borderRadius: AppRadii.pillBorder,
                blurSigma: 14,
                saturation: 1.5,
                tintColor: AppColors.noticeGlass,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        widget.message,
                        textAlign: TextAlign.center,
                        style: AppTypography.detailBody.copyWith(fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
