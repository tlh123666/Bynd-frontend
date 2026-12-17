import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import 'activity_share_data.dart';
import 'activity_share_service.dart';
export 'activity_share_data.dart';

part 'activity_share_card.dart';

class ActivityShareSheet extends StatefulWidget {
  const ActivityShareSheet({required this.data, super.key});
  final ActivityShareData data;
  static Future<void> show(BuildContext context, ActivityShareData data) =>
      AppFrostedModalSheet.show<void>(
        context,
        maxWidth: 520,
        showHandle: true,
        constrainContentHeight: true,
        maxHeightFraction: .92,
        builder: (_) => ActivityShareSheet(data: data),
      );
  @override
  State<ActivityShareSheet> createState() => _ActivityShareSheetState();
}

class _ActivityShareSheetState extends State<ActivityShareSheet> {
  final _service = const ActivityShareService();
  final _pages = PageController();
  final _cards = List.generate(3, (_) => GlobalKey());
  int _page = 0;
  bool _transparent = false;
  bool _more = false;
  bool _busy = false;
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    final s = context.l10n;
    try {
      final bytes = await _service.capture(_cards[_page]);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await _service.share(
        bytes,
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (mounted) _message(s.activityShareFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _nativeAction(String action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final s = context.l10n;
    try {
      final bytes = await _service.capture(_cards[_page]);
      if (!mounted) return;
      final result = await _service.invokeNative(action, bytes);
      if (result == 'system_share' && mounted) {
        final box = context.findRenderObject() as RenderBox?;
        await _service.share(
          bytes,
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        );
      }
      if (result == 'system_share') return;
      if (mounted && action == 'save') _message(s.activityShareSaved);
      if (mounted && action == 'copy') _message(s.activityShareCopied);
    } on MissingPluginException {
      if (mounted) _message(s.activityShareUnavailable);
    } on PlatformException catch (error) {
      if (mounted) {
        _message(
          error.code == 'target_missing'
              ? s.activityShareTargetMissing
              : error.code == 'permission_denied'
              ? s.activitySharePermissionDenied
              : action == 'save'
              ? s.activityShareSaveFailed
              : action == 'copy'
              ? s.activityShareCopyFailed
              : s.activityShareFailed,
        );
      }
    } catch (_) {
      if (mounted) _message(s.activityShareImageFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(context.l10n.close),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final cardWidth = (width * .53).clamp(160.0, 230.0);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${widget.data.name} · ${widget.data.date}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: SizedBox(
                width: cardWidth,
                height: cardWidth * 1.34,
                child: PageView.builder(
                  controller: _pages,
                  itemCount: 3,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (_, index) => Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_transparent)
                        const CustomPaint(painter: _CheckerPainter()),
                      RepaintBoundary(
                        key: _cards[index],
                        child: _ShareCard(
                          data: widget.data,
                          transparent: _transparent,
                          template: index,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (index) => Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index == _page ? Colors.white : Colors.white30,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x22ffffff),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.activityShareRemoveBackground,
                          style: AppTypography.body,
                        ),
                        Text(
                          s.activityShareRemoveDescription,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _transparent,
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _transparent = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              s.activityShareVia,
              style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _ShareAction(
                  label: 'Instagram',
                  icon: Icons.camera_alt_outlined,
                  svg: _instagramIcon,
                  onTap: _busy ? null : () => _nativeAction('instagram'),
                ),
                _ShareAction(
                  label: 'WhatsApp',
                  icon: Icons.chat_bubble_outline,
                  svg: _whatsAppIcon,
                  onTap: _busy ? null : () => _nativeAction('whatsapp'),
                ),
                _ShareAction(
                  label: s.activityShareSave,
                  icon: Icons.download,
                  onTap: _busy ? null : () => _nativeAction('save'),
                ),
                _ShareAction(
                  label: s.activityShareOther,
                  icon: Icons.more_horiz,
                  onTap: () => setState(() => _more = !_more),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              child: _more
                  ? Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.copy, color: Colors.white),
                          title: Text(s.activityShareCopyImage),
                          onTap: _busy ? null : () => _nativeAction('copy'),
                        ),
                        const Divider(color: Colors.white12, height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.ios_share,
                            color: Colors.white,
                          ),
                          title: Text(s.activityShareMoreApps),
                          onTap: _busy ? null : _share,
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareAction extends StatelessWidget {
  const _ShareAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.svg,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final String? svg;
  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        children: [
          Material(
            color: const Color(0x22ffffff),
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 54,
              height: 54,
              child: Center(
                child: svg == null
                    ? Icon(icon, color: Colors.white)
                    : SvgPicture.string(svg!, width: 22, height: 22),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}

// 图形沿用 bynd-app 的分享入口路径。
const _instagramIcon =
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><rect x="3.5" y="3.5" width="17" height="17" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.2" cy="6.8" r=".6" fill="white"/></svg>''';
const _whatsAppIcon =
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M4 20l1.2-3.8A8 8 0 1 1 8 19.2zM9 8.5c0 3.5 3 6.5 6.5 6.5l1-1.6-2-1-1 .9a5 5 0 0 1-2.3-2.3l.9-1-1-2z"/></svg>''';
