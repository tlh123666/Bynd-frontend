import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/utils/local_timezone.dart';
import '../../design_system/design_system.dart';
import '../../shared/widgets/month_calendar.dart';

class CycleCalendarSelection {
  const CycleCalendarSelection({
    this.date,
    this.destination,
    this.openDiary = false,
  });
  final DateTime? date;
  final int? destination;
  final bool openDiary;
}

class _PhaseMark {
  const _PhaseMark(this.phase, this.predicted);
  final String phase;
  final bool predicted;
}

Future<CycleCalendarSelection?> showCycleCalendar({
  required BuildContext context,
  required DateTime selectedDate,
  required ApiClient api,
  DateTime? recordedStart,
}) => showGeneralDialog<CycleCalendarSelection>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.transparent,
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (_, _, _) => CycleCalendarPage(
    selectedDate: selectedDate,
    api: api,
    recordedStart: recordedStart,
  ),
  transitionBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

class CycleCalendarPage extends StatefulWidget {
  const CycleCalendarPage({
    super.key,
    required this.selectedDate,
    required this.api,
    this.recordedStart,
    this.today,
  });
  final DateTime selectedDate;
  final DateTime? recordedStart, today;
  final ApiClient api;
  @override
  State<CycleCalendarPage> createState() => _CycleCalendarPageState();
}

class _CycleCalendarPageState extends State<CycleCalendarPage> {
  late final _today = DateUtils.dateOnly(widget.today ?? DateTime.now());
  late DateTime _month = DateTime(
    widget.selectedDate.year,
    widget.selectedDate.month,
  );
  final Set<DateTime> _recorded = {};
  final Map<String, _PhaseMark> _phases = {};
  bool _failed = false, _closing = false;
  int _loadEpoch = 0;

  void _changeMonth(DateTime month) {
    setState(() {
      _month = month;
      _phases.clear();
    });
    _load();
  }

  void _finish(CycleCalendarSelection? result) {
    if (_closing || ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    Navigator.pop(context, result);
  }

  @override
  void initState() {
    super.initState();
    if (widget.recordedStart != null) {
      _recorded.add(DateUtils.dateOnly(widget.recordedStart!));
    }
    _load();
  }

  Future<void> _load() async {
    final epoch = ++_loadEpoch;
    final month = _month;
    Map<String, dynamic>? data, calendar;
    try {
      data = await widget.api.request(
        'GET',
        ApiEndpoints.cycleRecords,
        queryParameters: {'pageSize': '100'},
      );
    } catch (_) {
      // A failed records request must not hide a usable calendar response.
    }
    if (!mounted || epoch != _loadEpoch) return;
    try {
      calendar = await widget.api.request(
        'GET',
        ApiEndpoints.cycleCalendar,
        queryParameters: {
          'startDate': _dateKey(DateTime(month.year, month.month)),
          'endDate': _dateKey(DateTime(month.year, month.month + 1, 0)),
          'timezone': localIanaTimezone(),
        },
      );
    } catch (_) {
      // Existing records remain usable when prediction is unavailable.
    }
    if (!mounted || epoch != _loadEpoch) return;
    final recorded = <DateTime>{};
    for (final row in (data?['items'] as List? ?? []).whereType<Map>()) {
      final start = DateTime.tryParse(row['startedOn']?.toString() ?? '');
      if (start == null) continue;
      final end = DateTime.tryParse(row['endedOn']?.toString() ?? '') ?? start;
      var day = DateUtils.dateOnly(start);
      for (
        var i = 0;
        i < 366 && !day.isAfter(end) && !day.isAfter(_today);
        i++
      ) {
        recorded.add(day);
        day = DateTime(day.year, day.month, day.day + 1);
      }
    }
    final marks = <String, _PhaseMark>{};
    final predictionAvailable = calendar?['available'] == true;
    for (final row in (calendar?['days'] as List? ?? []).whereType<Map>()) {
      final date = row['date']?.toString(), phase = row['phase']?.toString();
      if (date == null || phase == null) continue;
      final predicted = row['predicted'] != false;
      // Honour the server gate, including responses from an older deployment
      // that still includes estimated markers while available is false.
      if (!predictionAvailable && !(phase == 'menstrual' && !predicted)) {
        continue;
      }
      marks[date] = _PhaseMark(phase, predicted);
    }
    setState(() {
      if (data != null) {
        _recorded
          ..clear()
          ..addAll(recorded);
      }
      _phases
        ..clear()
        ..addAll(marks);
      _failed = data == null && calendar == null;
    });
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _copy(String pt, String en, String zh) =>
      switch (Localizations.localeOf(context).languageCode) {
        'zh' => zh,
        'en' => en,
        _ => pt,
      };
  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _finish(null),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: const ColoredBox(color: Color(0x70111519)),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 175,
          left: MediaQuery.sizeOf(context).width * .28,
          width: 165,
          height: 170,
          child: IgnorePointer(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0x5C9B85DF),
                      Color(0x149B85DF),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(40, 24, 40, 150),
            child: Column(
              children: [
                AppMonthCalendar(
                  month: _month,
                  selectedDate: widget.selectedDate,
                  dayExtent: 58,
                  headingGap: 4,
                  isEnabled: (d) => !d.isAfter(_today),
                  onPreviousMonth: _month.year <= 1900 && _month.month == 1
                      ? null
                      : () => _changeMonth(
                          DateTime(_month.year, _month.month - 1),
                        ),
                  onNextMonth:
                      _month.isBefore(DateTime(_today.year + 1, _today.month))
                      ? () => _changeMonth(
                          DateTime(_month.year, _month.month + 1),
                        )
                      : null,
                  onSelect: (date) =>
                      _finish(CycleCalendarSelection(date: date)),
                  markerBuilder: _marker,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _legend(
                      _copy('Menstruação', 'Menstruation', '经期'),
                      const Color(0xFFD36278),
                    ),
                    _legend(
                      _copy('Folicular', 'Follicular', '卵泡期'),
                      const Color(0xFFEDA88D),
                    ),
                    _legend(
                      _copy('Janela fértil', 'Fertile window', '易孕窗口'),
                      const Color(0xFF716695),
                    ),
                    _legend(
                      _copy('Ovulação', 'Ovulation', '排卵'),
                      const Color(0xFFEDE8F5),
                    ),
                    _legend(
                      _copy('Lútea', 'Luteal', '黄体期'),
                      const Color(0xFF9B85DF),
                    ),
                    Text(
                      _copy(
                        'apagado = previsão',
                        'faded = prediction',
                        '淡色 = 预测',
                      ),
                      style: _style,
                    ),
                  ],
                ),
                if (_failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: TextButton(
                      onPressed: _load,
                      child: Text(
                        _copy(
                          'Tentar carregar os registros',
                          'Retry loading records',
                          '重试加载记录',
                        ),
                        style: _style,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AppBottomNav(
            selectedIndex: null,
            onDestinationSelected: (index) =>
                _finish(CycleCalendarSelection(destination: index)),
            onMorePressed: () =>
                _finish(const CycleCalendarSelection(openDiary: true)),
          ),
        ),
      ],
    ),
  );

  /// Recorded period days keep the solid menstrual dot. Other days show the
  /// calendar-method phase in its legend colour; predicted phases are faded.
  Widget? _marker(DateTime date) {
    if (_recorded.contains(date)) {
      return Container(
        width: 5,
        height: 5,
        decoration: const BoxDecoration(
          color: Color(0xFFD36278),
          shape: BoxShape.circle,
        ),
      );
    }
    final mark = _phases[_dateKey(date)];
    if (mark == null) return null;
    final color = _phaseColor(mark.phase);
    if (color == null) return null;
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: mark.predicted ? color.withValues(alpha: .5) : color,
        shape: BoxShape.circle,
      ),
    );
  }

  Color? _phaseColor(String phase) => switch (phase) {
    'menstrual' => const Color(0xFFD36278),
    'follicular' => const Color(0xFFEDA88D),
    'fertile' => const Color(0xFF716695),
    'ovulation' => const Color(0xFFEDE8F5),
    'luteal' => const Color(0xFF9B85DF),
    _ => null,
  };

  static const _style = TextStyle(
    fontFamily: AppFontFamilies.urbanist,
    fontSize: 11,
    color: Color(0x80F4F5F7),
    height: 1.3,
  );
  Widget _legend(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 4,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: _style),
    ],
  );
}
