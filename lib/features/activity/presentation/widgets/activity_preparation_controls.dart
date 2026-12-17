import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoSwitch;
import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../application/activity_weather_controller.dart';
import '../../application/activity_location_controller.dart';

import 'activity_weather_badge.dart';
import '../../data/training_goal.dart';
import '../../domain/models/activity_type.dart';

String _level(BuildContext context, int value) {
  final s = context.l10n;
  return value < 35
      ? s.preparationLoadLevel
      : value < 55
      ? s.activityDetailZoneModerate.toUpperCase()
      : s.registrationHigh.toUpperCase();
}

class ActivityPreparationControls extends StatefulWidget {
  const ActivityPreparationControls({
    required this.activity,
    required this.owner,
    required this.onStart,
    this.onPlan,
    this.weather,
    this.location,
    this.revision = 0,
    this.loadGoal = TrainingGoal.fetch,
    super.key,
  });
  final ActivityWeatherController? weather;
  final ActivityLocationController? location;
  final ActivityType activity;
  final String? owner;
  final int revision;
  final Future<TrainingGoal?> Function() loadGoal;
  final ValueChanged<int?> onStart;
  final ValueChanged<TrainingGoal?>? onPlan;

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

  TrainingGoal? _plan;
  int? _manual;
  bool _enabled = true;
  bool _loading = false;
  bool _failed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(ActivityPreparationControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.owner != widget.owner) {
      _manual = null;
      _enabled = true;
    }
    if (oldWidget.owner != widget.owner ||
        oldWidget.revision != widget.revision ||
        oldWidget.activity.isTraining != widget.activity.isTraining) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final request = ++_generation;
    final owner = widget.owner;
    _plan = null;
    _failed = false;
    _loading = owner != null && owner.isNotEmpty && widget.activity.isTraining;
    if (!_loading) return;
    try {
      final plan = await widget.loadGoal();
      if (!mounted || request != _generation) return;
      setState(() {
        _plan = plan;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _generation) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _chooseGoal() async {
    final owner = widget.owner;
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xff14191f),
      showDragHandle: true,
      builder: (_) =>
          _GoalEditor(initial: _manual ?? _plan?.suggested ?? 0, plan: _plan),
    );
    if (!mounted || result == null || owner != widget.owner) return;
    setState(() {
      _manual = result;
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
    final goal = _manual ?? _plan?.suggested;
    final enabled = _enabled && goal != null;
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
                  _PreparationWeatherCard(
                    key: ObjectKey(widget.weather),
                    controller: widget.weather,
                    activity: widget.activity,
                    location: widget.location,
                  ),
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
                                  value: (goal ?? 0) / 100,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: Colors.white12,
                                  color: enabled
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
                                      enabled ? '$goal' : '–',
                                      style: AppTypography.signalValue.copyWith(
                                        fontSize: 24,
                                      ),
                                    ),
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: goal == null
                                                ? (_loading
                                                      ? strings.loading
                                                      : _failed
                                                      ? strings
                                                            .preparationLoadFailed
                                                      : strings
                                                            .preparationLoadUnavailable)
                                                : _manual == null
                                                ? (enabled
                                                      ? strings
                                                            .preparationLoadBase
                                                      : strings
                                                            .preparationLoadOff)
                                                : (enabled
                                                      ? strings
                                                            .preparationLoadChosen
                                                      : strings
                                                            .preparationLoadChosenOff),
                                          ),
                                          if (enabled) ...[
                                            const TextSpan(text: ' · '),
                                            TextSpan(
                                              text: _level(context, goal),
                                              style: TextStyle(
                                                fontSize: 11,
                                                letterSpacing: 1.2,
                                                color: goal < 35
                                                    ? const Color(0xff88d4a7)
                                                    : goal < 55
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
                      if (_failed && _manual == null)
                        IconButton(
                          tooltip: strings.workoutHistoryRetry,
                          icon: const Icon(Icons.refresh),
                          onPressed: () {
                            _refresh();
                            setState(() {});
                          },
                        ),
                      Semantics(
                        label: strings.preparationLoadTitle,
                        child: ActivityPreparationSwitch(
                          key: const ValueKey('load-goal-switch'),
                          value: enabled,
                          onChanged: (v) {
                            if (goal == null) {
                              _chooseGoal();
                            } else {
                              setState(() => _enabled = v);
                            }
                          },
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
                onPressed: () {
                  widget.onPlan?.call(_plan);
                  widget.onStart(enabled ? goal : null);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ActivityPreparationSwitch extends StatelessWidget {
  const ActivityPreparationSwitch({
    required this.value,
    required this.onChanged,
    super.key,
  });
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: AppRadii.pillBorder,
      border: Border.all(color: Colors.white24),
      boxShadow: value
          ? const [BoxShadow(color: Colors.white12, blurRadius: 16)]
          : null,
    ),
    child: CupertinoSwitch(
      value: value,
      activeTrackColor: Colors.white24,
      inactiveTrackColor: Colors.white10,
      inactiveThumbColor: const Color(0xffb5b7ba),
      onChanged: onChanged,
    ),
  );
}

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({required this.initial, required this.plan});
  final TrainingGoal? plan;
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
                  onPressed: widget.plan == null
                      ? null
                      : () => setState(() => value = widget.plan!.suggested),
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
              switch (widget.plan) {
                final plan? => s.preparationLoadPlan(
                  plan.current,
                  plan.suggested,
                  plan.high,
                  plan.low,
                  plan.projected(value),
                  plan.recovery,
                ),
                null => s.preparationLoadMissing,
              },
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
  final ActivityWeatherController? controller;
  const _PreparationWeatherCard({
    super.key,
    required this.controller,
    required this.activity,
    required this.location,
  });
  final ActivityLocationController? location;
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
          location: widget.location,
        );
      }
    });
  }

  late final ActivityWeatherController _weather =
      widget.controller ?? ActivityWeatherController();

  @override
  void dispose() {
    if (widget.controller == null) _weather.dispose();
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
          !widget.activity.hasRouteToggle ||
          widget.activity.category == ActivityCategory.recovery ||
          const {
            'ski-erg',
            'remo-ergometro',
            'esteira',
            'assault-bike',
            'spinning',
            'eliptico',
            'escada',
            'degraus',
          }.contains(widget.activity.id);
      if (_weather.unavailableReason ==
          ActivityWeatherUnavailableReason.permissionDenied) {
        return const SizedBox.shrink();
      }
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
                ].join(' '),
                style: style,
              ),
              const SizedBox(height: 6),
              WeatherNotice(weather: weather),
            ] else ...[
              if (status == ActivityWeatherStatus.unavailable)
                Text(message, style: style),
              TextButton(
                onPressed: () =>
                    _weather.load(locale, location: widget.location),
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
