part of 'activity_live_dashboard.dart';

class _LoadPage extends StatefulWidget {
  const _LoadPage({required this.time, this.target});
  final int? target;
  final String time;

  @override
  State<_LoadPage> createState() => _LoadPageState();
}

class _LoadPageState extends State<_LoadPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  ActivityWorkoutLoadTrend? _trend;
  bool _loading = false;
  bool _unavailable = false;

  @override
  void initState() {
    super.initState();
    _loadTrend();
  }

  Future<void> _loadTrend() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _unavailable = false;
    });
    try {
      final trend = await ActivityWorkoutHistoryService().fetchLoadTrend(
        days: 7,
      );
      if (!mounted) return;
      setState(() => _trend = trend);
    } catch (_) {
      if (!mounted) return;
      setState(() => _unavailable = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = context.l10n;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    ActivityWorkoutLoadDay? todayLoad;
    for (final day in _trend?.items ?? const <ActivityWorkoutLoadDay>[]) {
      if (day.date == today) {
        todayLoad = day;
        break;
      }
    }
    final range = _trend?.normalLow != null && _trend?.normalHigh != null
        ? '${_trend!.normalLow}–${_trend!.normalHigh}'
        : null;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.liveLoad.toUpperCase(),
                    style: AppTypography.kicker.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    todayLoad == null ? '—' : number.format(todayLoad.load),
                    style: AppTypography.page.copyWith(fontSize: 48),
                  ),
                  Text(
                    todayLoad == null ? s.liveNoLoad : s.liveDayLoad,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.liveLoadAfterSave,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 22),
                  ActivityWorkoutLoadTrendCard(
                    trend: _trend,
                    loading: _loading,
                    unavailable: _unavailable,
                    onRetry: _loadTrend,
                  ),
                  if (widget.target != null)
                    _ActivityMetricRow(
                      label: s.preparationLoadTitle,
                      subtitle: '${s.preparationLoadChosen} · 0–100',
                      value: '${widget.target}',
                    ),
                  const Spacer(),
                  _ActivityMetricRow(
                    label: s.liveDayLoad,
                    subtitle: s.liveWithWorkout,
                    value: todayLoad == null
                        ? '—'
                        : number.format(todayLoad.load),
                  ),
                  _ActivityMetricRow(
                    label: s.liveDayTarget,
                    subtitle: range == null
                        ? s.liveTargetUnavailable
                        : s.workoutLoadTrendNormal,
                    value: range ?? '—',
                  ),
                  _ActivityMetricRow(
                    label: s.liveTime,
                    subtitle: s.liveWorkoutDuration,
                    value: widget.time,
                    showDivider: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
