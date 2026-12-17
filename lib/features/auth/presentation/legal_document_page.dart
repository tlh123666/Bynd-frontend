import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../core/auth/terms_of_use.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';

enum LegalDocument {
  terms('terms-of-use-$termsOfUseVersion'),
  dataProtection('data-protection-1.0');

  const LegalDocument(this.filename);
  final String filename;

  String title(AppLocalizations strings) => switch (this) {
    terms => strings.authTerms,
    dataProtection => strings.authDataProtection,
  };

  Future<void> open(BuildContext context) => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => LegalDocumentPage(document: this)),
  );
}

class LegalDocumentPage extends StatefulWidget {
  const LegalDocumentPage({required this.document, super.key});

  final LegalDocument document;

  @override
  State<LegalDocumentPage> createState() => _LegalDocumentPageState();
}

class _LegalDocumentPageState extends State<LegalDocumentPage> {
  String get _asset => 'assets/legal/${widget.document.filename}';
  late AssetBundle _bundle;
  String? _language;
  late Future<List<String>> _content;
  bool _sharing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    final language = context.l10n.localeName.startsWith('en') ? 'en' : 'pt';
    if (_language == language && _bundle == bundle) return;
    _bundle = bundle;
    _language = language;
    _load();
  }

  void _load() {
    _content = _bundle
        .loadString('$_asset.$_language.txt')
        .then((text) => text.trim().split(RegExp(r'\r?\n\s*\r?\n')));
  }

  Future<void> _shareOriginal(BuildContext buttonContext) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final box = buttonContext.findRenderObject() as RenderBox?;
    final bounds = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      final original = await _bundle.load('$_asset.pdf');
      if (!mounted) return;
      await Printing.sharePdf(
        bytes: original.buffer.asUint8List(
          original.offsetInBytes,
          original.lengthInBytes,
        ),
        filename: 'bynd-${widget.document.filename}-pt-BR.pdf',
        bounds: bounds,
      );
    } catch (_) {
      if (mounted) AppNotice.error(context, context.l10n.authLegalFileError);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return Scaffold(
      body: AppDetailBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  AppDetailHeader(
                    title: widget.document.title(strings),
                    closeLabel: strings.back,
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: FutureBuilder<List<String>>(
                      future: _content,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(child: AppLoadingIndicator());
                        }
                        if (!snapshot.hasData) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppNotice(
                                    kind: AppNoticeKind.error,
                                    message: strings.authLegalFileError,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  AppButton(
                                    label: strings.homeRetry,
                                    onPressed: () => setState(_load),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final paragraphs = snapshot.data!;
                        return SelectionArea(
                          child: ListView.builder(
                            key: ValueKey(_language),
                            padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
                            itemCount: paragraphs.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 24),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (_language == 'en') ...[
                                        Text(
                                          strings.authLegalTranslationNote,
                                          style: AppTypography.body.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                      ],
                                      Builder(
                                        builder: (buttonContext) => AppButton(
                                          label: strings.authShareOriginalPdf,
                                          variant: AppButtonVariant.secondary,
                                          loading: _sharing,
                                          onPressed: _sharing
                                              ? null
                                              : () => _shareOriginal(
                                                  buttonContext,
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              final paragraph = paragraphs[index - 1];
                              final heading = paragraph.startsWith('## ');
                              return Padding(
                                padding: EdgeInsets.only(
                                  top: heading ? AppSpacing.sm : 0,
                                  bottom: AppSpacing.sm,
                                ),
                                child: Semantics(
                                  header: heading,
                                  child: Text(
                                    heading
                                        ? paragraph.substring(3)
                                        : paragraph,
                                    style: heading
                                        ? AppTypography.title.copyWith(
                                            fontSize: 18,
                                          )
                                        : AppTypography.body.copyWith(
                                            height: 1.55,
                                          ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthDocumentLink extends StatelessWidget {
  const AuthDocumentLink(this.document, {required this.enabled, super.key});
  final LegalDocument document;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      textStyle: AppTypography.body.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
    ),
    onPressed: enabled ? () => document.open(context) : null,
    icon: const Icon(Icons.article_outlined, size: 18),
    label: Text(document.title(context.l10n)),
  );
}
