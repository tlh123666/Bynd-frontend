import 'package:flutter/material.dart';
import '../../design_system/tokens/app_typography.dart';
import '../../l10n/app_localizations_context.dart';

/// Shared Monday-first month grid. Feature pages supply dots and legends;
/// date arithmetic, month navigation and selection stay consistent.
class AppMonthCalendar extends StatelessWidget {
  const AppMonthCalendar({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.onSelect,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.markerBuilder,
    this.dateKeyBuilder,
    this.isEnabled,
    this.dayExtent = 52,
    this.headingGap = 16,
  });
  final DateTime month, selectedDate;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback? onPreviousMonth, onNextMonth;
  final Widget? Function(DateTime)? markerBuilder;
  final Key Function(DateTime)? dateKeyBuilder;
  final bool Function(DateTime)? isEnabled;
  final double dayExtent, headingGap;
  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final labels = [
      strings.calendarWeekdayMon,
      strings.calendarWeekdayTue,
      strings.calendarWeekdayWed,
      strings.calendarWeekdayThu,
      strings.calendarWeekdayFri,
      strings.calendarWeekdaySat,
      strings.calendarWeekdaySun,
    ];
    final monthName = MaterialLocalizations.of(
      context,
    ).formatMonthYear(month).replaceAll(' de ', ' ');
    final offset = DateTime(month.year, month.month).weekday - 1;
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final rows = ((offset + count) / 7).ceil();
    const color = Color(0xFFF4F5F7);
    TextStyle style(double size, Color c) => TextStyle(
      fontFamily: AppFontFamilies.urbanist,
      fontSize: size,
      color: c,
      height: 1.2,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('month-calendar-previous'),
              tooltip: strings.previousMonth,
              onPressed: onPreviousMonth,
              icon: const Icon(Icons.chevron_left, size: 28, color: color),
            ),
            Expanded(
              child: Text(
                monthName.isEmpty
                    ? ''
                    : '${monthName[0].toUpperCase()}${monthName.substring(1)}',
                textAlign: TextAlign.center,
                style: style(20, color),
              ),
            ),
            IconButton(
              key: const Key('month-calendar-next'),
              tooltip: strings.nextMonth,
              onPressed: onNextMonth,
              icon: const Icon(Icons.chevron_right, size: 28, color: color),
            ),
          ],
        ),
        SizedBox(height: headingGap),
        Row(
          children: labels
              .map(
                (d) => Expanded(
                  child: Text(
                    d.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: style(
                      11,
                      const Color(0x80F4F5F7),
                    ).copyWith(letterSpacing: 1.2),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: rows * dayExtent,
          child: GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rows * 7,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: dayExtent,
            ),
            itemBuilder: (context, index) {
              final number = index - offset + 1;
              if (number < 1 || number > count) return const SizedBox.shrink();
              final date = DateTime(month.year, month.month, number);
              final selected = DateUtils.isSameDay(date, selectedDate),
                  enabled = isEnabled?.call(date) ?? true;
              return Semantics(
                selected: selected,
                button: true,
                label: MaterialLocalizations.of(context).formatFullDate(date),
                child: Center(
                  child: GestureDetector(
                    key:
                        dateKeyBuilder?.call(date) ??
                        ValueKey(
                          'month-calendar-date-${date.year}-${date.month}-${date.day}',
                        ),
                    behavior: HitTestBehavior.opaque,
                    onTap: enabled ? () => onSelect(date) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF2B3035)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$number',
                            style: style(
                              16,
                              enabled ? color : const Color(0x66F4F5F7),
                            ),
                          ),
                          if (markerBuilder != null) ...[
                            const SizedBox(height: 4),
                            SizedBox(height: 5, child: markerBuilder!(date)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
