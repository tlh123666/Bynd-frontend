import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_weather_controller.dart';

/// Preparation sheet with on-demand local weather; suggested load stays omitted
/// until it can be derived from reliable activity data.
class ActivityPreparationControls extends StatefulWidget {
  const ActivityPreparationControls({required this.onStart, super.key});

  final VoidCallback onStart;

  @override
  State<ActivityPreparationControls> createState() =>
      _ActivityPreparationControlsState();
}

class _ActivityPreparationControlsState
    extends State<ActivityPreparationControls>
    with SingleTickerProviderStateMixin {
  late final AnimationController _extent = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  final _contentKey = GlobalKey();

  void _snap(double velocity) {
    final expand = velocity.abs() > 300 ? velocity < 0 : _extent.value >= .5;
    _extent.animateTo(expand ? 1 : 0, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _extent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return AppFrostedSurface.modalSheet(
      key: const ValueKey('activity-preparation-controls'),
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              key: const ValueKey('activity-panel-handle'),
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (details) {
                final height = _contentKey.currentContext?.size?.height ?? 200;
                if (height > 0) {
                  _extent.value = (_extent.value - details.delta.dy / height)
                      .clamp(0, 1);
                }
              },
              onVerticalDragEnd: (details) =>
                  _snap(details.primaryVelocity ?? 0),
              onVerticalDragCancel: () => _snap(0),
              onTap: () => _extent.animateTo(
                _extent.value > .5 ? 0 : 1,
                curve: Curves.easeOut,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 8,
                ),
                child: Container(
                  width: 38,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: AppRadii.pillBorder,
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _extent,
              builder: (context, child) => ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: _extent.value,
                  child: IgnorePointer(
                    ignoring: _extent.value < .99,
                    child: ExcludeSemantics(
                      excluding: _extent.value < .99,
                      child: child,
                    ),
                  ),
                ),
              ),
              child: Padding(
                key: _contentKey,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.activityUnavailableHeading,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.activityUnavailableDescription,
                        style: AppTypography.body.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const _PreparationWeatherCard(),
            const SizedBox(height: 14),
            SizedBox(
              width: 272,
              height: 48,
              child: AppButton(
                label: strings.startActivityButton,
                onPressed: widget.onStart,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreparationWeatherCard extends StatefulWidget {
  const _PreparationWeatherCard();

  @override
  State<_PreparationWeatherCard> createState() =>
      _PreparationWeatherCardState();
}

class _PreparationWeatherCardState extends State<_PreparationWeatherCard> {
  late final ActivityWeatherController _weather = ActivityWeatherController();

  @override
  void dispose() {
    _weather.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _weather,
    builder: (context, _) {
      final strings = context.l10n;
      final locale = Localizations.localeOf(context).toLanguageTag();
      final status = _weather.status;
      final weather = _weather.weather;
      final unavailableMessage = switch (_weather.unavailableReason) {
        ActivityWeatherUnavailableReason.permissionDenied =>
          strings.preparationWeatherPermission,
        _ => strings.weatherUnavailable,
      };

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1D262B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.textMuted.withValues(alpha: .4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.cloud_outlined,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.preparationWeatherLabel,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            if (status == ActivityWeatherStatus.loading)
              const Align(
                alignment: Alignment.centerRight,
                child: SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (status == ActivityWeatherStatus.available &&
                weather != null)
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${weather.temperatureC.round()}°C',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _weather.load(locale),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    status == ActivityWeatherStatus.unavailable
                        ? strings.preparationWeatherRetry
                        : strings.preparationWeatherFetch,
                  ),
                ),
              ),
            if (weather != null && status == ActivityWeatherStatus.available)
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Text(
                  '${weather.locationName} · ${weather.conditionText} · ${strings.preparationWeatherFeelsLike(weather.feelsLikeC.round())} · ${strings.preparationWeatherHumidity(weather.humidityPercent)} · ${weather.windSpeedKph.round()} km/h',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else if (status == ActivityWeatherStatus.loading)
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Text(
                  strings.preparationWeatherLoading,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else if (status == ActivityWeatherStatus.unavailable)
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Text(
                  unavailableMessage,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: InkWell(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(strings.preparationWeatherLabel),
                    content: Text(strings.preparationWeatherDisclaimer),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(strings.close),
                      ),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        '${strings.preparationWeatherAttribution} · ${strings.preparationWeatherInfo}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted.withValues(alpha: .8),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.info_outline,
                      size: 12,
                      color: AppColors.textMuted.withValues(alpha: .8),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
