import 'package:flutter/material.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/local_timezone.dart';
import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/home_feed.dart';
import '../../domain/home_models.dart';

class HomeNoticeCarousel extends StatefulWidget {
  const HomeNoticeCarousel({
    required this.snapshot,
    required this.demo,
    this.config,
    super.key,
  });

  final HomeSnapshot snapshot;
  final bool demo;
  final AppConfig? config;

  @override
  State<HomeNoticeCarousel> createState() => _HomeNoticeCarouselState();
}

class _HomeNoticeCarouselState extends State<HomeNoticeCarousel> {
  int _index = 0;
  bool _demoReviewed = false;

  Future<void> _review() async {
    final l = context.l10n;
    final done = await showAppContentSheet<bool>(
      context,
      (sheetContext) => ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
        children: [
          Text(l.homeDetectedActivity, style: AppHomeStyle.section),
          const SizedBox(height: 14),
          Text('${l.homeDetectedRun} · 14:10', style: AppHomeStyle.body),
          const SizedBox(height: 10),
          Text('32 min · 148 bpm', style: AppHomeStyle.title),
          const SizedBox(height: 19),
          AppButton(
            label: l.homeSave,
            onPressed: () => Navigator.pop(sheetContext, true),
          ),
        ],
      ),
    );
    if (done == true && mounted) {
      setState(() {
        _demoReviewed = true;
        _index = 0;
      });
    }
  }

  void _openAlert(HomeAlert alert) => showAppContentSheet<void>(
    context,
    (_) => _AlertDetails(
      alert: alert,
      date: widget.snapshot.date,
      demo: widget.demo,
      config: widget.config,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final alert = widget.snapshot.alert;
    final cards = <Widget>[
      if (widget.demo && !_demoReviewed)
        _NoticeCard(
          kicker: '${l.homeDetectedActivity} · 14:10',
          title: l.homeDetectedRun,
          left: '32 min',
          right: '148 bpm',
          footer: l.homeDetectedReview,
          onTap: _review,
        ),
      if (alert != null)
        _NoticeCard(
          kicker: l.homeBodyAlert,
          title: alert.title,
          footer: l.homeStatusAttention,
          onTap: () => _openAlert(alert),
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    return Column(
      children: [
        SizedBox(
          height: 122 + (scale - 1).clamp(0, 3).toDouble() * 116,
          child: cards.length == 1
              ? cards.first
              : PageView(
                  onPageChanged: (i) => setState(() => _index = i),
                  children: cards,
                ),
        ),
        if (cards.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < cards.length; i++)
                  AnimatedContainer(
                    duration: AppMotion.enabled(context)
                        ? AppMotion.homeEnter
                        : Duration.zero,
                    width: _index == i ? 15 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: _index == i
                          ? AppColors.textPrimary
                          : AppHomeStyle.divider,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.kicker,
    required this.title,
    required this.footer,
    required this.onTap,
    this.left = '',
    this.right = '',
  });

  final String kicker, title, footer, left, right;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppHomeStyle.panel,
    borderRadius: BorderRadius.circular(AppHomeStyle.radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              kicker.toUpperCase(),
              style: AppHomeStyle.kicker,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                if (left.isNotEmpty)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(left, style: AppHomeStyle.section),
                    ),
                  ),
                Expanded(
                  child: Text(
                    title,
                    style: AppHomeStyle.body,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (right.isNotEmpty)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(right, style: AppHomeStyle.section),
                    ),
                  ),
              ],
            ),
            Text(
              footer,
              style: AppHomeStyle.label,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

class _AlertDetails extends StatefulWidget {
  const _AlertDetails({
    required this.alert,
    required this.date,
    required this.demo,
    this.config,
  });
  final HomeAlert alert;
  final DateTime date;
  final bool demo;
  final AppConfig? config;

  @override
  State<_AlertDetails> createState() => _AlertDetailsState();
}

class _AlertDetailsState extends State<_AlertDetails> {
  ApiClient? _client;
  Future<Map<String, dynamic>>? _detail;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.demo || _detail != null) return;
    _client = ApiClient.configured(config: widget.config);
    _detail = _client!.request(
      'GET',
      '/me/health-data/alerts/${Uri.encodeComponent(widget.alert.id)}/detail',
      expectedAccessToken: AuthSession.instance.accessToken,
      queryParameters: {
        'statDate': homeDateKey(widget.date),
        'timezone': localIanaTimezone(),
        'locale': context.l10n.localeName,
      },
    );
  }

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _detail,
    builder: (context, snapshot) {
      final data = snapshot.data ?? const <String, dynamic>{};
      return ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
        children: [
          Text(
            data['title'] as String? ?? widget.alert.title,
            style: AppHomeStyle.section,
          ),
          if (data['subtitle'] case final String subtitle)
            Text(subtitle, style: AppHomeStyle.body),
          const SizedBox(height: 13),
          if (snapshot.connectionState == ConnectionState.waiting)
            const Center(child: AppLoadingIndicator()),
          if (snapshot.hasError)
            Text(context.l10n.homeUnavailable, style: AppHomeStyle.body),
          for (final section in homeList(data['sections'])) ...[
            Text(
              section['title'] as String? ?? '',
              style: AppHomeStyle.section,
            ),
            Text(section['body'] as String? ?? '', style: AppHomeStyle.body),
            const SizedBox(height: 14),
          ],
          if (data['disclaimer'] case final String disclaimer)
            Text(disclaimer, style: AppHomeStyle.label),
        ],
      );
    },
  );
}
