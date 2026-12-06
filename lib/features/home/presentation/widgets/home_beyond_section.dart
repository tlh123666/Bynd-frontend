import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../membership/presentation/pages/subscription_page.dart';
import '../../../reading/data/reading_library.dart';
import '../../../reading/data/reading_metrics.dart';
import '../../../reading/data/remote_reading_library.dart';
import '../../../reading/domain/reading_article.dart';
import '../../../reading/presentation/reading_page.dart';
import '../../application/home_controller.dart';
import '../home_reading_destination.dart';
import 'home_account_guard.dart';
import 'home_section_header.dart';

class HomeBeyondSection extends StatefulWidget {
  const HomeBeyondSection({
    required this.controller,
    this.userId,
    this.config,
    this.onDestinationSelected,
    super.key,
  });

  final HomeController controller;
  final String? userId;
  final AppConfig? config;
  final ValueChanged<int>? onDestinationSelected;

  @override
  State<HomeBeyondSection> createState() => _HomeBeyondSectionState();
}

class _HomeBeyondSectionState extends State<HomeBeyondSection> {
  Future<List<ReadingArticle>>? _library;
  String? _locale;
  bool _opened = false;
  bool _opening = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (_locale != locale) {
      _locale = locale;
      _library = _load(locale);
      _opened = false;
    }
  }

  Future<T> _remote<T>(
    String locale,
    Future<T> Function(RemoteReadingLibrary) read,
  ) async {
    final library = RemoteReadingLibrary(
      widget.config ?? AppConfig.current,
      locale,
    );
    try {
      return await read(library);
    } finally {
      library.dispose();
    }
  }

  Future<List<ReadingArticle>> _load(String locale) =>
      widget.controller.demoData
      ? ReadingLibrary.load()
      : _remote(locale, (library) => library.load());

  Future<void> _open(Widget page) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          HomeAccountGuard(controller: widget.controller, child: page),
    ),
  );

  Future<void> _openReading({required bool failed}) async {
    final locale = _locale;
    if (_opening || locale == null) return;
    setState(() {
      _opening = true;
      if (_opened || failed) _library = _load(locale);
      _opened = true;
    });
    try {
      final articles = await _library!;
      if (!mounted || locale != _locale) return;
      final controller = widget.controller;
      await _open(
        ReadingPage(
          articles: articles,
          loadArticle: (article) =>
              _remote(locale, (library) => library.article(article)),
          onDestination: (routeContext, destination) =>
              openHomeReadingDestination(
                routeContext,
                controller,
                destination,
                onDestinationSelected: widget.onDestinationSelected,
              ),
          loadMetric: (metric) => ReadingMetrics.load(
            metric,
            date: controller.now,
            userId: widget.userId,
            demo: controller.demoData,
          ),
          wrapRoute: (child) =>
              HomeAccountGuard(controller: controller, child: child),
        ),
      );
    } catch (_) {
      if (mounted) AppNotice.error(context, context.l10n.homeUnavailable);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _openSite() async {
    bool opened = false;
    try {
      opened = await launchUrl(
        Uri.https('www.byndhealth.com.br'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Keep link failures in the same UI as the rest of the feed.
    }
    if (!opened && mounted) {
      AppNotice.show(
        context,
        kind: AppNoticeKind.error,
        message: context.l10n.homeUnavailable,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final controller = widget.controller;
    return Column(
      children: [
        HomeSectionHeader(
          title: l.homeBeyond,
          iconAsset: 'assets/icons/site/home-beyond-title.svg',
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppHomeStyle.edge),
          child: Column(
            children: [
              _Promo(
                image: 'assets/images/reading/ler2-mente.webp',
                imageAlignment: const Alignment(0, .24),
                imageOpacity: .55,
                kicker: l.homePremiumKicker,
                kickerColor: AppHomeStyle.premiumAccent,
                title: l.homePremiumTitle,
                body: l.homePremiumBody,
                footer: controller.demoData ? l.homePremiumDemoPrice : '',
                action: l.homePremiumAction,
                onTap: () => _open(const SubscriptionPage()),
              ),
              const SizedBox(height: 8),
              FutureBuilder(
                future: _library,
                builder: (context, snapshot) => _Promo(
                  image: 'assets/images/reading/ler2-hrv.webp',
                  imageAlignment: const Alignment(0, .1),
                  imageOpacity: .7,
                  kicker: snapshot.hasData
                      ? l.homeReadingKicker(snapshot.data!.length)
                      : l.readingTitle,
                  title: l.homeReadingTitle,
                  body: l.homeReadingBody,
                  footer: l.homeReadingTime,
                  action: l.homeReadingAction,
                  loading: _opening,
                  onTap: () => _openReading(failed: snapshot.hasError),
                ),
              ),
              const SizedBox(height: 8),
              _Promo(
                image: 'assets/images/site-ceu.webp',
                imageAlignment: Alignment.topCenter,
                kicker: l.homeSiteKicker,
                title: l.homeSiteTitle,
                body: l.homeSiteBody,
                footer: 'byndhealth.com.br',
                action: l.homeSiteAction,
                onTap: _openSite,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Promo extends StatelessWidget {
  const _Promo({
    required this.image,
    required this.kicker,
    required this.title,
    required this.body,
    required this.footer,
    required this.action,
    required this.onTap,
    this.kickerColor = AppColors.textSecondary,
    this.imageAlignment = Alignment.center,
    this.imageOpacity = 1,
    this.loading = false,
  });
  final String image, kicker, title, body, footer, action;
  final Color kickerColor;
  final Alignment imageAlignment;
  final double imageOpacity;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
    color: AppHomeStyle.canvas,
    borderRadius: BorderRadius.circular(AppHomeStyle.radius),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: imageOpacity,
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              alignment: imageAlignment,
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppHomeStyle.canvas.withValues(alpha: .52),
                ],
              ),
            ),
          ),
        ),
        InkWell(
          onTap: loading ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 188),
            padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kicker.toUpperCase(),
                        style: AppHomeStyle.kicker.copyWith(color: kickerColor),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: AppHomeStyle.section.copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 5),
                      Text(body, style: AppHomeStyle.label),
                    ],
                  ),
                ),
                if (MediaQuery.textScalerOf(context).scale(15) > 19)
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    overflowAlignment: OverflowBarAlignment.end,
                    spacing: 8,
                    overflowSpacing: 7,
                    children: [
                      if (footer.isNotEmpty)
                        Text(footer, style: AppHomeStyle.label),
                      AppButton(
                        label: action,
                        onPressed: onTap,
                        loading: loading,
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(child: Text(footer, style: AppHomeStyle.label)),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 124,
                        child: AppButton(
                          label: action,
                          height: 48,
                          expanded: true,
                          horizontalPadding: 12,
                          onPressed: onTap,
                          loading: loading,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
