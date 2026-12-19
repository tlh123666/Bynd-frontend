import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../../../design_system/tokens/app_diary_style.dart';
import '../../../l10n/app_localizations_context.dart';
import '../domain/diary_models.dart';
import 'diary_chapters_page.dart';
import 'diary_widgets.dart';

class DiaryJourneyPage extends StatefulWidget {
  const DiaryJourneyPage({
    required this.repository,
    required this.date,
    required this.openDay,
    required this.wrapRoute,
    super.key,
  });

  final DiaryRepository repository;
  final DateTime date;
  final Future<void> Function(BuildContext, DateTime) openDay;
  final Widget Function(Widget) wrapRoute;

  @override
  State<DiaryJourneyPage> createState() => _DiaryJourneyPageState();
}

class _DiaryJourneyPageState extends State<DiaryJourneyPage> {
  static const _pageSize = 7;
  late DateTime _start = widget.date;
  final _days = <DiaryDay>[];
  int _loaded = 0;
  int _request = 0;
  bool _loading = true;
  bool _error = false;

  DateTime get _today => DateUtils.dateOnly(DateTime.now());
  DateTime get _firstDay => DateUtils.addDaysToDate(_today, -364);
  DateTime _date(int offset) => DateUtils.addDaysToDate(_start, -offset);
  bool get _hasMore => !_date(_loaded).isBefore(_firstDay);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({DateTime? restart}) async {
    final request = ++_request;
    setState(() {
      if (restart != null) {
        _start = restart;
        _loaded = 0;
        _days.clear();
      }
      _loading = true;
      _error = false;
    });
    final dates = [
      for (var i = 0; i < _pageSize; i++)
        if (!_date(_loaded + i).isBefore(_firstDay)) _date(_loaded + i),
    ];
    try {
      final days = await Future.wait(dates.map(widget.repository.load));
      if (!mounted || _request != request) return;
      setState(() {
        _loaded += days.length;
        _days.addAll(
          days.where((day) => day.timeline.isNotEmpty || day.note.isNotEmpty),
        );
      });
    } catch (_) {
      if (mounted && _request == request) setState(() => _error = true);
    } finally {
      if (mounted && _request == request) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _start.isBefore(_firstDay) ? _firstDay : _start,
      firstDate: _firstDay,
      lastDate: _today,
    );
    if (date != null && mounted) await _load(restart: date);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final dateLabels = MaterialLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.homeCanvas,
      body: SafeArea(
        bottom: false,
        child: AppGlassScrollHeader(
          height: 49,
          header: AppPageHeader(
            height: 49,
            actionWidth: 96,
            title: Text(l.diaryJourney, style: AppDiaryStyle.label),
            leading: IconButton(
              tooltip: dateLabels.backButtonTooltip,
              icon: const DiaryIcon('volta', size: 22),
              onPressed: () => Navigator.maybePop(context),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l.diaryJourneyDate,
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 20),
                ),
                IconButton(
                  tooltip: l.diaryUiYourChapters,
                  icon: const DiaryIcon('livro', size: 22),
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => widget.wrapRoute(
                        DiaryChaptersPage(repository: widget.repository),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: (inset) => RefreshIndicator(
            onRefresh: () => _load(restart: _start),
            edgeOffset: inset,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppHealthStyle.edge,
                inset + 24,
                AppHealthStyle.edge,
                36 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Text(l.diaryUiTimeline, style: AppDiaryStyle.title),
                const SizedBox(height: 20),
                for (final day in _days) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          dateLabels.formatFullDate(day.date),
                          style: AppDiaryStyle.label,
                        ),
                      ),
                      IconButton(
                        tooltip: l.diaryUiDiary,
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () async {
                          await widget.openDay(context, day.date);
                          if (mounted) await _load(restart: _start);
                        },
                      ),
                    ],
                  ),
                  for (final moment in day.timeline)
                    DiaryTimelineTile(moment: moment),
                  if (day.note.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(day.note, style: AppDiaryStyle.caption),
                    ),
                  const SizedBox(height: 22),
                ],
                if (_loading)
                  const Center(child: AppLoadingIndicator())
                else if (_error) ...[
                  Text(l.diaryLoadFailed, style: AppDiaryStyle.caption),
                  const SizedBox(height: 12),
                  AppGlassPill(label: l.diaryUiRetry, onPressed: () => _load()),
                ] else ...[
                  if (_days.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        l.diaryJourneyEmpty,
                        style: AppDiaryStyle.caption,
                      ),
                    ),
                  if (_hasMore)
                    AppGlassPill(
                      label: l.diaryJourneyEarlier,
                      onPressed: () => _load(),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
