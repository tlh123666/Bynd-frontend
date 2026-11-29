part of 'activity_live_dashboard.dart';

class _ThirdPage extends StatelessWidget {
  const _ThirdPage({
    required this.activity,
    required this.name,
    required this.rounds,
    required this.showMap,
    required this.time,
    required this.elapsed,
    required this.location,
  });
  final ActivityType? activity;
  final String name;
  final bool rounds;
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
                child: rounds
                    ? _Rounds(name: name, elapsed: elapsed)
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
    final time = _formatActivityTime(Duration(seconds: t));
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.liveRoundOf(round + 1, 5).toUpperCase(),
              style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Icon(
                  Icons.back_hand_outlined,
                  size: 42,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rest ? s.liveRest : '${s.liveRound} ${round + 1}',
                        style: AppTypography.title.copyWith(fontSize: 23),
                      ),
                      Text(
                        '$name · ${rest ? 1 : 3} ${s.liveMinutes}',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: List.generate(
                5,
                (i) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 3,
                          color: i <= round
                              ? AppColors.textSecondary
                              : Colors.white12,
                        ),
                        const SizedBox(height: 4),
                        Text('R${i + 1}', style: AppTypography.caption),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Center(
              child: Text(
                time,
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
            Text(
              '${s.liveRemaining}: ${(remaining ~/ 60)}:${(remaining % 60).toString().padLeft(2, '0')}',
              style: AppTypography.caption,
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
