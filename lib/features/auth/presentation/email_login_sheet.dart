import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/widgets/app_sheet_controls.dart';
import '../application/login_controller.dart';
import 'auth_error_message.dart';
import 'health_consent_sheet.dart';
import 'terms_acceptance_sheet.dart';

class EmailLoginSheet extends StatefulWidget {
  const EmailLoginSheet({required this.controller, super.key});
  final LoginController controller;
  @override
  State<EmailLoginSheet> createState() => _EmailLoginSheetState();
}

class _EmailLoginSheetState extends State<EmailLoginSheet> {
  late final _email = TextEditingController(text: widget.controller.email);
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  final _healthSection = GlobalKey();
  bool _consent = false;
  bool _termsAccepted = false;
  LoginController get flow => widget.controller;
  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final sent = await flow.sendCode(
      flow.step == LoginStep.code ? flow.email : _email.text,
    );
    if (!mounted || !sent) return;
    _code.clear();
    _consent = false;
    _termsAccepted = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && flow.step == LoginStep.code && !flow.busy) {
        _codeFocus.requestFocus();
      }
    });
  }

  void _verify() {
    if (flow.busy ||
        flow.codeExpired ||
        _code.text.length != 6 ||
        (flow.newUser && (!_termsAccepted || !_consent))) {
      return;
    }
    FocusScope.of(context).unfocus();
    flow.verify(_code.text, consent: _consent, termsAccepted: _termsAccepted);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: flow,
    builder: (context, _) {
      final s = context.l10n;
      final verifying = flow.step == LoginStep.code;
      final expired =
          verifying && flow.codeExpired && flow.pending != LoginAction.verify;
      final sending = flow.pending == LoginAction.send;
      final sendAgain = expired || !verifying;
      final wait = sendAgain
          ? (verifying || flow.failure == LoginFailure.rateLimited
                ? flow.resendSeconds
                : 0)
          : flow.verifySeconds;
      final ready =
          sendAgain ||
          (_code.text.length == 6 &&
              (!flow.newUser || (_termsAccepted && _consent)));
      final label = switch (flow.pending) {
        LoginAction.send => s.authSendingCode,
        LoginAction.verify => s.authCheckingCode,
        _ when wait > 0 => s.authWaitSeconds(wait),
        _ when sendAgain && flow.retrySend => s.authRetrySend,
        _ when expired => s.authResend,
        _ when !verifying => s.authSendCode,
        _ when flow.retryVerify => s.authRetryVerify,
        _ => flow.newUser ? s.authCreateAccount : s.authSignIn,
      };
      final message = flow.failure == null
          ? null
          : loginErrorMessage(s, flow.failure!);
      final fieldError =
          flow.failure == LoginFailure.email ||
          flow.failure == LoginFailure.code ||
          flow.failure == LoginFailure.rejected;
      final header = AppSheetHeader(title: s.authSignIn, canClose: !flow.busy);
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      final supporting = AppTypography.body.copyWith(
        color: AppColors.textSecondary,
      );
      final fields = Padding(
        key: const ValueKey('auth-email-sheet-fields'),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          keyboard > 0 ? AppSpacing.xs : AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (keyboard == 0) ...[
              Icon(
                verifying
                    ? Icons.mark_email_read_outlined
                    : Icons.mail_outline_rounded,
                size: AppSizes.iconLarge,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(
              verifying ? s.authCodeTitle : s.authEmailTitle,
              style: AppAuthStyle.title,
            ),
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              liveRegion: true,
              child: Text(
                verifying ? s.authCodeInstruction : s.authEmailBody,
                style: supporting,
              ),
            ),
            if (!verifying) ...[
              const SizedBox(height: AppSpacing.lg),
              AppInputField(
                key: const Key('auth-email-field'),
                controller: _email,
                label: s.authEmailLabel,
                hint: s.authEmailHint,
                error: fieldError ? message : null,
                enabled: !flow.busy,
                keyboardType: TextInputType.emailAddress,
                action: TextInputAction.send,
                autofillHints: const [AutofillHints.email],
                onChanged: (_) => flow.clearError(),
                onSubmitted: (_) => _send(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                s.authAccountHint,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                flow.email,
                textDirection: TextDirection.ltr,
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
              ),
              TextButton(
                key: const Key('auth-edit-email'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: flow.busy
                    ? null
                    : () {
                        _codeFocus.unfocus();
                        flow.editEmail();
                        _code.clear();
                        setState(() {
                          _consent = false;
                          _termsAccepted = false;
                        });
                      },
                child: Text(
                  s.authEditEmail,
                  style: const TextStyle(decoration: TextDecoration.underline),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              _CodeField(
                controller: _code,
                focus: _codeFocus,
                enabled: !flow.busy && !expired,
                error: !expired && fieldError ? message : null,
                onChanged: (_) {
                  flow.clearError();
                  setState(() {});
                },
                onSubmitted: (_) => _verify(),
              ),
              if (expired) ...[
                if (!sending)
                  LoginFeedback(
                    flow.retrySend ? flow.failure! : LoginFailure.expired,
                  ),
              ] else ...[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Text(
                    s.authSpamHint,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Center(
                  child: TextButton.icon(
                    key: const Key('auth-resend'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.action,
                      disabledForegroundColor: AppColors.textSecondary,
                    ),
                    onPressed: flow.busy || flow.resendSeconds > 0
                        ? null
                        : _send,
                    icon: Icon(
                      flow.resendSeconds > 0
                          ? Icons.schedule_rounded
                          : Icons.refresh_rounded,
                      size: 16,
                    ),
                    label: Text(
                      flow.retrySend
                          ? s.authRetrySend
                          : flow.resendSeconds > 0
                          ? s.authResendIn(flow.resendSeconds)
                          : s.authResend,
                    ),
                  ),
                ),
              ],
              if (!expired && flow.failure != null && !fieldError)
                LoginFeedback(flow.failure!),
              if (flow.newUser) ...[
                const SizedBox(height: 18),
                AppGradientCard(
                  child: TermsAcceptanceContent(
                    accepted: _termsAccepted,
                    enabled: !flow.busy,
                    onChanged: (accepted) {
                      _codeFocus.unfocus();
                      flow.clearError();
                      setState(() {
                        _termsAccepted = accepted;
                        if (!accepted) _consent = false;
                      });
                      if (accepted && _code.text.length == 6) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          final section = _healthSection.currentContext;
                          if (section == null) return;
                          Scrollable.ensureVisible(
                            section,
                            duration: AppMotion.enabled(section)
                                ? AppMotion.page
                                : Duration.zero,
                            curve: Curves.easeOutCubic,
                          );
                        });
                      }
                    },
                  ),
                ),
                if (_termsAccepted) ...[
                  const SizedBox(height: 12),
                  AppGradientCard(
                    child: HealthConsentContent(
                      key: _healthSection,
                      accepted: _consent,
                      enabled: !flow.busy,
                      onChanged: (accepted) {
                        flow.clearError();
                        setState(() => _consent = accepted);
                      },
                    ),
                  ),
                ],
              ],
            ],
            if (!verifying && flow.failure != null && !fieldError)
              LoginFeedback(flow.failure!),
          ],
        ),
      );
      final footer = SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Semantics(
          liveRegion: flow.busy,
          child: AppButton(
            key: const Key('auth-submit'),
            label: label,
            expanded: true,
            wrapLabel: true,
            loading: flow.busy,
            onPressed: flow.busy || wait > 0 || !ready
                ? null
                : sendAgain
                ? _send
                : _verify,
          ),
        ),
      );
      return PopScope(
        canPop: !flow.busy,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // A short viewport needs room for the fields as well as the actions.
              final scrollWholeForm =
                  constraints.maxHeight < 240 ||
                  (keyboard > 0 &&
                      MediaQuery.textScalerOf(context).scale(16) > 24);
              return Column(
                children: [
                  if (!scrollWholeForm) header,
                  Expanded(
                    key: const ValueKey('auth-email-sheet-scroll'),
                    child: AutofillGroup(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (scrollWholeForm) header,
                            fields,
                            if (scrollWholeForm) footer,
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!scrollWholeForm) footer,
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

// Keep one editable value so paste, autofill and keyboard navigation work
// across the entire code. Only the visual representation is segmented.
class _CodeField extends StatelessWidget {
  const _CodeField({
    required this.controller,
    required this.focus,
    required this.enabled,
    required this.error,
    required this.onChanged,
    required this.onSubmitted,
  });
  final TextEditingController controller;
  final FocusNode focus;
  final bool enabled;
  final String? error;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  static const digits = 6;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 60,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final step = (constraints.maxWidth + AppSpacing.xs) / digits;
              return Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    child: ListenableBuilder(
                      listenable: Listenable.merge([controller, focus]),
                      builder: (context, _) {
                        final value = controller.text;
                        final selection = controller.selection;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(digits, (index) {
                            final filled = index < value.length;
                            final active =
                                focus.hasFocus &&
                                selection.isValid &&
                                (selection.isCollapsed
                                    ? index ==
                                          selection.start.clamp(0, digits - 1)
                                    : index >= selection.start &&
                                          index < selection.end);
                            final accent = error == null
                                ? AppColors.textSecondary
                                : AppColors.error;
                            return Container(
                              key: ValueKey("auth-digit-$index"),
                              width: step - AppSpacing.xs,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: AppRadii.controlBorder,
                                color: active
                                    ? AppColors.glassBorder
                                    : AppColors.glass,
                                border: Border.all(
                                  color: !enabled
                                      ? AppColors.glassBorder
                                      : active || error != null
                                      ? accent
                                      : filled
                                      ? AppColors.metallic
                                      : AppColors.glassBorderStrong,
                                  width: active
                                      ? AppBorders.focused
                                      : AppBorders.hairline,
                                ),
                              ),
                              child: filled
                                  ? FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        value[index],
                                        style: AppAuthStyle.title.copyWith(
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    )
                                  : active
                                  ? Container(
                                      width: 2,
                                      height: 24,
                                      color: accent,
                                    )
                                  : null,
                            );
                          }),
                        );
                      },
                    ),
                  ),
                  Semantics(
                    label: context.l10n.authCodeLabel,
                    child: MediaQuery.withNoTextScaling(
                      child: DefaultSelectionStyle(
                        selectionColor: Colors.transparent,
                        child: TextField(
                          key: const Key('auth-code-field'),
                          autofocus: enabled,
                          controller: controller,
                          focusNode: focus,
                          enabled: enabled,
                          decoration: const InputDecoration.collapsed(
                            hintText: null,
                          ),
                          textAlignVertical: TextAlignVertical.center,
                          style: TextStyle(
                            color: Colors.transparent,
                            fontFamily: 'monospace',
                            fontSize: 20,
                            letterSpacing: step - 12,
                          ),
                          showCursor: false,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(digits),
                          ],
                          onChanged: onChanged,
                          onSubmitted: onSubmitted,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(color: AppColors.error),
              ),
            ),
          ),
      ],
    );
  }
}
