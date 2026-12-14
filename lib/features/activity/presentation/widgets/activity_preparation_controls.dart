import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoSwitch;
import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_weather_controller.dart';

import '../../domain/models/activity_type.dart';

// A starter goal on the design's 0–100 scale. Session RPE history uses
// different units and cannot be substituted for a recovery score.
const _preset = 24;

String _level(BuildContext context, int value) {
  final s = context.l10n;
  return value < 35
      ? s.preparationLoadLevel
      : value < 55
      ? s.activityDetailZoneModerate.toUpperCase()
      : s.registrationHigh.toUpperCase();
}

String _presetNote(BuildContext context) => context.l10n.preparationLoadPreset(
  _level(context, _preset).toLowerCase(),
  '$_preset',
);

class ActivityPreparationControls extends StatefulWidget {
  const ActivityPreparationControls({
    required this.activity,
    required this.owner,
    required this.onStart,
    super.key,
  });
  final ActivityType activity;
  final String? owner;
  final ValueChanged<int?> onStart;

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

  int _goal = _preset;
  bool _enabled = true;

  Future<void> _chooseGoal() async {
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xff14191f),
      showDragHandle: true,
      builder: (_) => _GoalEditor(initial: _goal),
    );
    if (!mounted || result == null) return;
    setState(() {
      _goal = result;
      _enabled = true;
    });
  }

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
          0,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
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
              child: Column(
                key: _contentKey,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PreparationWeatherCard(activity: widget.activity),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          key: const ValueKey('load-goal-editor'),
                          onTap: _chooseGoal,
                          child: Row(
                            children: [
                              const SizedBox(width: 8),
                              SizedBox.square(
                                dimension: 26,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  value: _goal / 100,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: Colors.white12,
                                  color: _enabled
                                      ? AppColors.textPrimary
                                      : Colors.white30,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _enabled ? '$_goal' : '–',
                                      style: AppTypography.signalValue.copyWith(
                                        fontSize: 24,
                                      ),
                                    ),
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: _goal == _preset
                                                ? (_enabled
                                                      ? strings
                                                            .preparationLoadBase
                                                      : strings
                                                            .preparationLoadOff)
                                                : (_enabled
                                                      ? strings
                                                            .preparationLoadChosen
                                                      : strings
                                                            .preparationLoadChosenOff),
                                          ),
                                          if (_enabled) ...[
                                            const TextSpan(text: ' · '),
                                            TextSpan(
                                              text: _level(context, _goal),
                                              style: TextStyle(
                                                fontSize: 11,
                                                letterSpacing: 1.2,
                                                color: _goal < 35
                                                    ? const Color(0xff88d4a7)
                                                    : _goal < 55
                                                    ? const Color(0xfff3cc84)
                                                    : const Color(0xffff9386),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      style: AppTypography.caption.copyWith(
                                        fontFamily: 'Urbanist',
                                        fontSize: 13,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Semantics(
                        label: strings.preparationLoadTitle,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: AppRadii.pillBorder,
                            border: Border.all(color: Colors.white24),
                            boxShadow: _enabled
                                ? const [
                                    BoxShadow(
                                      color: Colors.white12,
                                      blurRadius: 16,
                                    ),
                                  ]
                                : null,
                          ),
                          child: CupertinoSwitch(
                            key: const ValueKey('load-goal-switch'),
                            value: _enabled,
                            activeTrackColor: Colors.white24,
                            inactiveTrackColor: Colors.white10,
                            inactiveThumbColor: const Color(0xffb5b7ba),
                            onChanged: (v) => setState(() => _enabled = v),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 272,
              height: 48,
              child: AppButton(
                label: strings.startActivityButton,
                onPressed: () => widget.onStart(_enabled ? _goal : null),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({required this.initial});
  final int initial;

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late int value = widget.initial;
  static const size = 184.0;

  void _adjust(Offset point) {
    final delta = point - const Offset(size / 2, size / 2);
    if (delta.distance < size / 3) return;
    final angle = (delta.direction + math.pi / 2) % (2 * math.pi);
    final next = (angle * 50 / math.pi).round();
    if (next != value) setState(() => value = next);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: s.close,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
                Expanded(
                  child: Text(
                    s.preparationLoadTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.signalValue.copyWith(fontSize: 20),
                  ),
                ),
                IconButton(
                  tooltip: s.preparationLoadBase,
                  onPressed: () => setState(() => value = _preset),
                  icon: const Icon(Icons.restore),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (e) => _adjust(e.localPosition),
              onPanUpdate: (e) => _adjust(e.localPosition),
              child: SizedBox.square(
                dimension: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CircularProgressIndicator(
                        value: value / 100,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        color: Colors.white,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$value',
                          style: AppTypography.signalValue.copyWith(
                            fontSize: 54,
                          ),
                        ),
                        Text(
                          _level(context, value),
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Slider(
              min: 0,
              max: 100,
              divisions: 100,
              value: value.toDouble(),
              onChanged: (v) => setState(() => value = v.round()),
            ),
            Text(
              _presetNote(context),
              textAlign: TextAlign.center,
              style: AppTypography.caption,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 272,
              height: 48,
              child: AppButton(
                label: s.registrationSave,
                onPressed: () => Navigator.pop(context, value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreparationWeatherCard extends StatefulWidget {
  const _PreparationWeatherCard({required this.activity});
  final ActivityType activity;

  @override
  State<_PreparationWeatherCard> createState() =>
      _PreparationWeatherCardState();
}

class _PreparationWeatherCardState extends State<_PreparationWeatherCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _weather.loadIfAuthorized(
          Localizations.localeOf(context).toLanguageTag(),
        );
      }
    });
  }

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
      final zh = locale.startsWith('zh');
      final pt = locale.startsWith('pt');
      final indoor =
          widget.activity.category == ActivityCategory.recovery ||
          const {
            'ski-erg',
            'remo-ergometro',
            'esteira',
            'assault-bike',
            'spinning',
            'eliptico',
            'escada',
          }.contains(widget.activity.id);
      final message = switch (_weather.unavailableReason) {
        ActivityWeatherUnavailableReason.permissionDenied =>
          strings.preparationWeatherPermission,
        ActivityWeatherUnavailableReason.locationUnavailable =>
          zh
              ? '无法定位，请检查定位服务'
              : pt
              ? 'Localização indisponível. Verifique o GPS.'
              : 'Location unavailable. Check location services.',
        _ => strings.weatherUnavailable,
      };
      final style = AppTypography.caption.copyWith(
        fontFamily: 'Urbanist',
        fontSize: 13,
        color: AppColors.textSecondary,
        height: 1.45,
      );
      final condition = weather?.conditionText.toLowerCase() ?? '';
      final icon = RegExp('clear|sun|limpo|sol|晴').hasMatch(condition)
          ? Icons.wb_sunny_outlined
          : RegExp('rain|chuva|雨').hasMatch(condition)
          ? Icons.water_drop_outlined
          : Icons.cloud_outlined;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xff23282f),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xffefd78f), size: 20),
                const SizedBox(width: 8),
                if (weather != null) ...[
                  Text(
                    '${weather.temperatureC.round()}°',
                    style: AppTypography.signalValue.copyWith(fontSize: 24),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    weather?.locationName ?? strings.preparationWeatherLabel,
                    style: style,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (weather != null)
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        indoor
                            ? strings.preparationWeatherOk
                            : weather.conditionText,
                        style: style,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (status == ActivityWeatherStatus.loading)
              Text(strings.preparationWeatherLoading, style: style)
            else if (weather != null) ...[
              Text(
                [
                  if (indoor)
                    strings.preparationIndoor
                  else
                    '${strings.preparationWeatherFeelsLike(weather.feelsLikeC.round())} · ${strings.preparationWeatherHumidity(weather.humidityPercent)} · ${weather.windSpeedKph.round()} km/h',
                  _presetNote(context),
                ].join(' '),
                style: style,
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(weather.provider),
                    content: Text(
                      [
                        weather.conditionText,
                        '${strings.preparationWeatherFeelsLike(weather.feelsLikeC.round())} · ${strings.preparationWeatherHumidity(weather.humidityPercent)} · ${weather.windSpeedKph.round()} km/h',
                        strings.preparationWeatherDisclaimer,
                      ].join('\n'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(strings.close),
                      ),
                    ],
                  ),
                ),
                child: Text(
                  '${weather.provider} · ${strings.preparationWeatherInfo} ⓘ',
                  style: style.copyWith(fontSize: 11),
                ),
              ),
            ] else ...[
              if (status == ActivityWeatherStatus.unavailable)
                Text(message, style: style),
              TextButton(
                onPressed: () => _weather.load(locale),
                child: Text(
                  status == ActivityWeatherStatus.unavailable
                      ? strings.preparationWeatherRetry
                      : strings.preparationWeatherFetch,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
