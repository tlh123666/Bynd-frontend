import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../../../shared/widgets/day_strip.dart';
import '../../../atlas/presentation/pages/mapa_page.dart';
import '../../../atlas/presentation/pages/mapa_charts.dart';
import '../../../atlas/presentation/pages/mapa_content.dart';
import '../../../vitality/domain/vitality_models.dart';
import '../../../vitality/presentation/pages/vitality_page.dart';
import '../../../vitality/presentation/vitality_copy.dart';
import '../../../wellness/presentation/metabolism_page.dart';
import '../../../wellness/presentation/rhythm_page.dart';
import '../../application/home_controller.dart';
import '../../data/home_health_panel_repository.dart';
import '../../data/remote_home_repository.dart';
import '../../domain/home_models.dart';
import '../home_signal_destination.dart';
import '../widgets/health_panel_card.dart';
import '../widgets/home_account_guard.dart';
import '../widgets/home_cycle_section.dart';

class HealthPanelPage extends StatefulWidget {
  const HealthPanelPage({
    required this.controller,
    required this.active,
    required this.onRefresh,
    this.onDestinationSelected,
    super.key,
  });

  final HomeController controller;
  final bool active;
  final Future<void> Function() onRefresh;
  final ValueChanged<int>? onDestinationSelected;

  @override
  State<HealthPanelPage> createState() => _HealthPanelPageState();
}

class _HealthPanelPageState extends State<HealthPanelPage> {
  final _scroll = ScrollController();
  HomeHealthPanelDetails? _details;
  (HomeSnapshot, int, int)? _lastRequest;
  (DateTime, int)? _detailsDay;
  bool _loading = false;
  int _loadRevision = 0;

  HomeController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    controller.addListener(_requestDetails);
    _requestDetails();
  }

  @override
  void didUpdateWidget(covariant HealthPanelPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_requestDetails);
      controller.addListener(_requestDetails);
      _lastRequest = null;
      _detailsDay = null;
      _loadRevision++;
    }
    _requestDetails();
  }

  @override
  void dispose() {
    controller.removeListener(_requestDetails);
    _scroll.dispose();
    super.dispose();
  }

  void _requestDetails({bool retry = false}) {
    final snapshot = controller.snapshot;
    if (!widget.active ||
        snapshot == null ||
        snapshot.date != controller.date) {
      return;
    }
    final request = (
      snapshot,
      controller.accountRevision,
      controller.signalRevision,
    );
    if (!retry && _lastRequest == request) return;
    _lastRequest = request;
    setState(() => _loading = true);
    unawaited(_loadDetails(request, ++_loadRevision));
  }

  Future<void> _loadDetails(
    (HomeSnapshot, int, int) request,
    int revision,
  ) async {
    final (snapshot, account, _) = request;
    final date = snapshot.date;
    final source = controller.repository;
    HomeHealthPanelDetails details;
    try {
      if (controller.demoData) {
        details = await HomeHealthPanelDetails.demo(date, controller.now);
      } else if (source is RemoteHomeRepository) {
        details = await HomeHealthPanelDetails.load(
          source.client,
          date,
          accessToken: controller.session?.accessToken,
        );
      } else {
        details = const HomeHealthPanelDetails();
      }
    } catch (_) {
      details = const HomeHealthPanelDetails(incomplete: true);
    }
    if (!mounted ||
        _loadRevision != revision ||
        controller.accountRevision != account ||
        controller.date != date) {
      return;
    }
    setState(() {
      _details = details;
      _detailsDay = (date, account);
      _loading = false;
    });
  }

  void _open(Widget page) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => HomeAccountGuard(controller: controller, child: page),
      ),
    );
  }

  void _openSignal(HomeSignal signal) => _open(
    homeSignalDestination(
      controller,
      signal,
      onDestinationSelected: widget.onDestinationSelected,
    ),
  );

  void _openVitality(VitalityKind kind) => _open(
    VitalityPage(
      kind: kind,
      date: controller.date,
      demo: controller.demoData,
      onDestinationSelected: widget.onDestinationSelected,
    ),
  );

  String _number(num? value) => vitalityNumber(context, value);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: AppHealthPanelStyle.base),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 380,
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: AppHealthPanelStyle.topLight),
          ),
        ),
        SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: controller,
            builder: _buildContent,
          ),
        ),
      ],
    ),
  );

  Widget _buildContent(BuildContext context, Widget? child) {
    final l = context.l10n;
    final snapshot = controller.snapshot;
    return AppGlassScrollHeader(
      height: AppHealthPanelStyle.headerHeight,
      header: Column(
        children: [
          const SizedBox(height: 8),
          AppPageHeader(
            height: 54,
            title: Text(
              l.healthPanelTitle,
              style: AppHealthPanelStyle.pageTitle,
              textAlign: TextAlign.center,
            ),
          ),
          DayStrip(
            day: controller.day,
            onDayChanged: controller.setDay,
            showCalendarIcon: true,
            labelStyle: AppHealthPanelStyle.label,
          ),
        ],
      ),
      body: (inset) => RefreshIndicator(
        onRefresh: widget.onRefresh,
        edgeOffset: inset,
        child: ListView(
          key: const PageStorageKey('health-panel-scroll'),
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppHealthPanelStyle.edge,
            inset + 18,
            AppHealthPanelStyle.edge,
            130,
          ),
          children: [
            if (snapshot != null && snapshot.date == controller.date)
              _sections(snapshot)
            else if (controller.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 36,
                ),
                child: AppButton(
                  label: l.homeRetry,
                  onPressed: widget.onRefresh,
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.only(top: 48),
                child: Center(child: AppLoadingIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sections(HomeSnapshot snapshot) {
    final l = context.l10n;
    final date = snapshot.date;
    final demo = controller.demoData;
    final details = _detailsDay == (date, controller.accountRevision)
        ? _details
        : null;
    final recovery = details?.recovery;
    final energy = details?.energy;
    final sleep = snapshot.sleepScore;
    final sleepLabel = switch (sleep) {
      null => l.homeNoMeasurement,
      >= 85 => l.vitalityGreat,
      >= 70 => l.vitalityGood,
      >= 60 => l.healthPanelFairSleep,
      _ => l.vitalityLow,
    };
    final shift = details?.rhythm?.shift;
    final rhythmLabel = switch (shift) {
      null =>
        details?.rhythm?.night == null
            ? _detailsStatus(details)
            : l.healthPanelRhythmBaseline,
      > 15 => l.healthPanelRhythmLate,
      < -15 => l.healthPanelRhythmEarly,
      _ => l.healthPanelRhythmAligned,
    };
    final rhr = snapshot.measurement(HomeSignal.rhr);
    final balance = details?.metabolism?.settings.showCalories == false
        ? null
        : details?.metabolism?.day.balance;
    final cycle = snapshot.feed.cycle;
    final cycleDay = cycle?.dayOfCycle(date);
    final cycleLength = cycle?.cycleDays;
    final mapa = switch (snapshot.mapa) {
      final overview? => MapaContent.fromOverview(overview),
      null when demo && date == homeDay(controller.now) =>
        MapaDemoContent.instance,
      _ => null,
    };
    final patterns = mapa?.confirmedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppHealthPanelStyle.sectionGap,
      children: [
        _section(l.vitalityRecovery, 'recovery', [
          HealthPanelCard(
            key: const ValueKey('health-recovery'),
            label: l.healthPanelRecoveryScore,
            value: _number(recovery),
            hasValue: recovery != null,
            status: recovery == null
                ? _detailsStatus(details)
                : vitalityStatus(context, recovery),
            art: HealthPanelRecoveryArt(recovery),
            onTap: () => _openVitality(VitalityKind.recovery),
          ),
        ]),
        _section(l.healthGroupSleep, 'sleep', [
          HealthPanelCard(
            key: const ValueKey('health-sleep-score'),
            label: l.healthPanelSleepScore,
            value: _number(sleep),
            hasValue: sleep != null,
            status: sleepLabel,
            onTap: () => _openSignal(HomeSignal.sleep),
          ),
          HealthPanelCard(
            key: const ValueKey('health-rhythm'),
            label: l.rhythmTitle,
            value: shift == null
                ? '—'
                : '${shift >= 0 ? '+' : '−'}${_number(shift.abs())}',
            hasValue: shift != null,
            unit: 'min',
            status: rhythmLabel,
            art: HealthPanelRhythmArt(details?.rhythm),
            onTap: () => _open(RhythmPage(date: date, demo: demo)),
          ),
        ]),
        _section(l.healthPanelMind, 'mind', [
          HealthPanelCard(
            label: l.healthPanelMind,
            value: _number(snapshot.stressScore),
            hasValue: snapshot.stressScore != null,
            status: snapshot.stressScore == null
                ? l.homeNoMeasurement
                : l.healthPanelRecordedStress,
            art: const HealthPanelMindArt(),
            onTap: () => _open(
              _detail(
                l.healthPanelMind,
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: AppGradientCard(
                    child: AppHealthHero(
                      value: _number(snapshot.stressScore),
                      label: l.healthPanelRecordedStress,
                      status: snapshot.stressScore == null
                          ? l.homeNoMeasurement
                          : DateFormat.yMMMd(l.localeName).format(date),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
        _section(l.healthGroupHeartBody, 'heart', [
          HealthPanelCard(
            label: l.healthPanelRestingHeartRate,
            value: HomeSignal.rhr.format(rhr.value, l.localeName),
            hasValue: rhr.value != null,
            unit: HomeSignal.rhr.unit,
            status: rhr.value == null
                ? l.homeNoMeasurement
                : (rhr.statusLabel.isEmpty ? null : rhr.statusLabel),
            onTap: () => _openSignal(HomeSignal.rhr),
          ),
        ]),
        _section(l.healthGroupEnergy, 'energy', [
          HealthPanelCard(
            label: l.vitalityEnergy,
            value: _number(energy),
            hasValue: energy != null,
            status: energy == null
                ? _detailsStatus(details)
                : vitalityStatus(context, energy),
            onTap: () => _openVitality(VitalityKind.energy),
          ),
        ]),
        _section(l.metTitle, 'metabolism', [
          HealthPanelCard(
            label: switch (balance) {
              null => l.metLoggedBalance,
              < 0 => l.healthPanelDeficit,
              > 0 => l.healthPanelSurplus,
              _ => l.metLoggedBalance,
            },
            value: _number(balance?.abs()),
            unit: 'kcal',
            hasValue: balance != null,
            status: details?.metabolism?.settings.showCalories == false
                ? null
                : (balance == null ? _detailsStatus(details) : null),
            art: details?.metabolism?.settings.showCalories == false
                ? null
                : HealthPanelMetabolismArt(
                    balance: balance,
                    expenditure: details?.metabolism?.day.expenditure,
                  ),
            onTap: () => _open(MetabolismPage(date: date, demo: demo)),
          ),
        ]),
        _section(l.healthPanelMap, 'map', [
          HealthPanelCard(
            label: l.healthPanelPatterns,
            value: _number(patterns),
            unit: l.healthPanelPatternUnit,
            hasValue: patterns != null,
            status: patterns == null ? l.homeNoMeasurement : null,
            art: mapa == null
                ? null
                : Align(
                    alignment: const Alignment(.68, .42),
                    child: FractionallySizedBox(
                      widthFactor: .49,
                      child: MapaScatterPreview(points: mapa.previewPoints),
                    ),
                  ),
            onTap: () => _open(MapaPage(useDemoData: demo)),
          ),
        ]),
        if (cycle?.enabled == true)
          _section(l.homeCycle, 'cycle', [
            HealthPanelCard(
              label: l.healthPanelCycleDay,
              value: _number(cycleDay),
              hasValue: cycleDay != null,
              status: cycleDay == null ? l.homeNoMeasurement : null,
              unit:
                  cycleDay != null &&
                      cycleLength != null &&
                      cycleDay <= cycleLength
                  ? l.healthPanelCycleTotal(cycleLength)
                  : '',
              art: cycleDay == null || cycleLength == null
                  ? null
                  : HealthPanelCycleArt(cycleDay, cycleLength),
              onTap: () => _open(
                _detail(
                  l.homeCycle,
                  HomeCycleSection(
                    preview: cycle,
                    date: date,
                    today: controller.now,
                    onChanged: controller.reload,
                    showHeader: false,
                  ),
                ),
              ),
            ),
          ]),
        _section(l.healthPanelLabs, 'labs', [
          HealthPanelCard(
            label: l.healthPanelExams,
            value: '—',
            hasValue: false,
            status: l.healthPanelUnavailable,
          ),
        ]),
        _section(l.healthGroupLongevity, 'longevity', [
          HealthPanelCard(
            label: l.healthPanelBiologicalAge,
            value: '—',
            hasValue: false,
            status: l.healthPanelUnavailable,
          ),
        ]),
        if (details?.incomplete == true)
          AppButton(
            label: l.homeRetry,
            variant: AppButtonVariant.secondary,
            onPressed: _loading ? null : () => _requestDetails(retry: true),
          ),
      ],
    );
  }

  String _detailsStatus(HomeHealthPanelDetails? details) =>
      details == null && _loading
      ? context.l10n.healthPanelLoading
      : context.l10n.homeNoMeasurement;

  Widget _section(String title, String icon, List<Widget> cards) =>
      HealthPanelSection(
        title: title,
        icon: 'assets/icons/site/health-panel-$icon.svg',
        cards: cards,
      );

  Widget _detail(String title, Widget content) => Scaffold(
    body: AppDetailBackground(
      child: SafeArea(
        child: Builder(
          builder: (context) => Column(
            children: [
              AppDetailHeader(
                title: title,
                closeLabel: context.l10n.homeClose,
                onClose: () => Navigator.maybePop(context),
              ),
              Expanded(child: SingleChildScrollView(child: content)),
            ],
          ),
        ),
      ),
    ),
  );
}
