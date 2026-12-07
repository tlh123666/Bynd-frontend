import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../design_system/components/app_reference_page.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../data/help_library.dart';

typedef OpenHelpFeature = Future<void> Function(BuildContext, String);

class HelpPage extends StatefulWidget {
  const HelpPage({required this.openFeature, this.userId, super.key});

  final OpenHelpFeature openFeature;
  final String? userId;

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final _search = TextEditingController();
  Future<HelpLibrary> _library = HelpLibrary.load();
  String? _topic;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(HelpArticle article) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => article.id == 'suporte'
            ? _HelpSupport(openFeature: widget.openFeature)
            : _HelpAnswer(
                article: article,
                openFeature: widget.openFeature,
                userId: widget.userId,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final english = Localizations.localeOf(context).languageCode == 'en';
    return AppReferencePage(
      title: l.help,
      body: (inset) => FutureBuilder<HelpLibrary>(
        future: _library,
        builder: (context, snapshot) {
          final library = snapshot.data;
          if (library == null) {
            return Center(
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.helpLoadError, style: AppHealthStyle.body),
                        const SizedBox(height: 12),
                        AppGlassPill(
                          label: l.homeRetry,
                          onPressed: () => setState(() {
                            _library = HelpLibrary.load();
                          }),
                        ),
                      ],
                    )
                  : const AppLoadingIndicator(),
            );
          }
          final query = _search.text.trim();
          final results = query.isEmpty
              ? const <HelpArticle>[]
              : library.articles
                    .where((article) => article.matches(query, english))
                    .toList();
          return ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(16, inset + 8, 16, 60),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  style: AppHealthStyle.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l.readingClearSearch,
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () => setState(_search.clear),
                          ),
                    hintText: l.helpSearch(library.articles.length - 1),
                    filled: true,
                    fillColor: AppColors.glassLow,
                    isDense: true,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              if (query.isEmpty) ...[
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    spacing: 6,
                    children: [
                      _chip(null, l.helpAll),
                      for (final topic in library.chips)
                        _chip(topic.id, topic.label(english, chip: true)),
                    ],
                  ),
                ),
                if (_topic == null) ...[
                  _title(l.helpPopular, Icons.star_border),
                  _rows(library.popular, english),
                ],
                for (final topic in library.topics.where(
                  (item) => _topic == null || item.id == _topic,
                )) ...[
                  _title(topic.label(english), _topicIcon(topic.id)),
                  _rows(topic.articles, english),
                ],
              ] else if (results.isEmpty) ...[
                const SizedBox(height: 24),
                Text(l.helpNoResults(query), style: AppHealthStyle.body),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) =>
                          _HelpSupport(openFeature: widget.openFeature),
                    ),
                  ),
                  child: Text(l.helpSupport),
                ),
              ] else ...[
                _title(l.helpResults(results.length), null),
                _rows(results, english, showTopic: true),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String? id, String label) {
    final selected = _topic == id;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: () => setState(() => _topic = selected ? null : id),
        style: TextButton.styleFrom(
          foregroundColor: selected
              ? AppColors.onAction
              : AppColors.textSecondary,
          backgroundColor: selected
              ? AppColors.textPrimary
              : AppColors.glassLow,
          minimumSize: const Size(0, 34),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontFamily: AppFontFamilies.urbanist,
          ),
        ),
      ),
    );
  }

  Widget _title(String title, IconData? icon) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 32, 6, 10),
    child: Row(
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AppHealthStyle.section),
          ),
        ),
      ],
    ),
  );

  Widget _rows(
    Iterable<HelpArticle> articles,
    bool english, {
    bool showTopic = false,
  }) {
    final entries = articles.toList(growable: false);
    return AppGradientCard(
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (final (index, article) in entries.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: AppHealthStyle.divider),
            ListTile(
              minTileHeight: 52,
              contentPadding: EdgeInsets.zero,
              title: Text(
                article.title(english),
                style: AppHealthStyle.body.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: showTopic
                  ? Text(
                      article.group.label(english),
                      style: AppHealthStyle.small,
                    )
                  : null,
              trailing: const AppSvgIcon(
                AppSvgAssets.menuNext,
                size: 14,
                color: AppColors.textMuted,
              ),
              onTap: () => _open(article),
            ),
          ],
        ],
      ),
    );
  }
}

IconData _topicIcon(String key) => switch (key) {
  'comecando' || 'pulseira' => Icons.watch_outlined,
  'sono' => Icons.bedtime_outlined,
  'rec' => Icons.bolt_outlined,
  'coracao' => Icons.favorite_border,
  'mente' => Icons.air,
  'atv' => Icons.directions_run,
  'metab' => Icons.restaurant_outlined,
  'ciclo' => Icons.event_outlined,
  'idade' => Icons.science_outlined,
  'diario' => Icons.article_outlined,
  'viagem' => Icons.flight_outlined,
  'atlas' => Icons.auto_awesome_outlined,
  'com' => Icons.people_outline,
  'conta' => Icons.person_outline,
  _ => Icons.chat_bubble_outline,
};

class _HelpAnswer extends StatefulWidget {
  const _HelpAnswer({
    required this.article,
    required this.openFeature,
    this.userId,
  });

  final HelpArticle article;
  final OpenHelpFeature openFeature;
  final String? userId;

  @override
  State<_HelpAnswer> createState() => _HelpAnswerState();
}

class _HelpAnswerState extends State<_HelpAnswer> {
  bool? _vote;
  bool _ready = false;
  String get _key =>
      'help.vote.v1.${widget.userId ?? 'guest'}.${widget.article.id}';

  @override
  void initState() {
    super.initState();
    _readVote();
  }

  Future<void> _readVote() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (mounted) setState(() => _vote = preferences.getBool(_key));
    } catch (_) {
      // A local feedback read never prevents the article from opening.
    } finally {
      if (mounted) setState(() => _ready = true);
    }
  }

  Future<void> _sendVote(bool vote) async {
    setState(() => _vote = vote);
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!await preferences.setBool(_key, vote)) {
        throw StateError('Help feedback could not be saved');
      }
    } catch (_) {
      if (mounted) setState(() => _vote = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final article = widget.article;
    final english = Localizations.localeOf(context).languageCode == 'en';
    return AppReferencePage(
      title: l.help,
      body: (inset) => ListView(
        padding: EdgeInsets.fromLTRB(22, inset + 14, 22, 60),
        children: [
          Text(article.group.label(english), style: AppHealthStyle.small),
          const SizedBox(height: 6),
          Text(article.title(english), style: AppHealthStyle.title),
          const SizedBox(height: 10),
          for (final paragraph in article.paragraphs(english))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(paragraph, style: AppHealthStyle.body),
            ),
          if (article.featureUnavailable)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AppNotice(
                kind: AppNoticeKind.info,
                message: l.helpFeatureUnavailable,
              ),
            ),
          for (final action in article.actions)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: AppButton(
                  label: l.helpOpen(_featureLabel(context, action)),
                  onPressed: () => widget.openFeature(context, action),
                ),
              ),
            ),
          const SizedBox(height: 22),
          if (_ready)
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _vote == null ? l.helpHelpful : l.helpThanks,
                  style: AppHealthStyle.small,
                ),
                if (_vote == null) ...[
                  TextButton(
                    onPressed: () => _sendVote(true),
                    child: Text(l.helpYes),
                  ),
                  TextButton(
                    onPressed: () => _sendVote(false),
                    child: Text(l.helpNo),
                  ),
                ] else if (_vote == false)
                  TextButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) =>
                            _HelpSupport(openFeature: widget.openFeature),
                      ),
                    ),
                    child: Text(l.helpSupport),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

String _featureLabel(BuildContext context, String action) {
  final l = context.l10n;
  return switch (action) {
    'device' => l.homeOpenDevice,
    'sleep' => l.goalMetricSleep,
    'heart' => l.healthGroupHeartBody,
    'ppg' => 'PPG',
    'ppg-history' => l.helpPPGHistory,
    'band-wrist' => l.helpOpenBandWrist,
    'band-vibration' => l.helpOpenBandVibration,
    'firmware' => l.settingsBandVersion,
    'body-alert' => l.homeBodyAlert,
    'account-email' => l.helpOpenEmail,
    'recovery' => l.goalMetricRecovery,
    'energy' => l.healthGroupEnergy,
    'steps' => l.stepsTitle,
    'breathe' => AppQuickAction.breathe.localizedLabel(l).replaceAll('\n', ' '),
    'activity' => l.activities,
    'diary' => l.diary,
    'metabolism' => l.metTitle,
    'rhythm' => l.rhythmTitle,
    'cycle' => l.goalCycleName,
    'goals' => l.goals,
    'map' => l.atlas,
    'trip' => l.homeTrip,
    'membership' => 'BYND ONE',
    'settings' => l.settings,
    'community' => l.community,
    _ => l.help,
  };
}

class _HelpSupport extends StatelessWidget {
  const _HelpSupport({required this.openFeature});
  final OpenHelpFeature openFeature;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppReferencePage(
      title: l.helpTalk,
      body: (inset) => ListView(
        padding: EdgeInsets.fromLTRB(22, inset + 14, 22, 40),
        children: [
          Text(l.helpAtlasIntro, style: AppHealthStyle.body),
          const SizedBox(height: 30),
          Align(
            child: AppButton(
              label: l.helpAskAtlas,
              onPressed: () => openFeature(context, 'support'),
            ),
          ),
        ],
      ),
    );
  }
}
