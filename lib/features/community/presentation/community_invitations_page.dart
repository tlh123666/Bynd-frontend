import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../data/remote_community_repository.dart';
import '../domain/community_models.dart';
import 'community_avatar.dart';
import 'group_chat_page.dart';

/// Full-screen invitation inbox. Opening or closing it never marks invitations
/// as handled; only a confirmed server response removes a row.
class CommunityInvitationsPage extends StatefulWidget {
  const CommunityInvitationsPage({
    required this.repository,
    this.invitations = const [],
    this.onChanged,
    super.key,
  });
  final RemoteCommunityRepository repository;
  final List<CommunityInvitation> invitations;
  final VoidCallback? onChanged;
  @override
  State<CommunityInvitationsPage> createState() =>
      _CommunityInvitationsPageState();
}

class _CommunityInvitationsPageState extends State<CommunityInvitationsPage> {
  late List<CommunityInvitation> _items = List.of(widget.invitations);
  final Set<String> _pending = {};
  bool _loading = false;
  bool _loadFailed = false;
  int _requestVersion = 0;
  static const _text = Color(0xFFF4F5F7), _muted = Color(0xFF93979A);
  TextStyle _font(double size, {Color color = _text}) => TextStyle(
    fontFamily: 'Urbanist',
    fontSize: size,
    height: 1.3,
    fontWeight: FontWeight.w400,
    color: color,
  );
  String _copy(String pt, String en, String zh) =>
      switch (Localizations.localeOf(context).languageCode) {
        'zh' => zh,
        'en' => en,
        _ => pt,
      };
  @override
  void initState() {
    super.initState();
    _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    final version = ++_requestVersion;
    setState(() {
      _loading = _items.isEmpty;
      _loadFailed = false;
    });
    try {
      final items = await widget.repository.listInvitations();
      if (!mounted || version != _requestVersion) return;
      final oldIds = _items.map((i) => i.id).toSet();
      if (oldIds.length != items.length ||
          items.any((i) => !oldIds.contains(i.id))) {
        widget.onChanged?.call();
      }
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || version != _requestVersion) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
      if (!silent) {
        AppNotice.show(
          context,
          kind: AppNoticeKind.error,
          message: _copy(
            'Não foi possível atualizar os convites. Tente novamente.',
            'Could not refresh invitations. Please try again.',
            '邀请暂时无法刷新，请重试',
          ),
        );
      }
    }
  }

  Future<void> _respond(CommunityInvitation invitation, bool accept) async {
    if (!_pending.add(invitation.id)) return;
    setState(() {});
    try {
      await widget.repository.respondInvitation(invitation.id, accept: accept);
    } catch (_) {
      if (mounted) {
        setState(() => _pending.remove(invitation.id));
        AppNotice.show(
          context,
          kind: AppNoticeKind.error,
          message: _copy(
            'Não foi possível responder ao convite. Tente novamente.',
            'Could not respond to the invitation. Please try again.',
            '处理邀请失败，请重试',
          ),
        );
      }
      return;
    }
    ++_requestVersion;
    widget.onChanged?.call();
    if (!mounted) return;
    setState(() {
      _pending.remove(invitation.id);
      _items.removeWhere((i) => i.id == invitation.id);
      _loading = false;
    });
    if (accept) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => GroupChatPage(
            groupId: invitation.groupId,
            groupName: invitation.groupName,
            groupAvatarUrl: invitation.groupAvatarUrl,
            repository: widget.repository,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: const Color(0xFF111519),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1B2227), Color(0xFF161B1F), Color(0xFF101417)],
          ),
        ),
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                key: const Key('community-invitations-list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  top + 76,
                  20,
                  32 + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount: _items.isEmpty ? 1 : _items.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: Color(0xFF2C3237)),
                itemBuilder: (_, index) => _items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: _loading
                              ? const AppLoadingIndicator()
                              : Text(
                                  _loadFailed
                                      ? _copy(
                                          'Não foi possível carregar os convites. Puxe para tentar novamente.',
                                          'Could not load invitations. Pull down to retry.',
                                          '邀请加载失败，下拉可重试',
                                        )
                                      : context.l10n.communityInviteNone,
                                  style: _font(14, color: _muted),
                                ),
                        ),
                      )
                    : _row(_items[index]),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: EdgeInsets.only(top: top),
                    height: top + 64,
                    color: const Color(0xD91B2227),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(context.l10n.communityInvites, style: _font(18)),
                        Positioned(
                          left: 12,
                          child: IconButton(
                            key: const Key('community-invitations-back'),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const AppSvgIcon(AppSvgAssets.back, size: 22),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(CommunityInvitation invitation) {
    final busy = _pending.contains(invitation.id);
    final who = invitation.inviterName.isEmpty
        ? _copy(
            'Você recebeu um convite',
            'You received an invitation',
            '你收到了一条邀请',
          )
        : _copy(
            '${invitation.inviterName} convidou você',
            '${invitation.inviterName} invited you',
            '${invitation.inviterName} 邀请了你',
          );
    final count = invitation.memberCount;
    final subtitle = count == null
        ? who
        : '$who · $count ${_copy('pessoas', 'people', '人')}';
    return Padding(
      key: ValueKey('invitation-${invitation.id}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CommunityAvatar(
            name: invitation.groupName,
            avatarUrl: invitation.groupAvatarUrl,
            size: 36,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_copy('Grupo', 'Group', '群组')} · ${invitation.groupName}',
                  style: _font(16),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: _font(14, color: _muted)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      key: ValueKey('invitation-decline-${invitation.id}'),
                      onPressed: busy
                          ? null
                          : () => _respond(invitation, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _text,
                        disabledForegroundColor: _muted,
                        side: const BorderSide(color: Color(0xFF30363C)),
                        minimumSize: const Size(76, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        textStyle: _font(14),
                      ),
                      child: Text(context.l10n.communityDecline),
                    ),
                    FilledButton(
                      key: ValueKey('invitation-accept-${invitation.id}'),
                      onPressed: busy ? null : () => _respond(invitation, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: _text,
                        foregroundColor: const Color(0xFF111519),
                        disabledBackgroundColor: const Color(0xFF30363C),
                        disabledForegroundColor: _muted,
                        minimumSize: const Size(74, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        textStyle: _font(14),
                      ),
                      child: Text(busy ? '…' : context.l10n.communityAccept),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
