import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

import '../../../../core/auth/auth_session.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';
import '../../data/remote_home_feed.dart';
import '../../domain/home_feed.dart';
import '../../domain/home_models.dart';
import 'home_section_header.dart';

class HomeCycleSection extends StatefulWidget {
  const HomeCycleSection({
    required this.preview,
    required this.date,
    required this.today,
    this.config,
    this.onChanged,
    this.showHeader = true,
    super.key,
  });

  final HomeCyclePreview? preview;
  final DateTime date, today;
  final AppConfig? config;
  final VoidCallback? onChanged;
  final bool showHeader;

  @override
  State<HomeCycleSection> createState() => _HomeCycleSectionState();
}

class _HomeCycleSectionState extends State<HomeCycleSection> {
  HomeCyclePreview? _saved;
  bool _saving = false;
  final _token = AuthSession.instance.accessToken;

  HomeCyclePreview? get _cycle => _saved ?? widget.preview;

  @override
  void didUpdateWidget(covariant HomeCycleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preview != widget.preview) _saved = null;
  }

  void _open() => showAppContentSheet<void>(
    context,
    (_) => _CycleEditor(
      cycle: _cycle,
      date: widget.date,
      today: widget.today,
      onLog: _log,
    ),
  );

  Future<HomeCyclePreview?> _log(DateTime start, bool trackTemperature) async {
    if (_saving) return null;
    _saving = true;
    final client = ApiClient.configured(config: widget.config);
    try {
      final cycle = _cycle;
      if (cycle?.demo == true) {
        final saved = HomeCyclePreview(
          demo: true,
          settings: cycle!.settings,
          periodStarts: [...cycle.periodStarts, start],
          temperatures: cycle.temperatures,
        );
        if (mounted) setState(() => _saved = saved);
        return saved;
      }
      if (_token == null || _token != AuthSession.instance.accessToken) {
        return null;
      }
      final settings = await client.request(
        'GET',
        '/me/cycle/settings',
        expectedAccessToken: _token,
      );
      final date = homeDateKey(start);
      final known =
          cycle?.periodStarts.any((d) => homeDateKey(d) == date) ?? false;
      if (!known) {
        await client.request(
          'POST',
          '/me/cycle/records',
          expectedAccessToken: _token,
          body: {'startedOn': date},
        );
      }
      final previous = settings['lastPeriodStartedOn'] as String?;
      final activate = settings['trackingEnabled'] != true;
      final updateLatest = previous == null || date.compareTo(previous) > 0;
      if (activate ||
          updateLatest ||
          settings['temperatureTracking'] != trackTemperature) {
        await client.request(
          'PUT',
          '/me/cycle/settings',
          expectedAccessToken: _token,
          body: {
            for (final key in const [
              'reproductiveStage',
              'typicalCycleDays',
              'typicalPeriodDays',
              'contraceptiveMethod',
              'cycleGoal',
              'fertilePredictionEnabled',
              'periodReminderEnabled',
              'periodReminderDays',
            ])
              if (settings[key] != null && settings[key] != '')
                key: settings[key],
            'reproductiveStage': settings['reproductiveStage'] ?? 'unspecified',
            'trackingEnabled': true,
            'temperatureTracking': trackTemperature,
            'lastPeriodStartedOn': updateLatest ? date : previous,
          },
        );
      }
      final saved = await RemoteHomeFeed(client).loadCycle(widget.date);
      if (mounted && _token == AuthSession.instance.accessToken) {
        setState(() => _saved = saved);
        widget.onChanged?.call();
      }
      return saved;
    } finally {
      client.close();
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cycle = _cycle;
    final day = cycle?.dayOfCycle(widget.date);
    final length = cycle?.cycleDays;
    final withinWindow = day != null && length != null && day <= length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeader) ...[
          HomeSectionHeader(
            title: l.homeCycle,
            iconAsset: 'assets/icons/site/home-cycle-title.svg',
            onViewAll: _open,
          ),
          const SizedBox(height: 8),
        ],
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppHomeStyle.edge),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppHomeStyle.panel,
            borderRadius: BorderRadius.circular(AppHomeStyle.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cycle?.enabled == true) ...[
                Text(
                  (withinWindow
                          ? ((cycle?.demo == true
                                    ? '${l.homeCycleLuteal} · '
                                    : '') +
                                l.homeCycleDayCount(day, length))
                          : l.homeCycleTemperature)
                      .toUpperCase(),
                  style: AppHomeStyle.kicker,
                ),
                if (withinWindow) ...[
                  const SizedBox(height: 5),
                  Text(
                    l.homeCycleUntil(length - day),
                    style: AppHomeStyle.body.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (cycle!.temperatures.isEmpty)
                  Text(l.homeCycleTemperatureEmpty, style: AppHomeStyle.label)
                else
                  _CycleChart(cycle: cycle, date: widget.date),
              ] else ...[
                Text(l.homeCycleLogHint, style: AppHomeStyle.body),
                const SizedBox(height: 9),
                AppGlassPill(label: l.homeCycleTracking, onPressed: _open),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CycleEditor extends StatefulWidget {
  const _CycleEditor({
    required this.cycle,
    required this.date,
    required this.today,
    required this.onLog,
  });
  final HomeCyclePreview? cycle;
  final DateTime date, today;
  final Future<HomeCyclePreview?> Function(DateTime, bool) onLog;

  @override
  State<_CycleEditor> createState() => _CycleEditorState();
}

class _CycleEditorState extends State<_CycleEditor> {
  late HomeCyclePreview? _cycle = widget.cycle;
  late bool _trackTemperature = _cycle?.settings['temperatureTracking'] == true;
  bool _saving = false;

  Future<void> _record() async {
    final date = await showDatePicker(
      context: context,
      initialDate: widget.date.isAfter(widget.today)
          ? widget.today
          : widget.date,
      firstDate: DateTime(widget.today.year - 2),
      lastDate: widget.today,
      helpText: context.l10n.homeCycleStart,
    );
    if (!mounted || date == null) return;
    setState(() => _saving = true);
    try {
      final saved = await widget.onLog(date, _trackTemperature);
      if (mounted && saved != null) setState(() => _cycle = saved);
    } catch (_) {
      if (mounted) {
        AppNotice.show(
          context,
          kind: AppNoticeKind.error,
          message: context.l10n.homeCycleSaveError,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final starts = _cycle?.periodStarts.reversed.take(5) ?? const <DateTime>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
      children: [
        Text(l.homeCycle, style: AppHomeStyle.section),
        const SizedBox(height: 10),
        Text(l.homeCycleLogHint, style: AppHomeStyle.body),
        if (_cycle?.demo != true)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.homeCycleTemperature),
            value: _trackTemperature,
            onChanged: _saving
                ? null
                : (value) => setState(() => _trackTemperature = value),
          ),
        const SizedBox(height: 16),
        for (final start in starts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month_outlined),
            title: Text(DateFormat.yMMMd(l.localeName).format(start)),
            subtitle: Text(l.homeCycleStart),
          ),
        const SizedBox(height: 12),
        AppButton(
          label: l.homeCycleRecord,
          onPressed: _saving ? null : _record,
          loading: _saving,
        ),
      ],
    );
  }
}

class _CycleChart extends StatefulWidget {
  const _CycleChart({required this.cycle, required this.date});

  final HomeCyclePreview cycle;
  final DateTime date;

  @override
  State<_CycleChart> createState() => _CycleChartState();
}

class _CycleChartState extends State<_CycleChart> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final points = widget.cycle.temperatures;
    final start = homeDay(widget.date, 27);
    final point =
        points.where((p) => p.date == _selected).firstOrNull ?? points.last;
    final value = NumberFormat('+0.0;-0.0', l.localeName).format(point.value);
    final cycleStart = widget.cycle.lastStart(widget.date);
    final periodDays = widget.cycle.periodDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${DateFormat.MMMd(l.localeName).format(point.date)} · $value °C',
          style: AppHomeStyle.label,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 30,
          children: [
            Text(
              DateFormat.MMMd(l.localeName).format(homeDay(start, -4)),
              style: AppHomeStyle.label,
            ),
            Text(
              DateFormat.MMMd(l.localeName).format(homeDay(start, -14)),
              style: AppHomeStyle.label,
            ),
          ],
        ),
        const SizedBox(height: 5),
        LayoutBuilder(
          builder: (context, limits) {
            return GestureDetector(
              onTapDown: (e) {
                final day =
                    (e.localPosition.dx /
                            math.max(1.0, limits.maxWidth - 27) *
                            28)
                        .floor()
                        .clamp(0, 27)
                        .toInt();
                final date = homeDay(start, -day);
                setState(() => _selected = date);
              },
              child: CustomPaint(
                size: Size(limits.maxWidth, 288),
                painter: _Temperatures(
                  start: start,
                  points: points,
                  selected: point.date,
                  cycleStart: cycleStart,
                  periodDays: periodDays,
                  demo: widget.cycle.demo,
                  locale: l.localeName,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 13,
          runSpacing: 6,
          children: [
            _legend(l.homeCycleTemperature, AppColors.textPrimary),
            if (periodDays != null)
              _legend(l.homeCyclePeriodPhase, AppHomeStyle.menstruation),
            if (widget.cycle.demo) ...[
              _legend(l.homeCycleFollicular, AppHomeStyle.follicular),
              _legend(l.homeCycleOvulation, AppHomeStyle.ovulation),
              _legend(l.homeCycleLuteal, AppHomeStyle.luteal),
            ],
          ],
        ),
      ],
    );
  }

  Widget _legend(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.square_rounded, size: 7, color: color),
      const SizedBox(width: 4),
      Flexible(
        child: Text(label, style: AppHomeStyle.label.copyWith(fontSize: 11)),
      ),
    ],
  );
}

class _Temperatures extends CustomPainter {
  const _Temperatures({
    required this.start,
    required this.points,
    required this.selected,
    this.cycleStart,
    this.periodDays,
    required this.demo,
    required this.locale,
  });
  final DateTime start, selected;
  final DateTime? cycleStart;
  final int? periodDays;
  final bool demo;
  final String locale;
  final List<({DateTime date, double value})> points;

  int _offset(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;

  @override
  void paint(Canvas canvas, Size size) {
    final chartWidth = math.max(1.0, size.width - 27);
    final width = chartWidth / 28;
    final bottom = size.height;
    final center = bottom * .57;
    final measuredPeak = points.fold<double>(
      .6,
      (max, p) => math.max(max, p.value.abs()),
    );
    final step = (measuredPeak * 5 / 3).ceil() / 5;
    final unit = bottom * .39 / (step * 3);
    void shade(int from, int to, Color color) {
      final left = from.clamp(0, 28);
      final right = to.clamp(0, 28);
      if (right > left) {
        canvas.drawRect(
          Rect.fromLTRB(left * width, 0, right * width, bottom),
          Paint()..color = color.withValues(alpha: .24),
        );
      }
    }

    if (cycleStart != null && periodDays != null) {
      final beginning = _offset(cycleStart!);
      shade(beginning, beginning + periodDays!, AppHomeStyle.menstruation);
      if (demo) {
        shade(beginning + periodDays!, beginning + 13, AppHomeStyle.follicular);
        shade(beginning + 13, beginning + 16, AppHomeStyle.ovulation);
        shade(beginning + 16, beginning + 21, AppHomeStyle.luteal);
      }
    }
    final guides = Paint()..color = AppHomeStyle.divider;
    final format = NumberFormat('+0.0;-0.0', locale);
    for (var i = -2; i <= 3; i++) {
      final y = center - i * unit * step;
      canvas.drawLine(Offset(0, y), Offset(chartWidth, y), guides);
      final label = TextPainter(
        text: TextSpan(
          text: i == 0 ? '0' : format.format(i * step),
          style: AppHomeStyle.label.copyWith(fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 27);
      label.paint(canvas, Offset(size.width - label.width, y));
      label.dispose();
    }
    for (final item in points) {
      final offset = _offset(item.date);
      if (offset < 0 || offset >= 28) continue;
      final x = (offset + .5) * width;
      final y = center - item.value * unit;
      final bar = Rect.fromLTRB(
        x - width * .34,
        math.min(y, center),
        x + width * .34,
        math.max(y, center),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar, const Radius.circular(2)),
        Paint()
          ..color = AppColors.textPrimary.withValues(
            alpha: item.date == selected ? 1 : .73,
          ),
      );
    }
    final marker = (_offset(selected) + .5) * width;
    canvas.drawLine(
      Offset(marker, 0),
      Offset(marker, bottom),
      Paint()..color = AppColors.textSecondary,
    );
  }

  @override
  bool shouldRepaint(_Temperatures old) =>
      old.points != points ||
      old.selected != selected ||
      old.start != start ||
      old.cycleStart != cycleStart ||
      old.periodDays != periodDays ||
      old.demo != demo ||
      old.locale != locale;
}
