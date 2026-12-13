import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../data/remote_community_repository.dart';

class GroupInviteSheet extends StatefulWidget {
  const GroupInviteSheet({
    required this.repository,
    required this.groupId,
    required this.groupName,
    super.key,
  });

  final RemoteCommunityRepository repository;
  final String groupId, groupName;

  static Future<void> show(
    BuildContext context, {
    required RemoteCommunityRepository repository,
    required String groupId,
    required String groupName,
  }) => showAppContentSheet<void>(
    context,
    (_) => GroupInviteSheet(
      repository: repository,
      groupId: groupId,
      groupName: groupName,
    ),
    heightFactor: .78,
    glass: true,
  );

  @override
  State<GroupInviteSheet> createState() => _GroupInviteSheetState();
}

class _GroupInviteSheetState extends State<GroupInviteSheet> {
  static const _contacts = MethodChannel('com.bynd/community_contacts');
  final _email = TextEditingController();
  ({String code, DateTime expiresAt})? _invite;
  bool _busy = false;
  String? _feedback;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _perform(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      await operation();
    } on ApiException catch (error) {
      if (mounted) _feedback = error.message;
    } on PlatformException {
      if (mounted) _feedback = context.l10n.homeUnavailable;
    } on MissingPluginException {
      if (mounted) _feedback = context.l10n.homeUnavailable;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showCode({bool rotate = false}) => _perform(() async {
    _invite = await widget.repository.groupInviteCode(
      widget.groupId,
      rotate: rotate,
    );
  });

  Future<void> _pickContact() => _perform(() async {
    final address = await _contacts.invokeMethod<String>('pickEmail');
    if (mounted && address != null) {
      _email.text = _email.text.trim().isEmpty
          ? address
          : '${_email.text.trim()}; $address';
    }
  });

  Set<String> _selectedEmails() => _email.text
      .trim()
      .toLowerCase()
      .split(RegExp(r'[;,\s]+'))
      .where((email) => email.isNotEmpty)
      .toSet();

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  Future<void> _inviteEmail() => _perform(() async {
    final emails = _selectedEmails();
    if (emails.isEmpty || !emails.every(_emailPattern.hasMatch)) {
      _feedback = context.l10n.communityInviteInvalidEmail;
      return;
    }
    final failed = <String>[];
    String? firstError;
    for (final email in emails) {
      if (!mounted) return;
      try {
        await widget.repository.inviteMember(widget.groupId, email);
      } on ApiException catch (error) {
        failed.add(email);
        firstError ??= error.message;
      }
    }
    if (mounted) {
      _email.text = failed.join('; ');
      _feedback = failed.isEmpty && emails.length == 1
          ? context.l10n.communityInviteSuccess
          : [
              context.l10n.communityInviteBatchResult(
                emails.length - failed.length,
                failed.length,
              ),
              ?firstError,
            ].join(' ');
    }
  });

  Future<void> _emailLink() => _perform(() async {
    final emails = _selectedEmails();
    if (emails.isEmpty || !emails.every(_emailPattern.hasMatch)) {
      _feedback = context.l10n.communityInviteInvalidEmail;
      return;
    }
    final invite = await widget.repository.groupInviteCode(widget.groupId);
    if (!mounted) return;
    _invite = invite;
    final l = context.l10n;
    final body =
        '${l.communityInviteShareText(widget.groupName, invite.code)}\n${widget.repository.groupInviteLink(invite.code)}';
    final mail = Uri(
      scheme: 'mailto',
      query:
          'bcc=${Uri.encodeComponent(emails.join(','))}'
          '&subject=${Uri.encodeComponent(l.communityInviteTitle)}'
          '&body=${Uri.encodeComponent(body)}',
    );
    if (!await launchUrl(mail, mode: LaunchMode.externalApplication) &&
        mounted) {
      _feedback = l.homeUnavailable;
    }
  });

  Future<void> _copy(String code) => _perform(() async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) _feedback = context.l10n.communityInviteCodeCopied;
  });

  Future<void> _share(BuildContext anchor, String code) => _perform(() async {
    final box = anchor.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text:
            '${context.l10n.communityInviteShareText(widget.groupName, code)}\n${widget.repository.groupInviteLink(code)}',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  });

  Future<void> _revoke() => _perform(() async {
    await widget.repository.revokeGroupInviteCode(widget.groupId);
    _invite = null;
    if (mounted) _feedback = context.l10n.communityInviteCodeRevoked;
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final invite = _invite;
    final phone =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(l.communityInviteTitle, style: AppTypography.section),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: l.close,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        Text(widget.groupName, style: AppTypography.caption),
        const Divider(height: 30),
        if (invite == null)
          OutlinedButton(
            onPressed: _busy ? null : () => _showCode(),
            child: Text(l.communityInviteShowCode),
          )
        else ...[
          SelectableText(invite.code, style: AppTypography.section),
          Text(
            l.communityInviteExpires(
              MaterialLocalizations.of(
                context,
              ).formatMediumDate(invite.expiresAt.toLocal()),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: _busy ? null : () => _copy(invite.code),
                child: Text(l.communityInviteCopyCode),
              ),
              Builder(
                builder: (anchor) => OutlinedButton(
                  onPressed: _busy ? null : () => _share(anchor, invite.code),
                  child: Text(l.communityInviteShareCode),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => _showCode(rotate: true),
                child: Text(l.communityInviteRotateCode),
              ),
              TextButton(
                onPressed: _busy ? null : _revoke,
                child: Text(l.communityInviteRevokeCode),
              ),
            ],
          ),
        ],
        const Divider(height: 30),
        if (phone)
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickContact,
            icon: const Icon(Icons.contacts_outlined),
            label: Text(l.communityInvitePickContact),
          ),
        TextField(
          controller: _email,
          enabled: !_busy,
          keyboardType: TextInputType.emailAddress,
          maxLines: 3,
          minLines: 1,
          decoration: InputDecoration(labelText: l.communityInviteEmailsHint),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _busy ? null : _inviteEmail,
          child: Text(l.communityInviteSend),
        ),
        TextButton(
          onPressed: _busy ? null : _emailLink,
          child: Text(l.communityInviteLinkByEmail),
        ),
        if (_busy) const Center(child: AppLoadingIndicator()),
        if (_feedback case final message?)
          Semantics(
            liveRegion: true,
            child: Text(message, style: AppTypography.caption),
          ),
      ],
    );
  }
}
