part of 'activity_live_dashboard.dart';

class _MachineCardioProfile {
  const _MachineCardioProfile({
    required this.unit,
    required this.blockSize,
    required this.blockLabelZh,
    required this.blockLabelPt,
  });

  final String unit;
  final num blockSize;
  final String blockLabelZh;
  final String blockLabelPt;

  String blockLabel(bool zh) => zh ? blockLabelZh : blockLabelPt;
}

int _lastActivitySplitElapsed(List splits) {
  if (splits.isEmpty || splits.last is! Map) return 0;
  final value = (splits.last as Map)['elapsedSeconds'];
  return value is num ? value.toInt() : 0;
}

class _ThirdPage extends StatelessWidget {
  const _ThirdPage({
    required this.running,
    required this.activity,
    required this.name,
    required this.heartRateSamples,
    required this.match,
    required this.elapsed,
    required this.activityProgress,
    required this.onActivityProgressChanged,
  });
  final bool running;
  final ActivityType? activity;
  final String name;
  final List<ActivityWorkoutHeartRateSample> heartRateSamples;
  final ActivityMatchStructure? match;
  final Duration elapsed;
  final Map<String, Object?> activityProgress;
  final ValueChanged<Map<String, Object?>> onActivityProgressChanged;
  @override
  Widget build(BuildContext context) {
    final type = activity;
    final family = type?.livePageFamily;
    if (type != null &&
        (family == ActivityLivePageFamily.pool ||
            family == ActivityLivePageFamily.eventStages)) {
      return _SpecializedActivityPage(
        running: running,
        activity: type,
        elapsed: elapsed,
        progress: activityProgress,
        onChanged: onActivityProgressChanged,
      );
    }
    if (match != null && match!.format != ActivityMatchFormat.continuous) {
      return _MatchPage(
        running: running,
        name: name,
        structure: match!,
        elapsed: elapsed,
        progress: activityProgress,
        onChanged: onActivityProgressChanged,
      );
    }
    if (type != null && type.usesMachineDistance) {
      return _ManualCardioPage(
        activity: type,
        elapsed: elapsed,
        progress: activityProgress,
        onChanged: onActivityProgressChanged,
      );
    }
    final s = context.l10n;
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final seconds = elapsed.inSeconds;
    final cardio = family == ActivityLivePageFamily.cardio;
    final game = match != null;
    final recovery = type?.category == ActivityCategory.recovery;
    final (label, icon) = switch (family) {
      ActivityLivePageFamily.calm => (zh ? '身心放松' : 'Calma', _StageIcon.calm),
      ActivityLivePageFamily.stress => (
        zh ? '压力' : 'Estresse',
        _StageIcon.stress,
      ),
      ActivityLivePageFamily.daily when recovery => (
        s.categoryRecovery,
        _StageIcon.recovery,
      ),
      ActivityLivePageFamily.daily => (
        zh ? '日常活动' : 'Dia a dia',
        _StageIcon.daily,
      ),
      ActivityLivePageFamily.match => (s.liveMatchTime, _StageIcon.game),
      ActivityLivePageFamily.cardio => (s.liveTime, _StageIcon.movement),
      _ => (s.liveOverview, _StageIcon.movement),
    };
    final raw = activityProgress[game ? 'stageSplits' : 'intervals'];
    final splits = raw is List ? raw : const [];
    void mark() {
      final previous = _lastActivitySplitElapsed(splits);
      if (seconds <= previous) return;
      onActivityProgressChanged({
        ...activityProgress,
        'schemaVersion': 1,
        'kind': game ? 'match' : 'cardioIntervals',
        if (game) 'format': 'continuous',
        (game ? 'stageSplits' : 'intervals'): [
          ...splits,
          {
            if (game) ...{
              'stage': splits.length + 1,
              'segmentIndex': splits.length,
              'segmentKey': 'segment_${splits.length + 1}',
            } else
              'index': splits.length + 1,
            'elapsedSeconds': seconds,
            'durationSeconds': seconds - previous,
          },
        ],
      });
    }

    final interval = type?.usesGuidedIntervals == true;
    final round = seconds ~/ 60;
    final guided = interval && round < 8;
    final rest = seconds % 60 >= 40;
    final left = (rest ? 60 : 40) - seconds % 60;
    final block = seconds ~/ 600;
    final first = math.max(0, block - 3);
    final delta = heartRateSamples.length < 2
        ? null
        : heartRateSamples.last.bpm - heartRateSamples.first.bpm;
    final change = delta == null
        ? '— bpm'
        : '${delta > 0 ? "+" : ""}$delta bpm';
    final next = formatActivityTime(
      Duration(seconds: 600 - seconds % 600),
      compactMinutes: true,
    );
    return _StageLayout(
      elapsed: elapsed,
      kicker: guided
          ? (zh ? '间歇 ${round + 1}/8' : 'Intervalo ${round + 1} de 8')
          : label,
      icon: guided ? _StageIcon.interval : icon,
      title: guided ? (rest ? s.liveRest : (zh ? '训练' : 'Esforço')) : name,
      subtitle: interval
          ? (guided
                ? (zh
                      ? '$name · 训练 40 秒 · 休息 20 秒'
                      : '$name · 40 s esforço · 20 s descanso')
                : (zh
                      ? '8 轮已完成 · 自由计时'
                      : '8 intervalos concluídos · tempo livre'))
          : game
          ? s.liveMatchInPlay
          : recovery || family == ActivityLivePageFamily.calm
          ? '${s.liveTime} · ${s.liveHeart}'
          : type?.description ?? s.liveTime,
      steps: guided
          ? [
              for (var i = 0; i < 8; i++)
                _MatchStep(
                  label: '${i + 1}',
                  done: i < round || (i == round && rest),
                  active: i == round && !rest,
                ),
            ]
          : [
              for (var i = first; i < first + 4; i++)
                _MatchStep(
                  label: '${(i + 1) * 10} min',
                  done: i < block,
                  active: i == block,
                ),
            ],
      big: _formatActivityTime(guided ? Duration(seconds: left) : elapsed),
      progress: guided ? 1 - left / (rest ? 20 : 40) : seconds % 600 / 600,
      footer: guided
          ? (rest ? s.liveRest : (zh ? '训练' : 'Esforço'))
          : game
          ? s.liveMatchInPlay
          : '${s.liveHeart} $change',
      footerEnd: guided
          ? '$left s'
          : game
          ? s.liveMatchNextBlock(next)
          : '${(block + 1) * 10} min ${zh ? "剩余" : "em"} $next',
      action: game || cardio
          ? TextButton.icon(
              onPressed: running && seconds > _lastActivitySplitElapsed(splits)
                  ? mark
                  : null,
              icon: const Icon(Icons.flag_outlined),
              label: Text(
                '${zh ? "记录分段" : "Registrar segmento"} · ${splits.length}',
              ),
            )
          : null,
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
    final profile = _profile;
    final isFloors = profile.unit == 'floors';
    final existingValue = isFloors
        ? progress['machineValue'] as num?
        : progress['distanceMeters'] as num?;
    final form = GlobalKey<FormState>();
    final initial = existingValue?.round().toString() ?? '';
    int? measurement;
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(zh ? '登记训练数据' : 'Registrar resultado'),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: initial,
            validator: (text) {
              measurement = int.tryParse(text?.trim() ?? '');
              if (measurement == null ||
                  measurement! < 0 ||
                  measurement! > (isFloors ? 100000 : 10000000)) {
                return zh ? '请输入有效的非负整数' : 'Informe um número inteiro válido';
              }
              return null;
            },
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isFloors
                  ? (zh ? '楼层数' : 'Número de andares')
                  : (zh ? '距离（米）' : 'Distância (m)'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(zh ? '取消' : 'Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, measurement!.toDouble());
              }
            },
            child: Text(zh ? '保存' : 'Salvar'),
          ),
        ],
      ),
    );
    if (value == null || !context.mounted) return;
    onChanged({
      ...progress,
      'kind': 'cardio',
      'schemaVersion': 1,
      if (isFloors) ...{
        'machineValue': value.toInt(),
        'machineUnit': 'floors',
      } else ...{
        'distanceMeters': value.round(),
      },
    });
  }

  /// Machine activities share this page, but their distance units and target
  /// blocks differ. Keep the UI reusable while taking the values from the
  /// activity id instead of pretending every machine measures the same thing.
  _MachineCardioProfile get _profile => switch (activity.id) {
    'remo-ergometro' || 'ski-erg' => const _MachineCardioProfile(
      unit: 'm',
      blockSize: 500,
      blockLabelZh: '米',
      blockLabelPt: 'm',
    ),
    'spinning' || 'assault-bike' => const _MachineCardioProfile(
      unit: 'km',
      blockSize: 5000,
      blockLabelZh: '公里',
      blockLabelPt: 'km',
    ),
    'escada' || 'degraus' => const _MachineCardioProfile(
      unit: 'floors',
      blockSize: 10,
      blockLabelZh: '层',
      blockLabelPt: 'andares',
    ),
    _ => const _MachineCardioProfile(
      unit: 'km',
      blockSize: 1000,
      blockLabelZh: '公里',
      blockLabelPt: 'km',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final zh = Localizations.localeOf(context).languageCode == 'zh';
    final profile = _profile;
    final floors = profile.unit == 'floors';
    final km = profile.unit == 'km';
    final raw = progress[floors ? 'machineValue' : 'distanceMeters'] as num?;
    final value = raw ?? 0;
    final block = value ~/ profile.blockSize;
    final first = math.max(0, block - 1);
    final target = (block + 1) * profile.blockSize;
    final locale = Localizations.localeOf(context).toString();
    final fmt = NumberFormat.decimalPattern(locale);
    final decimal = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 2,
    );
    String goal(num n) =>
        '${fmt.format(km ? n / 1000 : n)} ${profile.blockLabel(zh)}';
    final seconds = elapsed.inSeconds;
    final rate = value <= 0 || seconds <= 0
        ? '—'
        : floors
        ? '${decimal.format(value * 60 / seconds)} ${profile.blockLabel(zh)}/min'
        : km
        ? '${decimal.format(value * 3.6 / seconds)} km/h'
        : '${zh ? "配速" : "ritmo"} ${formatActivityTime(Duration(seconds: (seconds * 500 / value).round()), compactMinutes: true)}/500 m';
    final remaining = (target - value).ceil();
    return _StageLayout(
      elapsed: elapsed,
      kicker: floors
          ? (zh ? '楼层' : 'Andares')
          : km
          ? (zh ? '距离' : 'Distância')
          : (zh ? '米数' : 'Metros'),
      icon: _StageIcon.machine,
      title: activity.displayName ?? activity.id,
      subtitle: '${zh ? "器械" : "máquina"} · $rate',
      steps: [
        for (var i = first; i < first + 4; i++)
          _MatchStep(
            label: goal((i + 1) * profile.blockSize),
            done: i < block,
            active: i == block,
          ),
      ],
      big: raw == null
          ? '—'
          : km
          ? decimal.format(value / 1000)
          : fmt.format(value),
      unit: profile.unit == 'm'
          ? (zh ? '米' : 'metros')
          : profile.blockLabel(zh),
      progress: value % profile.blockSize / profile.blockSize,
      footer: rate,
      footerEnd:
          '${zh ? "还差" : "faltam"} $remaining${km ? " m" : ""} ${zh ? "至" : "para"} ${goal(target)}',
      action: TextButton.icon(
        onPressed: () => _editDistance(context),
        icon: const Icon(Icons.edit_outlined, size: 16),
        label: Text(
          floors
              ? (zh ? '登记或更新楼层' : 'Registrar ou atualizar andares')
              : (zh ? '登记或更新距离' : 'Registrar ou atualizar distância'),
        ),
      ),
    );
  }
}

/// 专项进度页：泳池逐趟记录，以及两项/三项/Hyrox 的阶段切换。
/// 只记录用户明确点击的数据；不会从计时器推算距离或完成阶段。
class _SpecializedActivityPage extends StatelessWidget {
  final bool running;
  const _SpecializedActivityPage({
    required this.running,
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
      final raw = progress['lapSplits'];
      final splits = raw is List ? raw : const [];
      final previous = _lastActivitySplitElapsed(splits);
      final distance = laps * length;
      final pace = distance == 0 || elapsed.inSeconds == 0
          ? '—'
          : formatActivityTime(
              Duration(seconds: (elapsed.inSeconds * 100 / distance).round()),
              compactMinutes: true,
            );
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              zh ? '泳池训练' : 'Treino de piscina',
              style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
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
            Center(child: Text('$pace /100 m', style: AppTypography.caption)),
            const SizedBox(height: 16),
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
                onPressed: !running || elapsed.inSeconds <= previous
                    ? null
                    : () {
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
            const SizedBox(height: 20),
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
        ? (zh
              ? ['跑步 1', '转换区 1', '骑行', '转换区 2', '跑步 2']
              : [
                  'Corrida 1',
                  'Transição 1',
                  'Ciclismo',
                  'Transição 2',
                  'Corrida 2',
                ])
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
    final stageKeys = activity.eventStageKeys;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            zh
                ? '赛事阶段 · ${math.min(stage + 1, stageNames.length)}/${stageNames.length}'
                : 'Etapas da prova · ${math.min(stage + 1, stageNames.length)}/${stageNames.length}',
            style: AppTypography.kicker.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: [
              for (var i = 0; i < stageNames.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 5,
                  ),
                  decoration: BoxDecoration(
                    color: i < stage ? Colors.white24 : Colors.white10,
                    border: i == stage
                        ? Border.all(color: AppColors.textPrimary)
                        : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    stageNames[i],
                    textAlign: TextAlign.center,
                    style: AppTypography.caption,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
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
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  complete ||
                      !running ||
                      elapsed.inSeconds <= _lastActivitySplitElapsed(splits)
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
  final bool running;
  const _MatchPage({
    required this.running,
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
        mark: running && elapsed.inSeconds > 0 ? _markCurrentSegment : null,
        marked: _currentSegmentMarked,
      ),
      ActivityMatchFormat.periods => _Periods(
        name: name,
        structure: structure,
        elapsed: elapsed,
        mark: running && elapsed.inSeconds > 0 ? _markCurrentSegment : null,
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
  const _MatchStep({
    required this.label,
    required this.done,
    this.active = false,
  });
  final String label;
  final bool done;
  final bool active;
}

/// 比赛、计时和器械训练共用的分段布局。
enum _StageIcon {
  fight(
    '<path d="M8 11V6a2 2 0 0 1 4 0v4M12 9V5a2 2 0 0 1 4 0v6M16 9a2 2 0 0 1 4 0v4a7 7 0 0 1-7 7h-1a6 6 0 0 1-6-6v-3a2 2 0 0 1 4 0" />',
  ),
  stress('<path d="M3 12h4l2-5 3 10 2-6 2 3h5" />'),
  daily('<path d="M4 11l8-6 8 6v9H4z" /><path d="M10 20v-5h4v5" />'),
  recovery('<path d="M12 3c3 4 5 6.5 5 9.5a5 5 0 0 1-10 0C7 9.5 9 7 12 3z" />'),
  movement(
    '<circle cx="13" cy="4" r="1.6" /><path d="M9 21l2-6 3 2v4M8 11l3-3 3 1 2 4M11 8l-3 5" />',
  ),
  calm(
    '<circle cx="12" cy="5" r="1.8" /><path d="M12 8v5M5 19c2-3 4-5 7-6 3 1 5 3 7 6M4 13c3 0 5-1 8-3 3 2 5 3 8 3" />',
  ),
  machine(
    '<path d="M3 19h18M6 19l3-12h9l-2 12M9 7l-2-3" /><circle cx="15" cy="12" r="1.5" />',
  ),
  interval('<path d="M13 2L4 14h7l-1 8 9-12h-7z" />'),
  team(
    '<circle cx="12" cy="12" r="8.5" /><path d="M12 7l4 3-1.5 4.5h-5L8 10z" />',
  ),
  game(
    '<circle cx="9" cy="9" r="5.5" /><path d="M13 13l7 7M5 7c2 1 4 1 6-1" />',
  );

  const _StageIcon(this.path);
  final String path;
}

class _StageLayout extends StatelessWidget {
  const _StageLayout({
    required this.kicker,
    this.elapsed,
    this.action,
    this.unit,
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
  final Duration? elapsed;
  final Widget? action;
  final String? unit;
  final String kicker;
  final _StageIcon icon;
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    kicker.toUpperCase(),
                    style: AppTypography.kicker.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                if (elapsed != null)
                  Text(
                    s.activitySedentaryPeriodsTotal(
                      _formatActivityTime(elapsed!),
                    ),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                SizedBox(
                  width: 96,
                  child: SvgPicture.string(
                    '<svg viewBox="0 0 24 24" fill="none" stroke="#c5c9cc" stroke-width=".9" stroke-linecap="round" stroke-linejoin="round">${icon.path}</svg>',
                    height: 64,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.title.copyWith(
                          fontFamily: 'Urbanist',
                          fontSize: 26,
                          fontWeight: FontWeight.w300,
                        ),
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
                            height: 4,
                            decoration: BoxDecoration(
                              borderRadius: AppRadii.pillBorder,
                              color: step.done
                                  ? AppColors.textPrimary
                                  : step.active
                                  ? Colors.white54
                                  : Colors.white12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              fontSize: 11,
                              color: step.active
                                  ? AppColors.textPrimary
                                  : step.done
                                  ? AppColors.textSecondary
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 36),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    text: big,
                    children: [
                      if (unit != null)
                        TextSpan(
                          text: ' $unit',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  style: AppTypography.signalValue.copyWith(fontSize: 48),
                ),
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
            const SizedBox(height: 30),
            LinearProgressIndicator(
              borderRadius: AppRadii.pillBorder,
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
            if (action != null)
              Center(child: action!)
            else if (icon == _StageIcon.fight || icon == _StageIcon.team)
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
  final VoidCallback? mark;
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
    return _StageLayout(
      elapsed: elapsed,
      kicker: s.liveRoundOf(round + 1, 5),
      icon: _StageIcon.fight,
      title: rest ? s.liveRest : '${s.liveRound} ${round + 1}',
      subtitle: '$name \u00b7 ${rest ? 1 : 3} ${s.liveMinutes}',
      steps: [
        for (var i = 0; i < 5; i++)
          _MatchStep(
            label: 'R${i + 1}',
            done: i < round || (i == round && rest),
            active: i == round && !rest,
          ),
      ],
      big: _formatActivityTime(Duration(seconds: t)),
      progress: progress,
      footer:
          '${s.liveRemaining}: ${formatActivityTime(Duration(seconds: remaining), compactMinutes: true)}',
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
  final VoidCallback? mark;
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
    return _StageLayout(
      elapsed: elapsed,
      kicker: s.liveMatchSegmentOf(
        '${_ordinalLabel(context, index + 1)} $single',
        total,
      ),
      icon: _StageIcon.team,
      title: s.liveMatchSegmentTitle('${index + 1}', single),
      subtitle: '$name \u00b7 $total $plural',
      steps: [
        for (var i = 0; i < total; i++)
          _MatchStep(
            label: '${_ordinalLabel(context, i + 1)} $single',
            done: i < index,
            active: i == index,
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
    return _StageLayout(
      elapsed: elapsed,
      kicker: s.liveMatchTime,
      icon: _StageIcon.game,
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
