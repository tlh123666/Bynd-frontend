import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../l10n/app_localizations_context.dart';

class AccountDeletionButton extends StatefulWidget {
  const AccountDeletionButton({super.key});
  @override
  State<AccountDeletionButton> createState() => _AccountDeletionButtonState();
}

class _AccountDeletionButtonState extends State<AccountDeletionButton> {
  bool _busy = false;
  Future<void> _delete() async {
    if (_busy) return;
    final auth = AuthScope.of(context);
    final token = auth.accessToken;
    if (token == null) return;
    final s = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(s.authDeleteAccount),
          content: SingleChildScrollView(child: Text(s.authDeleteAccountBody)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(s.authDeleteCancel),
            ),
            TextButton(
              key: const Key('auth-delete-confirm'),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(s.authDeleteAccount),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final manual = await auth.deleteAccount(expectedAccessToken: token);
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              manual ? s.authAppleManualRevoke : s.authAccountDeleted,
            ),
            duration: Duration(seconds: manual ? 20 : 5),
            action: manual
                ? SnackBarAction(
                    label: s.authAppleAccessHelp,
                    onPressed: () async {
                      try {
                        await launchUrl(
                          Uri.parse('https://support.apple.com/en-us/102571'),
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (_) {}
                    },
                  )
                : null,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(s.authDeleteAccountError)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    if (auth == null || !auth.isAuthenticated) return const SizedBox.shrink();
    return TextButton.icon(
      key: const Key('auth-delete-account'),
      onPressed: _busy ? null : _delete,
      icon: const Icon(Icons.delete_outline),
      label: Text(context.l10n.authDeleteAccount),
    );
  }
}
