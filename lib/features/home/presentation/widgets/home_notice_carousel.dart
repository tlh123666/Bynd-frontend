import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/local_timezone.dart';
import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../travel/data/travel_plan.dart';
import '../../data/home_band_activity.dart';
import '../../domain/home_feed.dart';
import '../../domain/home_models.dart';
import 'home_bedtime_sheet.dart';
import 'home_band_activity_sheet.dart';

class HomeNoticeCarousel extends StatefulWidget {
  const HomeNoticeCarousel({
    required this.snapshot,
    required this.demo,
    this.challenge,
    this.onMarkChallenge,
    this.bedtime,
    this.onBedtime,
    this.travel,
    this.travelDays,
    this.onTravel,
    this.activity,
    this.onReviewActivity,
    this.wrapRoute,
    this.config,
    super.key,
  });

  final HomeSnapshot snapshot;
  final bool demo;
  final AppConfig? config;
  final HomeChallenge? challenge;
  final Future<void> Function(HomeChallenge, bool)? onMarkChallenge;
  final HomeBedtimePlan? bedtime;
  final VoidCallback? onBedtime;
  final TravelPlan? travel;
  final int? travelDays;
  final VoidCallback? onTravel;
  final HomeBandActivity? activity;
  final HomeBandActivityReview? onReviewActivity;
  final Widget Function(Widget)? wrapRoute;

  @override
  State<HomeNoticeCarousel> createState() => _HomeNoticeCarouselState();
}

class _HomeNoticeCarouselState extends State<HomeNoticeCarousel> {
  int _index = 0;
  bool _demoReviewed = false;
  bool _marking = false;

  @override
  void didUpdateWidget(covariant HomeNoticeCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.challenge?.id != widget.challenge?.id ||
        oldWidget.snapshot.alert?.id != widget.snapshot.alert?.id ||
        (oldWidget.snapshot.restingHeartRateAlert == null) !=
            (widget.snapshot.restingHeartRateAlert == null) ||
        (oldWidget.bedtime == null) != (widget.bedtime == null) ||
        oldWidget.activity?.id != widget.activity?.id ||
        oldWidget.travel != widget.travel) {
      _index = 0;
    }
  }

  Future<void> _mark(HomeChallenge challenge, bool completed) async {
    final submit = widget.onMarkChallenge;
    if (_marking || submit == null) return;
    setState(() => _marking = true);
    try {
      await submit(challenge, completed);
      if (mounted) {
        AppNotice.show(
          context,
          kind: AppNoticeKind.success,
          message: completed
              ? context.l10n.communityMarkedDone
              : context.l10n.homeChallengeMarkedMissed,
        );
      }
    } on ApiException {
      if (mounted) {
        AppNotice.error(context, context.l10n.homeChallengeSaveError);
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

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

  void _openAlert(HomeAlert alert) => showHomeBodyAlert(
    context,
    alert: alert,
    date: widget.snapshot.date,
    demo: widget.demo,
    config: widget.config,
  );

  Future<void> _openBedtime(HomeBedtimePlan plan) async {
    final change = await showAppContentSheet<bool>(
      context,
      (_) => _guard(
        HomeBedtimeSheet(
          plan: plan,
          date: widget.snapshot.date,
          demo: widget.demo,
          canChange: widget.onBedtime != null,
        ),
      ),
      glass: true,
      heightFactor: .59,
    );
    if (change == true && mounted) widget.onBedtime?.call();
  }

  Widget _guard(Widget child) => widget.wrapRoute?.call(child) ?? child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final alert = widget.snapshot.alert;
    final restingHeartRateAlert = widget.snapshot.restingHeartRateAlert;
    final challenge = widget.challenge;
    final bedtime = widget.bedtime;
    final travel = widget.travel;
    final travelDays = widget.travelDays;
    final activity = widget.activity;
    final review = widget.onReviewActivity;
    final cards = <Widget>[
      if (challenge != null)
        _ChallengeCard(
          challenge: challenge,
          onMark: _marking ? null : (completed) => _mark(challenge, completed),
        ),
      if (alert != null)
        _NoticeCard(
          kicker: l.homeBodyAlert,
          title: alert.title,
          footer: l.homeStatusAttention,
          onTap: () => _openAlert(alert),
        ),
      if (restingHeartRateAlert != null)
        _RestingHeartRateNoticeCard(alert: restingHeartRateAlert),
      if (bedtime != null)
        _NoticeCard(
          kicker: l.homeTonight,
          title: MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay(hour: bedtime.hour, minute: bedtime.minute),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          ),
          footer: l.homePlannedBedtime,
          onTap: () => _openBedtime(bedtime),
        ),
      if (widget.demo && !_demoReviewed)
        _NoticeCard(
          kicker: '${l.homeDetectedActivity} · 14:10',
          title: l.homeDetectedRun,
          left: '32 min',
          right: '148 bpm',
          footer: l.homeDetectedReview,
          onTap: _review,
        ),
      if (activity != null && review != null)
        _NoticeCard(
          kicker: l.homeDetectedActivity,
          title: homeBandActivityName(context, activity.activityId),
          left: activity.seconds < 60
              ? '${activity.seconds} s'
              : '${activity.seconds ~/ 60} min',
          right: activity.bpm == null ? '' : '${activity.bpm} bpm',
          footer: l.homeDetectedReview,
          onTap: () => showAppContentSheet<void>(
            context,
            (_) => _guard(
              HomeBandActivitySheet(activity: activity, onReview: review),
            ),
            glass: true,
            heightFactor: .72,
          ),
        ),
      if (travel != null && travelDays != null)
        _NoticeCard(
          kicker: l.homeTrip,
          title: travel.to.city,
          footer: travelDays == 0
              ? l.homeViewTrip
              : l.homeTripInDays(travelDays),
          left: travel.from.code,
          right: travel.to.code,
          onTap: widget.onTravel,
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    return Column(
      children: [
        SizedBox(
          height: 121 + (scale - 1).clamp(0, 3).toDouble() * 116,
          child: cards.length == 1
              ? cards.first
              : PageView(
                  key: ValueKey(cards.length),
                  controller: _pages,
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
                    width: _visibleIndex(cards.length) == i ? 16 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: _visibleIndex(cards.length) == i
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

  int _visibleIndex(int length) => _index.clamp(0, length - 1);

  final _pages = PageController(keepPage: false);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.challenge, required this.onMark});

  final HomeChallenge challenge;
  final ValueChanged<bool>? onMark;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final alcohol = const [
      'alcool30',
      'sem-alcool',
      'no-alcohol',
    ].contains(challenge.slug);
    final question = challenge.yesterday
        ? (alcohol
              ? l.homeChallengeAlcoholYesterday
              : l.homeChallengeQuestionYesterday)
        : (alcohol
              ? l.homeChallengeAlcoholToday
              : l.homeChallengeQuestionToday);
    return _NoticeSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            challenge.yesterday
                ? l.homeChallengeDueToday
                : l.homeChallengeDueTomorrow,
            style: AppHomeStyle.kicker,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  question,
                  style: AppHomeStyle.noticeTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppIconButton(
                asset: AppSvgAssets.close,
                label: l.homeChallengeMissed,
                size: 34,
                onPressed: onMark == null ? null : () => onMark!(false),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppIconButton(
                asset: AppSvgAssets.deviceCheck,
                label: l.homeChallengeDone,
                size: 34,
                onPressed: onMark == null ? null : () => onMark!(true),
              ),
            ],
          ),
          Text(
            l.homeChallengeProgress(
              challenge.title,
              challenge.completedDays,
              challenge.totalDays,
            ),
            style: AppHomeStyle.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _NoticeSurface extends StatelessWidget {
  const _NoticeSurface({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppHomeStyle.radius);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppHomeStyle.noticeBlur,
          sigmaY: AppHomeStyle.noticeBlur,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              gradient: AppHomeStyle.noticeGradient,
              border: Border.fromBorderSide(AppHomeStyle.noticeBorder),
              borderRadius: radius,
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(17, 14, 14, 13),
                child: child,
              ),
            ),
          ),
        ),
      ),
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
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _NoticeSurface(
    onTap: onTap,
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
                style: AppHomeStyle.noticeTitle,
                textAlign: left.isEmpty ? TextAlign.start : TextAlign.center,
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
          textAlign: left.isEmpty ? TextAlign.start : TextAlign.center,
        ),
      ],
    ),
  );
}

class _RestingHeartRateNoticeCard extends StatelessWidget {
  const _RestingHeartRateNoticeCard({required this.alert});

  final HomeRestingHeartRateAlert alert;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const accent = AppColors.signalAttention;
    final range = '${alert.baselineLowerBpm}–${alert.baselineUpperBpm}';
    return _NoticeSurface(
      onTap: () => showHomeRestingHeartRateAlert(context, alert),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${l.homeBodyAlert} · ${l.healthPanelRestingHeartRate}'
                .toUpperCase(),
            style: AppHomeStyle.kicker,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _RestingHeartRateNoticeValue(
                  label: l.homeRestingHeartRateUsualRange,
                  value: range,
                ),
              ),
              const CircleAvatar(
                radius: 16,
                backgroundColor: accent,
                foregroundColor: AppHomeStyle.canvas,
                child: Icon(Icons.favorite_border_rounded, size: 19),
              ),
              Expanded(
                child: _RestingHeartRateNoticeValue(
                  label: l.today,
                  value: '${alert.currentBpm} bpm',
                  trailing: true,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.homeRestingHeartRateNights(alert.consecutiveNights),
                  style: AppHomeStyle.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  _restingHeartRateDeviationLabel(context, alert),
                  style: AppHomeStyle.label.copyWith(color: accent),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RestingHeartRateNoticeValue extends StatelessWidget {
  const _RestingHeartRateNoticeValue({
    required this.label,
    required this.value,
    this.trailing = false,
  });

  final String label, value;
  final bool trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: trailing
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppHomeStyle.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: trailing
              ? AppHomeStyle.section.copyWith(color: AppColors.signalAttention)
              : AppHomeStyle.section,
        ),
      ),
    ],
  );
}

String _restingHeartRateDeviationLabel(
  BuildContext context,
  HomeRestingHeartRateAlert alert,
) => alert.deviationBpm > 0
    ? context.l10n.homeRestingHeartRateAbove(alert.deviationBpm)
    : context.l10n.homeRestingHeartRateBelow(-alert.deviationBpm);

Future<void> showHomeRestingHeartRateAlert(
  BuildContext context,
  HomeRestingHeartRateAlert alert,
) async {
  final l = context.l10n;
  await showAppContentSheet<void>(
    context,
    (_) => ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
      children: [
        Text(l.healthPanelRestingHeartRate, style: AppHomeStyle.section),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${l.today} · ${alert.currentBpm} bpm · '
          '${_restingHeartRateDeviationLabel(context, alert)}',
          style: AppHomeStyle.body,
        ),
        Text(
          '${l.homeRestingHeartRateUsualRange} · '
          '${alert.baselineLowerBpm}–${alert.baselineUpperBpm} bpm',
          style: AppHomeStyle.body,
        ),
        Text(
          l.homeRestingHeartRateNights(alert.consecutiveNights),
          style: AppHomeStyle.body,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(l.homeRestingHeartRateAlertExplanation, style: AppHomeStyle.label),
      ],
    ),
  );
}

Future<void> showHomeBodyAlert(
  BuildContext context, {
  required HomeAlert alert,
  required DateTime date,
  required bool demo,
  AppConfig? config,
}) async {
  await showAppContentSheet<void>(
    context,
    (_) => _AlertDetails(alert: alert, date: date, demo: demo, config: config),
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
