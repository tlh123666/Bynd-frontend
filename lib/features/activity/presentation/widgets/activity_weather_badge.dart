import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_weather_controller.dart';
import '../../data/activity_weather_api.dart';

class ActivityWeatherBadge extends StatelessWidget {
  const ActivityWeatherBadge({
    required this.controller,
    this.compact = false,
    super.key,
  });
  final ActivityWeatherController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final weather = controller.weather;
      if (weather == null) return const SizedBox.shrink();
      if (compact) return WeatherNotice(weather: weather, compact: true);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: WeatherNotice(weather: weather, showConditions: true),
      );
    },
  );
}

class WeatherNotice extends StatelessWidget {
  const WeatherNotice({
    required this.weather,
    this.showConditions = false,
    this.compact = false,
    super.key,
  });
  final ActivityWeather weather;
  final bool showConditions;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final credit = s.weatherCredit(weather.provider);
    final conditions =
        '${weather.temperatureC.round()}° · ${weather.conditionText}';
    final style = AppTypography.caption.copyWith(
      fontSize: 11,
      color: AppColors.textSecondary,
    );
    return Semantics(
      button: true,
      label: s.preparationWeatherInfo,
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(credit),
            content: Text(
              [
                conditions,
                '${s.preparationWeatherFeelsLike(weather.feelsLikeC.round())} · ${s.preparationWeatherHumidity(weather.humidityPercent)} · ${weather.windSpeedKph.round()} km/h',
                s.preparationWeatherDisclaimer,
              ].join('\n\n'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(s.close),
              ),
            ],
          ),
        ),
        child: compact
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  height: 44,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${weather.temperatureC.round()}°',
                          style: AppTypography.caption,
                        ),
                        const SizedBox(width: 6),
                        Text(credit, style: style),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.info_outline,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (showConditions) ...[
                        Flexible(
                          child: Text(
                            conditions,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(child: Text(credit, style: style)),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.info_outline,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                  Text(s.weatherBrief, style: style),
                ],
              ),
      ),
    );
  }
}
