import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_motion.dart';
import 'app_frosted_surface.dart';

enum AppNoticeKind { success, error, warning, info }

/// Shared BYND feedback, usable inline and above pages or modal sheets.
class AppNotice extends StatelessWidget {
  const AppNotice({
    required this.kind,
    required this.message,
    this.title,
    this.onDismiss,
    super.key,
  });
  final AppNoticeKind kind;
  final String message;
  final String? title;
  final VoidCallback? onDismiss;
  static final _visible = <OverlayState, OverlayEntry>{};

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
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final previous = _visible.remove(overlay);
    previous?.remove();
    previous?.dispose();
    late final OverlayEntry entry;
    void remove() {
      if (_visible[overlay] != entry) return;
      _visible.remove(overlay);
      entry.remove();
      entry.dispose();
    }

    entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _NoticeAnimation(
                  kind: kind,
                  message: message,
                  title: title,
                  onRemove: remove,
                  onDisposed: () {
                    if (_visible[overlay] == entry) _visible.remove(overlay);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _visible[overlay] = entry;
    overlay.insert(entry);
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
    final (accent, icon) = switch (kind) {
      AppNoticeKind.success => (AppColors.sage, Icons.check_rounded),
      AppNoticeKind.error => (AppColors.rose, Icons.error_outline_rounded),
      AppNoticeKind.warning => (
        const Color(0xFFE3CA94),
        Icons.warning_amber_rounded,
      ),
      AppNoticeKind.info => (AppColors.sky, Icons.info_outline_rounded),
    };
    return Semantics(
      liveRegion: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 15, 12, 15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xF22B333D), Color(0xF21A2028)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0x24FFFFFF)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .12),
                      shape: BoxShape.circle,
                      border: Border.all(color: accent.withValues(alpha: .2)),
                    ),
                    child: Icon(icon, size: 19, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title != null) ...[
                          Text(
                            title!,
                            style: const TextStyle(
                              fontFamily: AppFontFamilies.urbanist,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                        ],
                        Text(
                          message,
                          style: const TextStyle(
                            fontFamily: AppFontFamilies.urbanist,
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onDismiss != null)
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        onPressed: onDismiss,
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeAnimation extends StatefulWidget {
  const _NoticeAnimation({
    required this.kind,
    required this.message,
    required this.title,
    required this.onRemove,
    required this.onDisposed,
  });
  final AppNoticeKind kind;
  final String message;
  final String? title;
  final VoidCallback onRemove;
  final VoidCallback onDisposed;
  @override
  State<_NoticeAnimation> createState() => _NoticeAnimationState();
}

class _NoticeAnimationState extends State<_NoticeAnimation>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    reverseDuration: const Duration(milliseconds: 160),
  );
  Timer? _timer;
  bool _closing = false;
  @override
  void initState() {
    super.initState();
    _animation.forward();
    _timer = Timer(
      Duration(seconds: widget.kind == AppNoticeKind.error ? 6 : 4),
      _close,
    );
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    try {
      await _animation.reverse().orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted) widget.onRemove();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animation.dispose();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _animation,
    child: SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, -.18), end: Offset.zero)
          .animate(
            CurvedAnimation(parent: _animation, curve: Curves.easeOutCubic),
          ),
      child: GestureDetector(
        onHorizontalDragEnd: (_) => _close(),
        child: AppNotice(
          kind: widget.kind,
          message: widget.message,
          title: widget.title,
          onDismiss: _close,
        ),
      ),
    ),
  );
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
