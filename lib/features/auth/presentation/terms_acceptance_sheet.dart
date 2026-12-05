import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/widgets/app_sheet_controls.dart';
import 'legal_document_page.dart';

Future<bool> showTermsAcceptance(BuildContext context) async =>
    await showAppContentSheet<bool>(
      context,
      (_) => const _TermsAcceptanceSheet(),
      glass: true,
      heightFactor: .7,
    ) ??
    false;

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
      TextButton(
        onPressed: enabled ? () => LegalDocument.terms.open(context) : null,
        child: Text(context.l10n.authTerms),
      ),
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
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
      ),
    ],
  );
}

class _TermsAcceptanceSheet extends StatefulWidget {
  const _TermsAcceptanceSheet();

  @override
  State<_TermsAcceptanceSheet> createState() => _TermsAcceptanceSheetState();
}

class _TermsAcceptanceSheetState extends State<_TermsAcceptanceSheet> {
  bool _accepted = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppSheetHeader(title: context.l10n.authTerms),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: TermsAcceptanceContent(
            accepted: _accepted,
            onChanged: (accepted) => setState(() => _accepted = accepted),
          ),
        ),
      ),
      AppSheetSaveButton(
        label: context.l10n.authConsentAccept,
        onPressed: _accepted ? () => Navigator.of(context).pop(true) : null,
      ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(context.l10n.authConsentDecline),
      ),
      const SizedBox(height: AppSpacing.sm),
    ],
  );
}
