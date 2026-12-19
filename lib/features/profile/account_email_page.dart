import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/auth/auth_scope.dart';
import '../../core/network/api_client.dart';
import '../../design_system/components/app_reference_page.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations_context.dart';
import '../auth/presentation/account_deletion_button.dart';

class AccountEmailPage extends StatefulWidget {
  const AccountEmailPage({super.key});

  @override
  State<AccountEmailPage> createState() => _AccountEmailPageState();
}

class _AccountEmailPageState extends State<AccountEmailPage> {
  final _email = TextEditingController();
  final _old = TextEditingController();
  final _new = TextEditingController();
  Future<String>? _current;
  String? _pendingAddress;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _current ??= AuthScope.of(context).loadAccountEmail();
  }

  @override
  void dispose() {
    _email.dispose();
    _old.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _submit(String current, {bool resend = false}) async {
    if (_busy) return;
    final auth = AuthScope.of(context);
    final l = context.l10n;
    final address = _email.text.trim().toLowerCase();
    final sending = _pendingAddress == null || resend;
    if (address == current ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address)) {
      AppNotice.error(context, l.authInvalidEmail);
      return;
    }
    if (!sending && (_old.text.length != 6 || _new.text.length != 6)) {
      AppNotice.error(context, l.authInvalidCode);
      return;
    }
    setState(() => _busy = true);
    try {
      if (sending) {
        await auth.requestAccountEmailCodes(address);
        if (!mounted) return;
        setState(() => _pendingAddress = address);
        AppNotice.success(context, l.authCodeSent);
      } else {
        await auth.changeAccountEmail(address, _old.text, _new.text);
        if (!mounted) return;
        AppNotice.success(context, l.settingsEmailSaved);
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        final existing =
            !sending && error is ApiException && error.statusCode == 409;
        AppNotice.error(
          context,
          sending
              ? l.settingsEmailSendError
              : existing
              ? l.settingsEmailConflict
              : l.authCodeRejected,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final auth = AuthScope.of(context);
    final l = context.l10n;
    final confirmed = await AppConfirmationSheet.show(
      context,
      title: l.authSignOutTitle,
      message: l.authSignOutBody,
      confirmLabel: l.authSignOutConfirm,
      cancelLabel: l.authCancel,
    );
    if (confirmed && mounted) await auth.logout();
  }

  Widget _code(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: AppGradientCard(
      child: TextField(
        controller: controller,
        enabled: !_busy,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        autofillHints: controller == _new
            ? const [AutofillHints.oneTimeCode]
            : null,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: InputDecoration(labelText: label),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_busy, child: _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final l = context.l10n;
    return AppReferencePage(
      title: l.authEmailLabel,
      body: (inset) => FutureBuilder<String>(
        future: _current,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: AppLoadingIndicator());
          }
          final current = snapshot.data;
          return ListView(
            padding: EdgeInsets.fromLTRB(16, inset + 18, 16, 24),
            children: [
              if (current == null)
                AppButton(
                  label: l.homeRetry,
                  onPressed: () => setState(
                    () => _current = AuthScope.of(context).loadAccountEmail(),
                  ),
                )
              else ...[
                AppGradientCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.settingsEmailNote, style: AppHealthStyle.small),
                      const SizedBox(height: 6),
                      Text(
                        current.isEmpty ? '—' : current,
                        style: AppTypography.listItem,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (current.isEmpty)
                  Text(l.settingsUnavailable, style: AppHealthStyle.body)
                else ...[
                  AppGradientCard(
                    child: TextField(
                      controller: _email,
                      enabled: !_busy && _pendingAddress == null,
                      autocorrect: false,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: l.authEditEmail,
                        hintText: l.authEmailHint,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(l.settingsEmailVerify, style: AppHealthStyle.small),
                  if (_pendingAddress != null) ...[
                    _code(_old, l.settingsCurrentCode),
                    _code(_new, l.settingsNewCode),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _busy
                                ? null
                                : () {
                                    _old.clear();
                                    _new.clear();
                                    setState(() => _pendingAddress = null);
                                  },
                            child: Text(l.authEditEmail),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: _busy
                                ? null
                                : () => _submit(current, resend: true),
                            child: Text(l.authSendCode),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  AppButton(
                    expanded: true,
                    loading: _busy,
                    label: _pendingAddress == null
                        ? l.authSendCode
                        : l.goalSaveChanges,
                    onPressed: _busy ? null : () => _submit(current),
                  ),
                ],
              ],
              const SizedBox(height: 28),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _busy ? null : _signOut,
                    child: Text(l.signOut),
                  ),
                  if (!_busy) const AccountDeletionButton(),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
