import 'package:flutter/material.dart';

import '../design_system.dart';
import '../../l10n/app_localizations_context.dart';
import 'app_reference_background.dart';

class AppReferencePage extends StatelessWidget {
  const AppReferencePage({
    required this.title,
    required this.body,
    this.trailing,
    this.footer,
    this.background,
    this.headerTopSpacing = 0,
    super.key,
  });

  final String title;
  final Widget Function(double headerInset) body;
  final Widget? trailing, footer, background;
  final double headerTopSpacing;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppHealthStyle.canvas,
    body: AppReferenceBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (background != null) IgnorePointer(child: background),
          SafeArea(
            bottom: footer == null,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    Expanded(
                      child: AppGlassScrollHeader(
                        height: 58 + headerTopSpacing,
                        topExtension: MediaQuery.paddingOf(context).top,
                        tint: AppHealthStyle.canvas,
                        header: Padding(
                          padding: EdgeInsets.only(top: headerTopSpacing),
                          child: AppPageHeader(
                            height: 58,
                            leading: IconButton(
                              tooltip: context.l10n.back,
                              icon: const AppSvgIcon(
                                AppSvgAssets.back,
                                size: 24,
                              ),
                              onPressed: () => Navigator.maybePop(context),
                            ),
                            title: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppFontFamilies.urbanist,
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            trailing: trailing,
                          ),
                        ),
                        body: body,
                      ),
                    ),
                    if (footer != null)
                      SafeArea(
                        top: false,
                        minimum: const EdgeInsets.only(bottom: 10),
                        child: footer!,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
