import 'package:flutter/material.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/widgets/app_sheet_controls.dart';
import 'legal_document_page.dart';

Future<bool> showHealthConsent(BuildContext context) async =>
    await showAppContentSheet<bool>(
      context,
      (_) => const _HealthConsentSheet(),
      glass: true,
      heightFactor: .84,
    ) ??
    false;

class HealthConsentContent extends StatelessWidget {
  const HealthConsentContent({
    required this.accepted,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });
  final bool accepted, enabled;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.authConsentTitle,
          style: AppAuthStyle.title.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 12),
        Text(
          s.authConsentBody,
          style: AppTypography.body.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        AuthDocumentLink(LegalDocument.dataProtection, enabled: enabled),
        const Divider(height: 12, color: AppColors.glassBorderStrong),
        CheckboxListTile(
          key: const Key('auth-health-consent'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: accepted,
          onChanged: enabled ? (v) => onChanged(v ?? false) : null,
          activeColor: AppColors.textPrimary,
          checkColor: AppColors.onAction,
          title: Text(
            s.authConsentLabel,
            style: AppTypography.body.copyWith(
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _HealthConsentSheet extends StatefulWidget {
  const _HealthConsentSheet();
  @override
  State<_HealthConsentSheet> createState() => _HealthConsentSheetState();
}

class _HealthConsentSheetState extends State<_HealthConsentSheet> {
  bool _accepted = false;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final header = AppSheetHeader(title: s.authPrivacy);
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        children: [
          const Icon(Icons.shield_outlined, size: 36, color: AppColors.textPrimary),
          const SizedBox(height: 20),
          HealthConsentContent(
            accepted: _accepted,
            onChanged: (v) => setState(() => _accepted = v),
          ),
        ],
      ),
    );
    final actions = Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: s.authConsentAccept,
            expanded: true,
            wrapLabel: true,
            onPressed: _accepted ? () => Navigator.pop(context, true) : null,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.authConsentDecline),
          ),
        ],
      ),
    );
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight < 320 ||
              MediaQuery.textScalerOf(context).scale(14) > 24) {
            return SingleChildScrollView(
              child: Column(children: [header, content, actions]),
            );
          }
          return Column(
            children: [
              header,
              Expanded(child: SingleChildScrollView(child: content)),
              actions,
            ],
          );
        },
      ),
    );
  }
}
