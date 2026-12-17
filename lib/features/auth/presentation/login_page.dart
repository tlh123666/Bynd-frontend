import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_locale_controller.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/language_picker_sheet.dart';
import '../application/login_controller.dart';
import 'auth_error_message.dart';
import 'email_login_sheet.dart';
import 'health_consent_sheet.dart';
import 'legal_document_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({this.controller, super.key});
  final LoginController? controller;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const _images = [
    'assets/images/home-canion.webp',
    'assets/images/home-manha-lago.webp',
    'assets/images/home-noite-aurora.webp',
  ];
  LoginController? _flow;
  final _pages = PageController();
  int _photo = 0;
  bool _emailOpen = false;
  bool _consentOpen = false;
  bool _legalAgreed = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _flow ??= widget.controller ?? LoginController(AuthScope.of(context));
  }

  @override
  void dispose() {
    _pages.dispose();
    if (widget.controller == null) _flow?.dispose();
    super.dispose();
  }

  Future<void> _email() async {
    if (_flow!.busy || _emailOpen || _consentOpen || !_legalAgreed) return;
    _flow!.clearError();
    setState(() => _emailOpen = true);
    await showAppContentSheet<void>(
      context,
      (_) => EmailLoginSheet(controller: _flow!),
      glass: true,
    );
    if (mounted) {
      _flow!.clearError();
      setState(() => _emailOpen = false);
    }
  }

  Future<void> _socialSignIn(
    Future<void> Function({bool termsAccepted}) signIn,
  ) async {
    if (_flow!.busy || _emailOpen || _consentOpen || !_legalAgreed) return;
    _consentOpen = true;
    try {
      final accepted = await showHealthConsent(context);
      if (!mounted || !accepted) return;
      await signIn(termsAccepted: true);
    } finally {
      _consentOpen = false;
    }
  }

  Future<void> _language() async {
    final locale = AppLocaleScope.maybeOf(context);
    if (locale == null) return;
    await AppFrostedModalSheet.show<void>(
      context,
      builder: (_) => LanguagePickerSheet(
        selectedLocale: locale.locale,
        onSelected: locale.setLocale,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: AppColors.homeCanvas,
      resizeToAvoidBottomInset: false,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppAuthStyle.maxWidth),
          child: ListenableBuilder(
            listenable: _flow!,
            builder: (context, _) {
              final flow = _flow!, s = context.l10n;
              return Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _pages,
                    itemCount: _images.length,
                    onPageChanged: (i) => setState(() => _photo = i),
                    itemBuilder: (_, i) => Image.asset(
                      _images[i],
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppAuthStyle.backdrop,
                      ),
                    ),
                  ),
                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, viewport) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: viewport.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                20,
                                24,
                                20,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const AppSvgIcon(
                                        AppSvgAssets.logo,
                                        width: 110,
                                        height: 30,
                                        label: 'BYND',
                                      ),
                                      const Spacer(),
                                      if (AppLocaleScope.maybeOf(context) !=
                                          null)
                                        IconButton(
                                          tooltip: s.authChangeLanguage,
                                          onPressed: flow.busy
                                              ? null
                                              : _language,
                                          style: IconButton.styleFrom(
                                            backgroundColor:
                                                AppColors.noticeGlass,
                                            side: const BorderSide(
                                              color:
                                                  AppColors.glassBorderStrong,
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.language,
                                            size: 22,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const Spacer(),
                                  const SizedBox(height: 48),
                                  if (flow.auth.exitReason ==
                                          AuthExitReason.expired ||
                                      flow.auth.exitReason ==
                                          AuthExitReason.unauthorized)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 20,
                                      ),
                                      child: Text(
                                        s.authSessionExpired,
                                        style: AppTypography.body.copyWith(
                                          fontSize: 14,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    s.authWelcome,
                                    style: AppTypography.kicker.copyWith(
                                      color: AppColors.sky,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    s.authHeadline,
                                    style: AppAuthStyle.headline,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    s.authSubtitle,
                                    style: AppTypography.body.copyWith(
                                      fontSize: 15,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    children: [
                                      for (int i = 0; i < _images.length; i++)
                                        Semantics(
                                          selected: i == _photo,
                                          button: true,
                                          child: Tooltip(
                                            message: s.authBackground(
                                              i + 1,
                                              _images.length,
                                            ),
                                            child: InkWell(
                                              borderRadius: AppRadii.pillBorder,
                                              onTap: () {
                                                if (AppMotion.enabled(
                                                  context,
                                                )) {
                                                  _pages.animateToPage(
                                                    i,
                                                    duration: AppMotion.page,
                                                    curve: Curves.easeOutCubic,
                                                  );
                                                } else {
                                                  _pages.jumpToPage(i);
                                                }
                                              },
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 12,
                                                      horizontal: 4,
                                                    ),
                                                child: AnimatedContainer(
                                                  duration:
                                                      AppMotion.enabled(context)
                                                      ? AppMotion.page
                                                      : Duration.zero,
                                                  width: i == _photo ? 28 : 7,
                                                  height: 4,
                                                  decoration: BoxDecoration(
                                                    color: i == _photo
                                                        ? AppColors.textPrimary
                                                        : AppColors.textDim,
                                                    borderRadius:
                                                        AppRadii.pillBorder,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  InkWell(
                                    onTap: flow.busy
                                        ? null
                                        : () => setState(
                                            () => _legalAgreed = !_legalAgreed,
                                          ),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 36,
                                          height: 48,
                                          child: Checkbox(
                                            key: const Key(
                                              'auth-legal-consent',
                                            ),
                                            value: _legalAgreed,
                                            onChanged: flow.busy
                                                ? null
                                                : (value) => setState(
                                                    () => _legalAgreed =
                                                        value ?? false,
                                                  ),
                                            activeColor: AppColors.textPrimary,
                                            checkColor: AppColors.onAction,
                                            materialTapTargetSize:
                                                MaterialTapTargetSize
                                                    .shrinkWrap,
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            s.authLegalAgreementLabel,
                                            style: AppTypography.caption
                                                .copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  if (flow.supportsApple) ...[
                                    _SocialSignInButton(
                                      key: const Key('auth-apple-continue'),
                                      label: s.authAppleContinue,
                                      loading:
                                          flow.pending == LoginAction.apple,
                                      icon: const Center(
                                        child: CustomPaint(
                                          size: Size(20 * 25 / 31, 20),
                                          painter: AppleLogoPainter(
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                      onPressed: !flow.busy && _legalAgreed
                                          ? () =>
                                                _socialSignIn(flow.appleSignIn)
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  if (flow.supportsGoogle) ...[
                                    _SocialSignInButton(
                                      label: s.authGoogleContinue,
                                      loading:
                                          flow.pending == LoginAction.google,
                                      icon: SvgPicture.asset(
                                        'assets/icons/site/google-sign-in.svg',
                                        width: 20,
                                        height: 20,
                                      ),
                                      onPressed: !flow.busy && _legalAgreed
                                          ? () =>
                                                _socialSignIn(flow.googleSignIn)
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  AppButton(
                                    key: const Key('auth-email-continue'),
                                    label: s.authEmailContinue,
                                    trailingIcon: Icons.arrow_forward_rounded,
                                    expanded: true,
                                    wrapLabel: true,
                                    onPressed: flow.busy || !_legalAgreed
                                        ? null
                                        : _email,
                                    variant:
                                        flow.supportsGoogle ||
                                            flow.supportsApple
                                        ? AppButtonVariant.secondary
                                        : AppButtonVariant.primary,
                                  ),
                                  if (flow.failure != null && !_emailOpen)
                                    LoginFeedback(flow.failure!),
                                  const SizedBox(height: 8),
                                  Center(
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: AppSpacing.xs,
                                      children: [
                                        for (final document
                                            in LegalDocument.values)
                                          TextButton(
                                            onPressed: flow.busy
                                                ? null
                                                : () => document.open(context),
                                            style: TextButton.styleFrom(
                                              foregroundColor: AppColors.sky,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                  ),
                                              textStyle: AppTypography.caption
                                                  .copyWith(
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                            ),
                                            child: Text(document.title(s)),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _SocialSignInButton extends StatelessWidget {
  const _SocialSignInButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
    super.key,
  });

  final String label;
  final Widget icon;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        minimumSize: const Size(0, AppSizes.buttonRegular),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      onPressed: loading || onPressed == null ? null : onPressed,
      child: loading
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: AppColors.textPrimary,
                semanticsLabel: label,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(width: 20, height: 20, child: icon),
                const SizedBox(width: 12),
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    ),
  );
}
