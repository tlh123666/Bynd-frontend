part of 'activity_live_dashboard.dart';

int _lastActivitySplitElapsed(List splits) {
  if (splits.isEmpty || splits.last is! Map) return 0;
  final value = (splits.last as Map)['elapsedSeconds'];
  return value is num ? value.toInt() : 0;
}

class _ThirdPage extends StatelessWidget {
  const _ThirdPage({
    required this.activity,
    required this.name,
    required this.match,
    required this.showMap,
    required this.time,
    required this.elapsed,
    required this.location,
    required this.activityProgress,
    required this.onActivityProgressChanged,
  });
  final ActivityType? activity;
  final String name;
  final ActivityMatchStructure? match;
  final bool showMap;
  final String time;
  final Duration elapsed;
  final ActivityLocationController location;
  final Map<String, Object?> activityProgress;
  final ValueChanged<Map<String, Object?>> onActivityProgressChanged;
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
                child:
                    activity?.livePageFamily == ActivityLivePageFamily.pool ||
                        activity?.livePageFamily ==
                            ActivityLivePageFamily.eventStages
                    ? _SpecializedActivityPage(
                        activity: activity!,
                        elapsed: elapsed,
                        progress: activityProgress,
                        onChanged: onActivityProgressChanged,
                      )
                    : (activity?.livePageFamily ==
                              ActivityLivePageFamily.cardio &&
                          !showMap)
                    ? _ManualCardioPage(
                        activity: activity!,
                        elapsed: elapsed,
                        progress: activityProgress,
                        onChanged: onActivityProgressChanged,
                      )
                    : match != null
                    ? match!.format == ActivityMatchFormat.continuous
                          ? _ManualMatchPage(
                              elapsed: elapsed,
                              progress: activityProgress,
                              onChanged: onActivityProgressChanged,
                            )
                          : _MatchPage(
                              name: name,
                              structure: match!,
                              elapsed: elapsed,
                              progress: activityProgress,
                              onChanged: onActivityProgressChanged,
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

/// Indoor cardio has no GPS route, so distance is entered explicitly by the user.
class _ManualCardioPage extends StatelessWidget {
  const _ManualCardioPage({
    required this.activity,
    required this.elapsed,
    required this.progress,
    required this.onChanged,
  });

  final ActivityType activity;
  final Duration elapsed;
  final Map<String, Object?> progress;
  final ValueChanged<Map<String, Object?>> onChanged;

  Future<void> _editDistance(BuildContext context) async {
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final controller = TextEditingController(
      text: ((progress['distanceMeters'] as num?)?.toDouble() ?? 0)
          .toStringAsFixed(0),
    );
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(zh ? '登记训练距离' : 'Registrar distância'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: zh ? '距离（米）' : 'Distância (m)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(zh ? '取消' : 'Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(
                controller.text.trim().replaceAll(',', '.'),
              );
              if (parsed != null && parsed >= 0 && parsed <= 10000000) {
                Navigator.pop(context, parsed);
              }
            },
            child: Text(zh ? '保存' : 'Salvar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    onChanged({...progress, 'kind': 'cardio', 'distanceMeters': value});
  }

  @override
  Widget build(BuildContext context) {
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final distanceSupported = activity.supportedMetrics.contains('distance');
    if (!distanceSupported) {
      final raw = progress['intervals'];
      final intervals = raw is List ? raw : const [];
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 30, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              zh ? '训练计时' : 'Treino cronometrado',
              style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
            ),
            const Spacer(),
            Center(
              child: Text(
                _formatActivityTime(elapsed),
                style: AppTypography.signalValue.copyWith(fontSize: 56),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                zh
                    ? '已记录 ${intervals.length} 段'
                    : '${intervals.length} intervalos registrados',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  final next = [
                    ...intervals,
                    {
                      'index': intervals.length + 1,
                      'elapsedSeconds': elapsed.inSeconds,
                    },
                  ];
                  onChanged({
                    ...progress,
                    'kind': 'cardioIntervals',
                    'intervals': next,
                  });
                },
                icon: const Icon(Icons.flag_outlined),
                label: Text(zh ? '记录一个训练阶段' : 'Registrar intervalo'),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                zh
                    ? '阶段数量由你决定，不预设训练计划'
                    : 'Você define os intervalos; não há plano pré-configurado',
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final meters = (progress['distanceMeters'] as num?)?.toDouble();
    final locale = Localizations.localeOf(context).toString();
    final distance = meters == null
        ? '—'
        : '${NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: meters >= 1000 ? 2 : 0).format(meters >= 1000 ? meters / 1000 : meters)} ${meters >= 1000 ? 'km' : 'm'}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            zh ? '器械训练' : 'Cardio indoor',
            style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
          ),
          const Spacer(),
          Center(
            child: Text(
              _formatActivityTime(elapsed),
              style: AppTypography.signalValue.copyWith(fontSize: 56),
            ),
          ),
          Center(
            child: Text(
              zh ? '训练时长' : 'Duração',
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
          const SizedBox(height: 36),
          Center(
            child: Text(
              distance,
              style: AppTypography.signalValue.copyWith(fontSize: 42),
            ),
          ),
          Center(
            child: Text(
              zh ? '手动登记距离' : 'Distância manual',
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _editDistance(context),
              icon: const Icon(Icons.edit_outlined),
              label: Text(zh ? '登记或更新距离' : 'Registrar ou atualizar distância'),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              zh
                  ? '距离来自你输入的数据，未连接器械传感器'
                  : 'Distância informada manualmente; sem sensor conectado',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Match activities without a configured official format remain user-driven.
class _ManualMatchPage extends StatelessWidget {
  const _ManualMatchPage({
    required this.elapsed,
    required this.progress,
    required this.onChanged,
  });

  final Duration elapsed;
  final Map<String, Object?> progress;
  final ValueChanged<Map<String, Object?>> onChanged;

  @override
  Widget build(BuildContext context) {
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final raw = progress['stageSplits'];
    final splits = raw is List ? raw : const [];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            zh ? '比赛计时' : 'Tempo de jogo',
            style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
          ),
          const Spacer(),
          Center(
            child: Text(
              _formatActivityTime(elapsed),
              style: AppTypography.signalValue.copyWith(fontSize: 56),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              zh
                  ? '已记录 ${splits.length} 段'
                  : '${splits.length} segmentos registrados',
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                final previous = _lastActivitySplitElapsed(splits);
                final next = [
                  ...splits,
                  {
                    'stage': splits.length + 1,
                    'segmentIndex': splits.length,
                    'segmentKey': 'segment_${splits.length + 1}',
                    'elapsedSeconds': elapsed.inSeconds,
                    'durationSeconds': (elapsed.inSeconds - previous).clamp(
                      0,
                      elapsed.inSeconds,
                    ),
                  },
                ];
                onChanged({
                  ...progress,
                  'kind': 'match',
                  'schemaVersion': 1,
                  'format': 'continuous',
                  'stageSplits': next,
                });
              },
              icon: const Icon(Icons.flag_outlined),
              label: Text(zh ? '记录本段结束' : 'Registrar fim do segmento'),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              zh
                  ? '分段长度和数量由你决定'
                  : 'Você define a quantidade e a duração dos segmentos',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// 专项进度页：泳池逐趟记录，以及两项/三项/Hyrox 的阶段切换。
/// 只记录用户明确点击的数据；不会从计时器推算距离或完成阶段。
class _SpecializedActivityPage extends StatelessWidget {
  const _SpecializedActivityPage({
    required this.activity,
    required this.elapsed,
    required this.progress,
    required this.onChanged,
  });

  final ActivityType activity;
  final Duration elapsed;
  final Map<String, Object?> progress;
  final ValueChanged<Map<String, Object?>> onChanged;

  bool get _isPool => activity.livePageFamily == ActivityLivePageFamily.pool;

  void _update(Map<String, Object?> values) {
    final next = <String, Object?>{
      ...progress,
      'kind': _isPool ? 'pool' : 'stages',
      'schemaVersion': 1,
      ...values,
    };
    if (_isPool) {
      final laps = (next['laps'] as num?)?.toInt() ?? 0;
      final length = (next['poolLengthMeters'] as num?)?.toInt() ?? 25;
      next['distanceMeters'] = laps * length;
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    if (_isPool) {
      final length = (progress['poolLengthMeters'] as num?)?.toInt() ?? 25;
      final laps = (progress['laps'] as num?)?.toInt() ?? 0;
      final distance = laps * length;
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              zh ? '泳池训练' : 'Treino de piscina',
              style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
            ),
            const Spacer(),
            Center(
              child: Text(
                '$distance',
                style: AppTypography.signalValue.copyWith(fontSize: 68),
              ),
            ),
            Center(
              child: Text(
                zh ? '米 · $laps 趟' : 'metros · $laps voltas',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    zh ? '每趟长度' : 'Comprimento da piscina',
                    style: AppTypography.body,
                  ),
                ),
                for (final meters in [25, 50])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text('$meters m'),
                      selected: length == meters,
                      onSelected: laps == 0
                          ? (_) => _update({'poolLengthMeters': meters})
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  final raw = progress['lapSplits'];
                  final splits = raw is List ? raw : const [];
                  final previous = _lastActivitySplitElapsed(splits);
                  final at = elapsed.inSeconds;
                  _update({
                    'poolLengthMeters': length,
                    'laps': laps + 1,
                    'lapSplits': [
                      ...splits,
                      {
                        'lap': laps + 1,
                        'distanceMeters': length,
                        'elapsedSeconds': at,
                        'durationSeconds': (at - previous).clamp(0, at),
                      },
                    ],
                  });
                },
                icon: const Icon(Icons.add),
                label: Text(zh ? '记录一趟' : 'Registrar volta'),
              ),
            ),
            const Spacer(),
            Center(
              child: Text(
                zh
                    ? '距离根据已记录趟数计算'
                    : 'A distância usa apenas as voltas registradas',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isHyrox = activity.id == 'hyrox';
    final isDuathlon = activity.id == 'duatlo';
    final stageNames = isHyrox
        ? (zh
              ? [
                  '跑步 1',
                  '滑雪机',
                  '跑步 2',
                  '雪橇推',
                  '跑步 3',
                  '雪橇拉',
                  '跑步 4',
                  '波比跳远',
                  '跑步 5',
                  '划船',
                  '跑步 6',
                  '农夫行走',
                  '跑步 7',
                  '沙袋弓步',
                  '跑步 8',
                  '墙球',
                ]
              : [
                  'Corrida 1',
                  'SkiErg',
                  'Corrida 2',
                  'Sled push',
                  'Corrida 3',
                  'Sled pull',
                  'Corrida 4',
                  'Burpee broad jumps',
                  'Corrida 5',
                  'Remo',
                  'Corrida 6',
                  'Farmer carry',
                  'Corrida 7',
                  'Sandbag lunges',
                  'Corrida 8',
                  'Wall balls',
                ])
        : isDuathlon
        ? (zh ? ['跑步 1', '骑行', '跑步 2'] : ['Corrida 1', 'Ciclismo', 'Corrida 2'])
        : (zh
              ? ['游泳', '转换区 1', '骑行', '转换区 2', '跑步']
              : [
                  'Natação',
                  'Transição 1',
                  'Ciclismo',
                  'Transição 2',
                  'Corrida',
                ]);
    final stage = ((progress['stageIndex'] as num?)?.toInt() ?? 0)
        .clamp(0, stageNames.length)
        .toInt();
    final rawSplits = progress['stageSplits'];
    final splits = rawSplits is List ? rawSplits : const [];
    final complete = stage >= stageNames.length;
    final stageKeys = isHyrox
        ? const [
            'run_1',
            'ski_erg',
            'run_2',
            'sled_push',
            'run_3',
            'sled_pull',
            'run_4',
            'burpee_broad_jumps',
            'run_5',
            'row',
            'run_6',
            'farmers_carry',
            'run_7',
            'sandbag_lunges',
            'run_8',
            'wall_balls',
          ]
        : isDuathlon
        ? const ['run_1', 'bike', 'run_2']
        : const ['swim', 'transition_1', 'bike', 'transition_2', 'run'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            zh ? '赛事阶段' : 'Etapas da prova',
            style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: [
              for (var i = 0; i < stageNames.length; i++)
                Container(
                  width:
                      (MediaQuery.sizeOf(context).width - 80) /
                      math.min(stageNames.length, 4),
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 5,
                  ),
                  decoration: BoxDecoration(
                    color: i < stage ? Colors.white24 : Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    stageNames[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                ),
            ],
          ),
          const Spacer(),
          Center(
            child: Text(
              complete
                  ? (zh ? '赛事阶段已完成' : 'Prova concluída')
                  : stageNames[stage],
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(fontSize: 28),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              _formatActivityTime(elapsed),
              style: AppTypography.signalValue.copyWith(fontSize: 52),
            ),
          ),
          Center(
            child: Text(
              zh ? '总用时' : 'Tempo total',
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: complete
                  ? null
                  : () {
                      final nextSplits = [
                        ...splits,
                        {
                          'stage': stage + 1,
                          'stageKey': stageKeys[stage],
                          'elapsedSeconds': elapsed.inSeconds,
                          'durationSeconds':
                              (elapsed.inSeconds -
                                      _lastActivitySplitElapsed(splits))
                                  .clamp(0, elapsed.inSeconds),
                        },
                      ];
                      _update({
                        'stageIndex': stage + 1,
                        'stageSplits': nextSplits,
                      });
                    },
              icon: Icon(complete ? Icons.check : Icons.skip_next),
              label: Text(
                complete
                    ? (zh ? '已全部完成' : 'Todas as etapas concluídas')
                    : (zh ? '完成本阶段并进入下一阶段' : 'Concluir etapa e avançar'),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              zh ? '阶段进度由你手动确认' : 'Avance de etapa confirmado manualmente',
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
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
    required this.progress,
    required this.onChanged,
  });
  final String name;
  final ActivityMatchStructure structure;
  final Duration elapsed;
  final Map<String, Object?> progress;
  final ValueChanged<Map<String, Object?>> onChanged;

  @override
  Widget build(BuildContext context) {
    return switch (structure.format) {
      ActivityMatchFormat.rounds => _Rounds(
        name: name,
        elapsed: elapsed,
        mark: _markCurrentSegment,
        marked: _currentSegmentMarked,
      ),
      ActivityMatchFormat.periods => _Periods(
        name: name,
        structure: structure,
        elapsed: elapsed,
        mark: _markCurrentSegment,
        marked: _currentSegmentMarked,
      ),
      ActivityMatchFormat.continuous => _MatchClock(
        name: name,
        elapsed: elapsed,
      ),
    };
  }

  int get _segmentIndex {
    final length = structure.format == ActivityMatchFormat.rounds ? 240 : 1500;
    return math.min(structure.segmentCount - 1, elapsed.inSeconds ~/ length);
  }

  bool get _currentSegmentMarked {
    final raw = progress['stageSplits'];
    if (raw is! List) return false;
    return raw.whereType<Map>().any(
      (split) => split['segmentIndex'] == _segmentIndex,
    );
  }

  void _markCurrentSegment() {
    final raw = progress['stageSplits'];
    final splits = raw is List ? raw : const [];
    if (_currentSegmentMarked) return;
    final previous = _lastActivitySplitElapsed(splits);
    final unit = structure.format == ActivityMatchFormat.rounds
        ? 'round'
        : structure.segmentUnit!.name;
    final index = _segmentIndex;
    onChanged({
      ...progress,
      'kind': 'match',
      'schemaVersion': 1,
      'format': structure.format.name,
      'stageSplits': [
        ...splits,
        {
          'stage': index + 1,
          'segmentIndex': index,
          'segmentKey': '${unit}_${index + 1}',
          'elapsedSeconds': elapsed.inSeconds,
          'durationSeconds': (elapsed.inSeconds - previous).clamp(
            0,
            elapsed.inSeconds,
          ),
        },
      ],
    });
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
    this.onMark,
    this.marked = false,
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
  final VoidCallback? onMark;
  final bool marked;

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
            if (onMark != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: marked ? null : onMark,
                  icon: Icon(marked ? Icons.check : Icons.flag_outlined),
                  label: Text(
                    marked
                        ? (Localizations.localeOf(context).languageCode == 'zh'
                              ? '本段已记录'
                              : 'Segmento registrado')
                        : (Localizations.localeOf(context).languageCode == 'zh'
                              ? '记录本段结束'
                              : 'Registrar fim do segmento'),
                  ),
                ),
              ),
            ],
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
  const _Rounds({
    required this.name,
    required this.elapsed,
    required this.mark,
    required this.marked,
  });
  final String name;
  final Duration elapsed;
  final VoidCallback mark;
  final bool marked;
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
      onMark: mark,
      marked: marked,
    );
  }
}

/// 分段球类：按目录给出的段数与段名切成等长分段（原型统一按 25 分钟估）。
class _Periods extends StatelessWidget {
  const _Periods({
    required this.name,
    required this.structure,
    required this.elapsed,
    required this.mark,
    required this.marked,
  });
  final String name;
  final ActivityMatchStructure structure;
  final Duration elapsed;
  final VoidCallback mark;
  final bool marked;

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
      onMark: mark,
      marked: marked,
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
