import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import 'legal_document_page.dart';

class TermsAcceptanceContent extends StatelessWidget {
  const TermsAcceptanceContent({
    required this.accepted,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final bool accepted, enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AuthDocumentLink(LegalDocument.terms, enabled: enabled),
      const Divider(height: 12, color: AppColors.glassBorderStrong),
      CheckboxListTile(
        key: const Key('auth-terms-acceptance'),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: accepted,
        onChanged: enabled ? (value) => onChanged(value ?? false) : null,
        activeColor: AppColors.textPrimary,
        checkColor: AppColors.onAction,
        title: Text(
          context.l10n.authTermsAcceptLabel,
          style: AppTypography.body.copyWith(
            fontSize: 13,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );
}
