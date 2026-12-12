import 'dart:ui';
import 'month_calendar.dart';

import 'package:flutter/material.dart';

import '../../design_system/tokens/app_colors.dart';
import '../../design_system/tokens/app_dimensions.dart';
import '../../design_system/tokens/app_typography.dart';
import '../../l10n/app_localizations_context.dart';

/// 日期带上方日历的配色；活动页使用原型中的暖色顶部光晕。
enum DayStripTone { neutral, ember, diary }

/// 显示原型风格的月历，返回所选日期距离今天的天数。
Future<int?> showDayCalendar({
  required BuildContext context,
  required int selectedDay,
  required int daysCount,
  required DayStripTone tone,
  bool useRootNavigator = true,
}) {
  return showGeneralDialog<int>(
    context: context,
    useRootNavigator: useRootNavigator,
    barrierDismissible: false,
    barrierLabel: context.l10n.closeCalendar,
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => _DayCalendarOverlay(
      selectedDay: selectedDay,
      daysCount: daysCount,
      tone: tone,
    ),
  );
}

class _DayCalendarOverlay extends StatefulWidget {
  const _DayCalendarOverlay({
    required this.selectedDay,
    required this.daysCount,
    required this.tone,
  });

  final int selectedDay;
  final int daysCount;
  final DayStripTone tone;

  @override
  State<_DayCalendarOverlay> createState() => _DayCalendarOverlayState();
}

class _DayCalendarOverlayState extends State<_DayCalendarOverlay>
    with SingleTickerProviderStateMixin {
  late final DateTime _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _month = _monthForDay(widget.selectedDay);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    reverseDuration: const Duration(milliseconds: 380),
  );
  bool _isClosing = false;

  DateTime get _firstAvailableDay =>
      DateTime(_today.year, _today.month, _today.day - widget.daysCount + 1);

  DateTime _monthForDay(int day) {
    final selected = DateTime(_today.year, _today.month, _today.day - day);
    return DateTime(selected.year, selected.month);
  }

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeAreaTop = MediaQuery.paddingOf(context).top;
    // 原型 CSS 在设备未提供安全区变量时使用 47px 作为顶部回退值。
    final topInset = safeAreaTop > 0 ? safeAreaTop : 47.0;
    final fade = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    final diary = widget.tone == DayStripTone.diary;
    final blur = diary ? 14.0 : 22.0;
    final slide = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(.32, .72, 0, 1),
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: FadeTransition(
              opacity: fade,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: diary
                    ? const ColoredBox(color: Color(0x59080A0E))
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: widget.tone == DayStripTone.ember
                                ? const [
                                    Color(0xF51A1614),
                                    Color(0xF5141211),
                                    Color(0xF5100F0F),
                                  ]
                                : const [
                                    Color(0xF5141C26),
                                    Color(0xE60C0F14),
                                    Color(0xDB080A0E),
                                  ],
                          ),
                        ),
                      ),
              ),
            ),
          ),
          Positioned.fill(
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -1.05),
                end: Offset.zero,
              ).animate(slide),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (!diary)
                    _CalendarBackdrop(
                      key: const ValueKey('day-calendar-background'),
                      tone: widget.tone,
                    ),
                  Positioned(
                    top: topInset + 80,
                    left: 24,
                    right: 24,
                    bottom: 30,
                    child: SingleChildScrollView(
                      child: _CalendarContent(
                        month: _month,
                        today: _today,
                        firstAvailableDay: _firstAvailableDay,
                        selectedDay: widget.selectedDay,
                        monthNames: _monthNames(context),
                        weekdays: _weekdays(context),
                        canGoBack: _month.isAfter(
                          DateTime(
                            _firstAvailableDay.year,
                            _firstAvailableDay.month,
                          ),
                        ),
                        canGoForward: _month.isBefore(
                          DateTime(_today.year, _today.month),
                        ),
                        onPreviousMonth: () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month - 1),
                        ),
                        onNextMonth: () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month + 1),
                        ),
                        onSelectDay: (day) => _close(day),
                      ),
                    ),
                  ),
                  Positioned(
                    top: topInset + 12,
                    left: 10,
                    child: IconButton(
                      tooltip: context.l10n.closeCalendar,
                      onPressed: () => _close(null),
                      icon: const Icon(Icons.close, size: 23),
                      color: AppColors.textPrimary,
                      constraints: const BoxConstraints.tightFor(
                        width: 44,
                        height: 44,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _close(int? day) async {
    if (_isClosing) return;
    _isClosing = true;
    await _controller.reverse();
    if (mounted) Navigator.of(context).pop(day);
  }

  List<String> _monthNames(BuildContext context) =>
      context.l10n.localeName == 'en'
      ? const [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ]
      : const [
          'Janeiro',
          'Fevereiro',
          'Março',
          'Abril',
          'Maio',
          'Junho',
          'Julho',
          'Agosto',
          'Setembro',
          'Outubro',
          'Novembro',
          'Dezembro',
        ];

  List<String> _weekdays(BuildContext context) => [
    context.l10n.calendarWeekdayMon,
    context.l10n.calendarWeekdayTue,
    context.l10n.calendarWeekdayWed,
    context.l10n.calendarWeekdayThu,
    context.l10n.calendarWeekdayFri,
    context.l10n.calendarWeekdaySat,
    context.l10n.calendarWeekdaySun,
  ];
}

class _CalendarBackdrop extends StatelessWidget {
  const _CalendarBackdrop({required this.tone, super.key});

  final DayStripTone tone;

  @override
  Widget build(BuildContext context) {
    final isEmber = tone == DayStripTone.ember;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isEmber ? const Color(0xFF141211) : AppColors.background,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isEmber
              ? const [
                  Color(0xBF5C3A28),
                  Color(0x7342281C),
                  Color(0x331A1614),
                  Colors.transparent,
                ]
              : const [
                  Color(0x332C3A4E),
                  Color(0x1414181D),
                  Colors.transparent,
                ],
          stops: isEmber ? const [0, .16, .30, .42] : const [0, .2, .42],
        ),
      ),
    );
  }
}

class _CalendarContent extends StatelessWidget {
  const _CalendarContent({
    required this.month,
    required this.today,
    required this.firstAvailableDay,
    required this.selectedDay,
    required this.monthNames,
    required this.weekdays,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSelectDay,
  });

  final DateTime month;
  final DateTime today;
  final DateTime firstAvailableDay;
  final int selectedDay;
  final List<String> monthNames;
  final List<String> weekdays;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppMonthCalendar(
        dateKeyBuilder: (date) => ValueKey(
          'day-calendar-date-${DateTime.utc(today.year, today.month, today.day).difference(DateTime.utc(date.year, date.month, date.day)).inDays}',
        ),
        month: month,
        selectedDate: DateTime(
          today.year,
          today.month,
          today.day - selectedDay,
        ),
        onPreviousMonth: canGoBack ? onPreviousMonth : null,
        onNextMonth: canGoForward ? onNextMonth : null,
        isEnabled: (date) =>
            !date.isAfter(today) && !date.isBefore(firstAvailableDay),
        onSelect: (date) => onSelectDay(
          DateTime.utc(
            today.year,
            today.month,
            today.day,
          ).difference(DateTime.utc(date.year, date.month, date.day)).inDays,
        ),
      ),
      const SizedBox(height: 20),
      const _RecoveryLegend(),
    ],
  );
}

/// 图例只解释原型中的颜色名称，不表示某一天已有恢复数据。
class _RecoveryLegend extends StatelessWidget {
  const _RecoveryLegend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 6,
      children: [
        _RecoveryLegendItem(
          label: context.l10n.goodRecovery,
          color: Color(0xFF86D4A3),
        ),
        _RecoveryLegendItem(
          label: context.l10n.mediumRecovery,
          color: Color(0xFFECD27C),
        ),
        _RecoveryLegendItem(
          label: context.l10n.lowRecovery,
          color: Color(0xFFEE9A94),
        ),
      ],
    );
  }
}

class _RecoveryLegendItem extends StatelessWidget {
  const _RecoveryLegendItem({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 2.4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadii.pillBorder,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.textPrimary.withValues(alpha: .6),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
