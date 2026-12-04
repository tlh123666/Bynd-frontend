import 'package:flutter/material.dart';
import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../domain/home_models.dart';
import 'home_section_header.dart';

class HomeSignalsSection extends StatelessWidget {
  const HomeSignalsSection({
    required this.snapshot,
    required this.signals,
    required this.onSignal,
    required this.onCustomize,
    required this.onAll,
    super.key,
  });

  final HomeSnapshot snapshot;
  final List<HomeSignal> signals;
  final ValueChanged<HomeSignal> onSignal;
  final VoidCallback onCustomize, onAll;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    final cardWidth =
        (MediaQuery.sizeOf(context).width * .43 * scale.clamp(1, 1.35)).clamp(
          144.0,
          240.0,
        );
    return Column(
      children: [
        HomeSectionHeader(
          title: strings.homeSignals,
          iconAsset: 'assets/icons/site/home-signals-title.svg',
          onViewAll: onAll,
          onCustomize: onCustomize,
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 142 + (scale - 1).clamp(0, 3).toDouble() * 61,
          child: ListView.separated(
            key: const PageStorageKey('home-signals-carousel'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppHomeStyle.edge),
            itemCount: signals.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final signal = signals[i];
              final measurement = snapshot.measurement(signal);
              final target = switch (signal) {
                HomeSignal.sleep => snapshot.feed.sleepTarget,
                HomeSignal.steps => snapshot.feed.stepTarget,
                HomeSignal.activeMinutes => snapshot.feed.activeTarget,
                _ => null,
              };
              final value = measurement.value;
              final hasProgress = target != null && value != null;
              final reached = hasProgress && value >= target;
              return SizedBox(
                width: cardWidth.toDouble(),
                child: AppSignalCard(
                  key: ValueKey('home-signal-${signal.name}'),
                  compact: true,
                  label: signal.label(strings.localeName),
                  iconAsset: signal.iconAsset,
                  value: signal.format(measurement.value, strings.localeName),
                  unit: measurement.value == null ? '' : signal.unit,
                  caption: measurement.value == null
                      ? strings.homeNoMeasurement
                      : hasProgress && !reached
                      ? strings.homeGoalRemaining(
                          signal.format(target - value, strings.localeName),
                        )
                      : measurement.caption,
                  statusLabel: value == null
                      ? ''
                      : reached
                      ? strings.homeGoalReached
                      : hasProgress
                      ? strings.homeGoalPercent((100 * value / target).round())
                      : measurement.statusLabel,
                  captionColor: hasProgress
                      ? reached
                            ? AppColors.sage
                            : AppColors.signalAttention
                      : switch (measurement.status) {
                          HomeSignalStatus.good => AppColors.sage,
                          HomeSignalStatus.attention =>
                            AppColors.signalAttention,
                          HomeSignalStatus.neutral => AppColors.textSecondary,
                        },
                  onPressed: () => onSignal(signal),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
