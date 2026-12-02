import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';
import 'activity_frosted_sheet_header.dart';

/// 每个滚轮只维护临时索引；确认才把新值返回编辑表单。
class ActivityEditWheelPicker extends StatefulWidget {
  const ActivityEditWheelPicker({
    required this.title,
    required this.columns,
    super.key,
  });

  final String title;
  final List<ActivityWheelColumn> columns;

  static Future<List<int>?> show(
    BuildContext context, {
    required String title,
    required List<ActivityWheelColumn> columns,
  }) => AppFrostedModalSheet.show<List<int>>(
    context,
    showHandle: false,
    builder: (_) => ActivityEditWheelPicker(title: title, columns: columns),
  );

  @override
  State<ActivityEditWheelPicker> createState() =>
      _ActivityEditWheelPickerState();
}

class ActivityWheelColumn {
  const ActivityWheelColumn({
    required this.initial,
    required this.count,
    this.step = 1,
    this.minValue = 0,
    this.unit = '',
    this.padTwoDigits = false,
    this.format,
  });

  final int initial;
  final int count;
  final int step;
  final int minValue;
  final String unit;
  final bool padTwoDigits;
  final String Function(int)? format;
}

class _ActivityEditWheelPickerState extends State<ActivityEditWheelPicker> {
  late final List<int> _indices = [
    for (final column in widget.columns)
      ((column.initial - column.minValue) ~/ column.step).clamp(
        0,
        column.count - 1,
      ),
  ];
  late final List<FixedExtentScrollController> _controllers = [
    for (final index in _indices)
      FixedExtentScrollController(initialItem: index),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 274,
      child: Column(
        children: [
          ActivityFrostedSheetHeader(
            title: widget.title,
            trailing: IconButton(
              tooltip: context.l10n.registrationDone,
              onPressed: () => Navigator.pop(context, [
                for (var i = 0; i < widget.columns.length; i++)
                  widget.columns[i].minValue +
                      _indices[i] * widget.columns[i].step,
              ]),
              icon: const Icon(Icons.check, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0x14ffffff),
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < widget.columns.length; i++)
                        Expanded(
                          child: CupertinoPicker.builder(
                            scrollController: _controllers[i],
                            itemExtent: 34,
                            diameterRatio: 1.45,
                            squeeze: 1,
                            backgroundColor: Colors.transparent,
                            selectionOverlay: const SizedBox.shrink(),
                            childCount: widget.columns[i].count,
                            onSelectedItemChanged: (value) =>
                                setState(() => _indices[i] = value),
                            itemBuilder: (context, index) {
                              final column = widget.columns[i];
                              final number =
                                  column.minValue + index * column.step;
                              return Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      column.format?.call(number) ??
                                          (column.padTwoDigits
                                              ? number.toString().padLeft(
                                                  2,
                                                  '0',
                                                )
                                              : '$number'),
                                      style: AppTypography.title.copyWith(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                    if (column.unit.isNotEmpty) ...[
                                      const SizedBox(width: 12),
                                      Text(
                                        column.unit,
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.textHalf,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 统一三个业务选择器的范围与单位，基础滚轮保持纯 UI。
abstract final class ActivityEditWheels {
  static Future<int?> time(BuildContext context, int initial) async {
    final parts = await ActivityEditWheelPicker.show(
      context,
      title: context.l10n.registrationStart,
      columns: [
        ActivityWheelColumn(
          initial: initial ~/ 60,
          count: 24,
          unit: 'h',
          padTwoDigits: true,
        ),
        ActivityWheelColumn(
          initial: initial % 60,
          count: 60,
          unit: 'min',
          padTwoDigits: true,
        ),
      ],
    );
    return parts == null ? null : parts[0] * 60 + parts[1];
  }

  static Future<int?> duration(
    BuildContext context,
    int initialMilliseconds,
  ) async {
    final initialMinutes = (initialMilliseconds / 60000).ceil();
    final hours = initialMinutes ~/ 60;
    final parts = await ActivityEditWheelPicker.show(
      context,
      title: context.l10n.registrationDuration,
      columns: [
        ActivityWheelColumn(
          initial: hours,
          count: math.max(100, hours + 1),
          unit: 'h',
        ),
        ActivityWheelColumn(
          initial: initialMinutes % 60,
          count: 60,
          unit: 'min',
        ),
      ],
    );
    if (parts == null) return null;
    final selectedMinutes = parts[0] * 60 + parts[1];
    // 仅打开并确认当前刻度时保留原始秒数，不截断真实记录。
    return selectedMinutes == initialMinutes
        ? initialMilliseconds
        : selectedMinutes * 60000;
  }

  static Future<double?> distance(
    BuildContext context,
    double initialMeters,
  ) async {
    final tenths = (initialMeters / 100).round();
    final formatter = NumberFormat.decimalPatternDigits(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 1,
    );
    final parts = await ActivityEditWheelPicker.show(
      context,
      title: context.l10n.activityDistance,
      columns: [
        ActivityWheelColumn(
          initial: tenths,
          count: math.max(5001, tenths + 1),
          unit: 'km',
          format: (value) => formatter.format(value / 10),
        ),
      ],
    );
    return parts == null
        ? null
        : parts.single == tenths
        ? initialMeters
        : parts.single * 100.0;
  }
}
