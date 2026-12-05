import 'package:flutter/material.dart';

import '../../design_system/components/app_reference_background.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_locale_controller.dart';
import '../../l10n/app_localizations_context.dart';
import '../../l10n/language_picker_sheet.dart';
import '../auth/presentation/account_deletion_button.dart';
import '../auth/presentation/legal_document_page.dart';
import '../membership/presentation/pages/subscription_page.dart';
import '../membership/presentation/subscription_copy.dart';
import 'profile_reference_icon.dart';

class AccountSettingsPage extends StatelessWidget {
  const AccountSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final copy = SubscriptionCopy.of(context);
    final locale = AppLocaleScope.maybeOf(context);
    return Scaffold(
      body: AppReferenceBackground(
        child: SafeArea(
          child: Column(
            children: [
              ProfileReferenceHeader(
                title: context.l10n.settings,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.md,
                        bottom: AppSpacing.xs,
                      ),
                      child: Text(
                        context.l10n.account,
                        style: const TextStyle(
                          fontFamily: AppFontFamilies.urbanist,
                          fontSize: 13,
                          color: AppColors.textHalf,
                        ),
                      ),
                    ),
                    AppActionCard(
                      title: copy.t('entryTitle'),
                      description: copy.t('entrySubtitle'),
                      iconAsset: AppSvgAssets.settings,
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const SubscriptionPage(),
                        ),
                      ),
                    ),
                    const AccountDeletionButton(),
                    if (locale != null)
                      AppGradientCard(
                        onTap: () => AppFrostedModalSheet.show<void>(
                          context,
                          builder: (_) => LanguagePickerSheet(
                            selectedLocale: locale.locale,
                            onSelected: locale.setLocale,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.language, size: 20),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                context.l10n.languageMenu,
                                style: AppTypography.listItem,
                              ),
                            ),
                            const AppSvgIcon(
                              AppSvgAssets.menuNext,
                              size: 14,
                              color: AppColors.textHalf,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    for (final document in LegalDocument.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: AppGradientCard(
                          onTap: () => document.open(context),
                          child: Row(
                            children: [
                              AppSvgIcon(
                                document == LegalDocument.terms
                                    ? AppSvgAssets.diary
                                    : AppSvgAssets.privacy,
                                size: 20,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  document.title(context.l10n),
                                  style: AppTypography.listItem,
                                ),
                              ),
                              const AppSvgIcon(
                                AppSvgAssets.menuNext,
                                size: 14,
                                color: AppColors.textHalf,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
