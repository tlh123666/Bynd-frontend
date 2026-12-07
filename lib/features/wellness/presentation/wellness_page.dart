import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../design_system/components/app_reference_page.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../shared/widgets/day_strip.dart';
import '../data/wellness_repository.dart';

class WellnessPage<T> extends StatefulWidget {
  const WellnessPage({
    required this.title,
    required this.initialDate,
    required this.load,
    required this.sections,
    this.demo = false,
    this.trailing,
    super.key,
  });

  final String title;
  final DateTime initialDate;
  final Future<T> Function(DateTime, bool) load;
  final List<Widget> Function(
    BuildContext,
    T,
    DateTime,
    Future<void> Function(),
  )
  sections;
  final Widget Function(T, Future<void> Function())? trailing;
  final bool demo;

  @override
  State<WellnessPage<T>> createState() => _WellnessPageState<T>();
}

class _WellnessPageState<T> extends State<WellnessPage<T>> {
  late int _day;
  T? _data;
  bool _failed = false, _loading = true;
  int _version = 0;

  DateTime get _today => DateUtils.dateOnly(DateTime.now());
  DateTime get _date => DateUtils.addDaysToDate(_today, -_day);

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate;
    final today = _today;
    _day = DateTime.utc(today.year, today.month, today.day)
        .difference(DateTime.utc(initial.year, initial.month, initial.day))
        .inDays
        .clamp(0, 29);
    unawaited(_reload());
  }

  Future<void> _reload({bool clear = false}) async {
    final date = _date;
    final version = ++_version;
    setState(() {
      if (clear) _data = null;
      _loading = true;
      _failed = false;
    });
    try {
      final data = await widget.load(date, false);
      if (!mounted || version != _version) return;
      setState(() {
        _data = data;
        _loading = false;
      });
      if (_day == 0 && !widget.demo) unawaited(_getDirection(date, version));
    } catch (_) {
      if (!mounted || version != _version) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _getDirection(DateTime date, int version) async {
    try {
      final data = await widget.load(date, true);
      if (mounted && version == _version) setState(() => _data = data);
    } catch (_) {
      // The rules-based direction remains available.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final data = _data;
    return AppReferencePage(
      title: widget.title,
      trailing: data == null || _loading || widget.demo
          ? null
          : widget.trailing?.call(data, _reload),
      body: (inset) => Column(
        children: [
          SizedBox(height: inset),
          DayStrip(
            day: _day,
            showCalendarIcon: true,
            onDayChanged: (day) {
              if (day == _day) return;
              setState(() => _day = day);
              unawaited(_reload(clear: true));
            },
          ),
          Expanded(
            child: data == null
                ? Center(
                    child: _loading
                        ? const AppLoadingIndicator()
                        : AppButton(label: l.homeRetry, onPressed: _reload),
                  )
                : RefreshIndicator(
                    onRefresh: _reload,
                    child: ListView(
                      key: ValueKey(_day),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
                      children: [
                        if (_failed)
                          AppNotice(
                            kind: AppNoticeKind.error,
                            message: l.homeUnavailable,
                          ),
                        ...widget.sections(context, data, _date, _reload),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class WellnessSection extends StatelessWidget {
  const WellnessSection(this.title, this.children, {this.trailing, super.key});
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppHealthStyle.section)),
            ?trailing,
          ],
        ),
        const SizedBox(height: 9),
        ...children,
      ],
    ),
  );
}

class WellnessValue extends StatelessWidget {
  const WellnessValue(this.name, this.value, {super.key});
  final String name, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(name, style: AppHealthStyle.body)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.listItem,
          ),
        ),
      ],
    ),
  );
}

String wellnessNumber(
  BuildContext context,
  num? value, {
  String unit = '',
  bool signed = false,
}) {
  if (value == null) return '—';
  final formatted = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  )..maximumFractionDigits = 1;
  return '${signed && value > 0 ? '+' : ''}${formatted.format(value)}${unit.isEmpty ? '' : ' $unit'}';
}

String wellnessTime(BuildContext context, int? minute) {
  if (minute == null) return '—';
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

class WellnessDirectionCard extends StatelessWidget {
  const WellnessDirectionCard(this.direction, {super.key});
  final WellnessDirection direction;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final texts = <String, String>{
      'log_meal': l.metDirectionLog,
      'complete_meal': l.metDirectionComplete,
      'review_protein': l.metDirectionProtein,
      'review_week': l.metDirectionWeek,
      'collect_nights': l.rhythmDirectionCollect,
      'steady_schedule': l.rhythmDirectionSteady,
      'keep_wake_target': l.rhythmDirectionWake,
      'wind_down': l.rhythmDirectionWindDown,
    };
    final actions = direction.actions
        .map((action) => texts[action])
        .whereType<String>()
        .take(3);
    if (actions.isEmpty) return const SizedBox.shrink();
    return WellnessSection(l.wellnessDirection, [
      AppGradientCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (direction.fromAtlas)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l.wellnessAtlasDirection,
                  style: AppHealthStyle.small,
                ),
              ),
            for (final action in actions)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.explore_outlined,
                      size: 17,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 9),
                    Expanded(child: Text(action, style: AppHealthStyle.body)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}
