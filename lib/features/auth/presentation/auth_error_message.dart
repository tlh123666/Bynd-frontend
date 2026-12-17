import 'package:flutter/material.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/login_controller.dart';

String loginErrorMessage(AppLocalizations s, LoginFailure failure) =>
    switch (failure) {
      LoginFailure.email => s.authInvalidEmail,
      LoginFailure.code => s.authInvalidCode,
      LoginFailure.expired => s.authCodeExpired,
      LoginFailure.rejected => s.authCodeRejected,
      LoginFailure.consent => s.authConsentRequired,
      LoginFailure.terms => s.authTermsRequired,
      LoginFailure.connection => s.authNetworkError,
      LoginFailure.rateLimited => s.authRateLimited,
      LoginFailure.storage => s.authStorageError,
      LoginFailure.google => s.authGoogleError,
      LoginFailure.googleConfiguration => s.authGoogleConfigurationError,
      LoginFailure.apple => s.authAppleError,
      LoginFailure.server => s.authServerError,
    };

class LoginFeedback extends StatelessWidget {
  const LoginFeedback(this.failure, {super.key});
  final LoginFailure failure;

  @override
  Widget build(BuildContext context) {
    final icon = switch (failure) {
      LoginFailure.connection => Icons.wifi_off_rounded,
      LoginFailure.expired ||
      LoginFailure.rateLimited => Icons.schedule_rounded,
      _ => Icons.info_outline_rounded,
    };
    final color = failure == LoginFailure.rateLimited
        ? AppColors.sky
        : AppColors.rose;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: .22)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loginErrorMessage(context.l10n, failure),
                style: AppTypography.body.copyWith(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
