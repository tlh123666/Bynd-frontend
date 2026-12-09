part of 'activity_live_dashboard.dart';

class _ThirdPage extends StatelessWidget {
  const _ThirdPage({
    required this.activity,
    required this.name,
    required this.match,
    required this.showMap,
    required this.time,
    required this.elapsed,
    required this.location,
  });
  final ActivityType? activity;
  final String name;
  final ActivityMatchStructure? match;
  final bool showMap;
  final String time;
  final Duration elapsed;
  final ActivityLocationController location;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          if (showMap)
            Positioned.fill(child: ActivityRouteMap(location: location)),
          Column(
            children: [
              Expanded(
                child: match != null
                    ? _MatchPage(
                        name: name,
                        structure: match!,
                        elapsed: elapsed,
                      )
                    : IgnorePointer(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: Text(
                              time,
                              style: AppTypography.signalValue.copyWith(
                                fontSize: 54,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * .72,
                ),
                child: SingleChildScrollView(
                  child: AppFrostedSurface.modalSheet(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Column(
                        children: [
                          Container(
                            width: 34,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.textMuted,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0x18ffffff),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.favorite_border,
                                      color: Color(0xffed8881),
                                      size: 16,
                                    ),
                                    const SizedBox(width: 6),
                                    Text('— bpm', style: AppTypography.body),
                                    const Spacer(),
                                    Flexible(
                                      child: Text(
                                        s.liveNoSensor,
                                        textAlign: TextAlign.end,
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const LinearProgressIndicator(
                                  value: 0,
                                  backgroundColor: Colors.white12,
                                ),
                                const SizedBox(height: 14),
                                ListenableBuilder(
                                  listenable: location,
                                  builder: (context, _) {
                                    final km = location.distanceMeters / 1000;
                                    final paceSeconds = km > .05
                                        ? elapsed.inSeconds / km
                                        : 0.0;
                                    final pace = paceSeconds > 0
                                        ? '${paceSeconds ~/ 60}:${(paceSeconds.toInt() % 60).toString().padLeft(2, '0')}'
                                        : '—';
                                    return _Metrics(
                                      items: showMap
                                          ? [
                                              (
                                                s.activityDistance,
                                                _formatActivityDistance(
                                                  context,
                                                  location.distanceMeters,
                                                ),
                                              ),
                                              (s.livePace, pace),
                                              (s.liveCalories, '—'),
                                            ]
                                          : [
                                              (s.liveTime, time),
                                              (s.liveLoad, '—'),
                                              (s.liveCalories, '—'),
                                            ],
                                    );
                                  },
                                ),
                                if (showMap)
                                  ListenableBuilder(
                                    listenable: location,
                                    builder: (context, _) => TextButton(
                                      onPressed:
                                          location.status !=
                                                  ActivityGpsStatus.ready &&
                                              location.status !=
                                                  ActivityGpsStatus.locating
                                          ? location.enable
                                          : null,
                                      child: Text(
                                        activityGpsLabel(s, location.status),
                                      ),
                                    ),
                                  ),
                                if (activity?.usesStrengthSets == true)
                                  Text(
                                    s.liveExerciseUnavailable,
                                    style: AppTypography.caption.copyWith(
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
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 比赛类活动的第三屏：按赛制选择回合制、分段制或连续计时。
///
/// 三种赛制共用同一套版式（kicker · 图标标题 · 分段条 · 大计时 · 进度 · 两行说明），
/// 差别只在数据来源，避免为 48 个活动各写一份页面。
class _MatchPage extends StatelessWidget {
  const _MatchPage({
    required this.name,
    required this.structure,
    required this.elapsed,
  });
  final String name;
  final ActivityMatchStructure structure;
  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    return switch (structure.format) {
      ActivityMatchFormat.rounds => _Rounds(name: name, elapsed: elapsed),
      ActivityMatchFormat.periods => _Periods(
        name: name,
        structure: structure,
        elapsed: elapsed,
      ),
      ActivityMatchFormat.continuous => _MatchClock(
        name: name,
        elapsed: elapsed,
      ),
    };
  }
}

/// 一段比赛的进度格。
class _MatchStep {
  const _MatchStep({required this.label, required this.done});
  final String label;
  final bool done;
}

/// 三段赛制共用的版式。文案与数值由调用方给出，这里只管排版。
class _MatchLayout extends StatelessWidget {
  const _MatchLayout({
    required this.kicker,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.steps,
    required this.big,
    required this.progress,
    required this.footer,
    this.footerEnd,
  });
  final String kicker;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<_MatchStep> steps;
  final String big;
  final double progress;
  final String footer;
  final String? footerEnd;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kicker.toUpperCase(),
              style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Icon(icon, size: 42, color: AppColors.textSecondary),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.title.copyWith(fontSize: 23),
                      ),
                      Text(subtitle, style: AppTypography.caption),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                for (final step in steps)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 3,
                            color: step.done
                                ? AppColors.textSecondary
                                : Colors.white12,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            Center(
              child: Text(
                big,
                style: AppTypography.signalValue.copyWith(fontSize: 56),
              ),
            ),
            const SizedBox(height: 20),
            LinearProgressIndicator(
              value: progress.clamp(0, 1),
              backgroundColor: Colors.white12,
              color: AppColors.textPrimary,
            ),
            const SizedBox(height: 8),
            if (footerEnd == null)
              Text(footer, style: AppTypography.caption)
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(footer, style: AppTypography.caption)),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      footerEnd!,
                      textAlign: TextAlign.end,
                      style: AppTypography.caption,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                s.liveRoundDemo,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 格斗：5 回合 × 3 分钟，回合之间 1 分钟休息，随总计时自动切换。
class _Rounds extends StatelessWidget {
  const _Rounds({required this.name, required this.elapsed});
  final String name;
  final Duration elapsed;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final seconds = elapsed.inSeconds;
    final round = math.min(4, seconds ~/ 240);
    final rest = seconds % 240 >= 180 && round < 4;
    final inRound = round == 4
        ? math.min(180, seconds - 4 * 240)
        : seconds % 240;
    final progress = rest ? (inRound - 180) / 60 : math.min(1.0, inRound / 180);
    final remaining = rest ? 240 - inRound : math.max(0, 180 - inRound);
    final t = rest ? remaining : math.min(180, inRound);
    return _MatchLayout(
      kicker: s.liveRoundOf(round + 1, 5),
      icon: Icons.back_hand_outlined,
      title: rest ? s.liveRest : '${s.liveRound} ${round + 1}',
      subtitle: '$name \u00b7 ${rest ? 1 : 3} ${s.liveMinutes}',
      steps: [
        for (var i = 0; i < 5; i++)
          _MatchStep(label: 'R${i + 1}', done: i <= round),
      ],
      big: _formatActivityTime(Duration(seconds: t)),
      progress: progress,
      footer:
          '${s.liveRemaining}: ${formatActivityTime(Duration(seconds: t), compactMinutes: true)}',
    );
  }
}

/// 分段球类：按目录给出的段数与段名切成等长分段（原型统一按 25 分钟估）。
class _Periods extends StatelessWidget {
  const _Periods({
    required this.name,
    required this.structure,
    required this.elapsed,
  });
  final String name;
  final ActivityMatchStructure structure;
  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final total = structure.segmentCount;
    final unit = structure.segmentUnit!;
    final single = _matchUnitLabel(context, unit, count: 1);
    final plural = _matchUnitLabel(context, unit, count: total);
    const segmentSeconds = 25 * 60;
    final seconds = elapsed.inSeconds;
    final index = math.min(total - 1, seconds ~/ segmentSeconds);
    final inSegment = seconds - index * segmentSeconds;
    final left = math.max(0, segmentSeconds - inSegment);
    return _MatchLayout(
      kicker: s.liveMatchSegmentOf(
        '${_ordinalLabel(context, index + 1)} $single',
        total,
      ),
      icon: Icons.sports_soccer,
      title: s.liveMatchSegmentTitle('${index + 1}', single),
      subtitle: '$name \u00b7 $total $plural',
      steps: [
        for (var i = 0; i < total; i++)
          _MatchStep(
            label: '${_ordinalLabel(context, i + 1)} $single',
            done: i <= index,
          ),
      ],
      big: _formatActivityTime(Duration(seconds: inSegment)),
      progress: math.min(1.0, inSegment / segmentSeconds),
      footer: s.liveMatchSegmentLength(single, 25),
      footerEnd:
          '${s.liveRemaining}: ~${formatActivityTime(Duration(seconds: left), compactMinutes: true)}',
    );
  }
}

/// 没有分节结构的比赛：只显示总时长，进度按每 10 分钟一格滚动。
class _MatchClock extends StatelessWidget {
  const _MatchClock({required this.name, required this.elapsed});
  final String name;
  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    const blockSeconds = 10 * 60;
    final seconds = elapsed.inSeconds;
    final block = seconds ~/ blockSeconds;
    final first = math.max(4, block + 1) - 4;
    return _MatchLayout(
      kicker: s.liveMatchTime,
      icon: Icons.sports,
      title: name,
      subtitle: s.liveMatchInPlay,
      steps: [
        for (var i = first; i < first + 4; i++)
          _MatchStep(label: '${(i + 1) * 10} min', done: i <= block),
      ],
      big: _formatActivityTime(elapsed),
      progress: (seconds % blockSeconds) / blockSeconds,
      footer: s.liveMatchInPlay,
      footerEnd: s.liveMatchNextBlock(
        formatActivityTime(
          Duration(seconds: blockSeconds - seconds % blockSeconds),
          compactMinutes: true,
        ),
      ),
    );
  }
}

String _matchUnitLabel(
  BuildContext context,
  ActivityMatchSegmentUnit unit, {
  required int count,
}) {
  final s = context.l10n;
  return switch (unit) {
    ActivityMatchSegmentUnit.half => s.liveMatchUnitsHalf(count),
    ActivityMatchSegmentUnit.quarter => s.liveMatchUnitsQuarter(count),
    ActivityMatchSegmentUnit.period => s.liveMatchUnitsPeriod(count),
    ActivityMatchSegmentUnit.chukker => s.liveMatchUnitsChukker(count),
  };
}

/// 段序数：葡语统一用 `1º`，英语按 1st/2nd/3rd/… 规则。
///
/// 语言取自 [AppLocalizations.localeName] 而不是系统 locale，避免文案是
/// 葡语、序数却是英语的混搭（测试与部分设备的语言设置都会这样）。
String _ordinalLabel(BuildContext context, int value) {
  if (!context.l10n.localeName.startsWith('en')) {
    return '$value\u00ba';
  }
  final tens = value % 100;
  if (tens >= 11 && tens <= 13) return '${value}th';
  return switch (value % 10) {
    1 => '${value}st',
    2 => '${value}nd',
    3 => '${value}rd',
    _ => '${value}th',
  };
}
