import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../design_system/design_system.dart';
import '../domain/community_models.dart';
import 'community_avatar.dart';
import '../data/remote_community_repository.dart';

bool _sleep(CommunityGoal? goal) =>
    goal?.metric == 'sleep_minutes' ||
    (goal?.category.startsWith('sleep') ?? false);
String _number(double n) => n.toStringAsFixed(n == n.roundToDouble() ? 0 : 1);

double standingBar(double value, double high, double low) {
  if (low < 0) {
    // Use relative positions when values include declines.
    final span = high - low;
    if (span == 0) return 1;
    return ((value - low) / span).clamp(0, 1);
  }
  return high > 0 ? (value / high).clamp(0, 1) : 0;
}

String standingValue(double value, CommunityGoal? goal) {
  if (goal?.aggregation == 'improvement') {
    return '${value > 0 ? "+" : ""}${_number(value)}%';
  }
  if (_sleep(goal) && ['min', 'minutes', 'minutos'].contains(goal?.unit)) {
    final minutes = value.round();
    return '${minutes ~/ 60}h${(minutes % 60).toString().padLeft(2, '0')}';
  }
  return '${_number(value)} ${goal?.unit ?? ''}'.trim();
}

class GroupStandingsSheet extends StatefulWidget {
  const GroupStandingsSheet._(
    this.name,
    this.avatar,
    this.goal,
    this.entries,
    this.repository,
    this.groupId,
    this.onUpdate,
    this.onError,
  );
  final String name, groupId;
  final String? avatar;
  final CommunityGoal? goal;
  final List<CommunityRankingEntry> entries;
  final RemoteCommunityRepository repository;
  final void Function(List<CommunityGoal>, List<CommunityRankingEntry>)?
  onUpdate;
  final void Function(Object)? onError;

  static Future<bool?> show(
    BuildContext context, {
    required String name,
    required String? avatar,
    required CommunityGoal? goal,
    required List<CommunityRankingEntry> entries,
    required RemoteCommunityRepository repository,
    required String groupId,
    void Function(List<CommunityGoal>, List<CommunityRankingEntry>)? onUpdate,
    void Function(Object)? onError,
  }) => showAppContentSheet<bool>(
    context,
    (_) => GroupStandingsSheet._(
      name,
      avatar,
      goal,
      entries,
      repository,
      groupId,
      onUpdate,
      onError,
    ),
    glass: true,
    heightFactor: .934,
  );
  @override
  State<GroupStandingsSheet> createState() => _GroupStandingsSheetState();
}

class _GroupStandingsSheetState extends State<GroupStandingsSheet> {
  String get name => widget.name;
  String? get avatar => widget.avatar;
  late CommunityGoal? goal = widget.goal;
  late List<CommunityRankingEntry> entries = widget.entries;
  List<CommunityGoal> choices = const [];
  bool loading = true, failed = false;
  int request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load([CommunityGoal? selected]) async {
    final revision = ++request;
    setState(() {
      failed = false;
      loading = true;
      if (selected != null && selected.id != goal?.id) {
        goal = selected;
        entries = const [];
      }
    });
    try {
      final goals = selected == null
          ? CommunityGoal.standings(
              await widget.repository.groupGoals(widget.groupId),
            )
          : choices;
      if (!mounted || revision != request) return;
      final current = selected ?? goals.firstOrNull;
      setState(() {
        choices = goals;
        if (current?.id != goal?.id) entries = const [];
        goal = current;
      });
      final rows = current == null
          ? <CommunityRankingEntry>[]
          : await widget.repository.goalRanking(widget.groupId, current.id);
      if (!mounted || revision != request) return;
      setState(() {
        entries = rows;
        loading = false;
      });
      if (selected == null) widget.onUpdate?.call(goals, rows);
    } catch (error) {
      if (!mounted || revision != request) return;
      widget.onError?.call(error);
      setState(() {
        failed = true;
        loading = false;
        entries = const [];
      });
    }
  }

  static const white = Color(0xfff4f5f7),
      muted = Color(0x88f4f5f7),
      orange = Color(0xffff6900),
      stroke = Color(0x16ffffff);
  TextStyle font(
    double size, {
    Color color = white,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Urbanist',
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.32,
  );
  Widget stat(String value, String label, {double size = 26}) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: font(size, weight: FontWeight.w300),
          ),
          Text(label, style: font(13, color: muted)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    String t(String pt, String en, String zh) =>
        switch (Localizations.localeOf(context).languageCode) {
          'en' => en,
          'zh' => zh,
          _ => pt,
        };
    final g = goal;
    final mine = entries.where((e) => e.isMe).firstOrNull;
    final ahead = mine == null
        ? null
        : entries.where((e) => e.rank < mine.rank).lastOrNull;
    final diff = ahead == null ? 0.0 : ahead.currentValue - mine!.currentValue;
    final gap = '${_number(diff)} ${g?.unit ?? ''}'.trim();
    final ended = g?.hasEnded ?? false;
    final headline = ended
        ? g!.title
        : ahead != null && diff > 0
        ? t(
            '${ahead.displayName} está $gap na sua frente',
            '${ahead.displayName} is $gap ahead of you',
            '${ahead.displayName} 领先你 $gap',
          )
        : mine?.rank == 1
        ? t('Você está em primeiro lugar', 'You are in first place', '你目前排名第一')
        : g?.title ?? name;
    final end = g?.endsAt?.toLocal();
    final start = g?.startsAt?.toLocal();
    DateTime date(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    final days = end == null
        ? null
        : date(end).difference(date(DateTime.now())).inDays;
    final weekly =
        start != null &&
        end != null &&
        [6, 7].contains(date(end).difference(date(start)).inDays);
    final type = switch (g?.metric) {
      'bedtime' => t('dormir cedo', 'early bedtime', '早睡'),
      'wake_time' => t('acordar', 'wake time', '规律起床'),
      'sleep_regular' => t('regularidade', 'sleep consistency', '睡眠规律'),
      'active_calories' => t('calorias ativas', 'active calories', '活动热量'),
      'zone2_minutes' => t('zona 2', 'zone 2', '心率二区'),
      'meal_steps' => t('caminhada', 'after-meal walk', '饭后散步'),
      'active_hours' => t('horas ativas', 'active hours', '久坐打断'),
      'recovery_score' => t('recuperação', 'recovery', '恢复目标'),
      'hrv_ms' => t('VFC', 'HRV', '心率变异性'),
      'steps' => t('passos', 'steps', '步数'),
      'sleep_score' => t('nota de sono', 'sleep score', '睡眠评分'),
      'active_minutes' => t('atividade', 'activity', '活跃时长'),
      'calories' => t('calorias', 'calories', '热量'),
      'distance_km' => t('distância', 'distance', '距离'),
      'workout_count' => t('treinos', 'workouts', '训练'),
      _ => _sleep(g) ? t('sono', 'sleep', '睡眠') : g?.title ?? '—',
    };
    final weekday = end == null
        ? ''
        : MaterialLocalizations.of(
            context,
          ).formatFullDate(end).split(',').first;
    final subtitle = [
      if (g?.aggregation == 'average')
        t('média de $type', 'average $type', '平均$type')
      else if (g != null && g.title != headline)
        g.title,
      if (ended)
        t('Encerrada', 'Ended', '已结束')
      else if (end != null && days! >= 0)
        t('termina $weekday', 'ends $weekday', '截止 ${end.month}月${end.day}日'),
    ].join(' · ');
    final remaining = ended
        ? ''
        : days == null
        ? ''
        : days < 0
        ? t('Disputa encerrada.', 'Competition ended.', '活动已结束。')
        : days == 0
        ? t('Termina hoje.', 'Ends today.', '今天结束。')
        : days == 1
        ? t('Falta um dia.', 'One day left.', '还剩一天。')
        : t('Faltam $days dias.', '$days days left.', '还剩 $days 天。');
    final low = entries.isEmpty ? 0.0 : entries.last.currentValue;
    final leader = entries.fold<double>(
      entries.isEmpty ? 0.0 : entries.first.currentValue,
      (n, e) => math.max(n, e.currentValue),
    );
    const divider = VerticalDivider(width: 32, color: stroke);
    return Column(
      key: const Key('group-standings'),
      children: [
        SizedBox(
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 54),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: font(17, weight: FontWeight.w500),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: IconButton(
                    key: const Key('community-standings-close'),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 18, color: white),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: const Key('community-standings-list'),
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (choices.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            key: const Key('standings-period'),
                            isExpanded: true,
                            isDense: true,
                            dropdownColor: const Color(0xff20252b),
                            value: g?.id,
                            style: font(14),
                            items: [
                              for (final item in choices)
                                DropdownMenuItem(
                                  value: item.id,
                                  child: Text(
                                    [
                                      item.title,
                                      if (item.endsAt != null)
                                        MaterialLocalizations.of(
                                          context,
                                        ).formatShortDate(
                                          item.endsAt!.toLocal(),
                                        ),
                                      if (item.hasEnded)
                                        t('Encerrada', 'Ended', '已结束'),
                                    ].join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (id) {
                              if (id != null) {
                                _load(choices.firstWhere((e) => e.id == id));
                              }
                            },
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        CommunityAvatar(
                          name: name,
                          avatarUrl: avatar,
                          size: 56,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                headline,
                                style: font(17, weight: FontWeight.w500),
                              ),
                              if (subtitle.isNotEmpty)
                                Text(subtitle, style: font(13, color: muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (g != null)
                      Container(
                        constraints: const BoxConstraints(minHeight: 84),
                        decoration: const BoxDecoration(
                          border: Border.symmetric(
                            horizontal: BorderSide(color: stroke),
                          ),
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              stat(
                                mine == null ? '—' : '${mine.rank}º',
                                t(
                                  'de ${entries.length}',
                                  'of ${entries.length}',
                                  '共 ${entries.length} 人',
                                ),
                              ),
                              divider,
                              if (ended)
                                stat(
                                  end == null
                                      ? '—'
                                      : MaterialLocalizations.of(
                                          context,
                                        ).formatShortDate(end),
                                  t('fim', 'ended', '结束日期'),
                                  size: 15,
                                )
                              else
                                stat(
                                  days == null ? '—' : '${math.max(0, days)}',
                                  days == 1
                                      ? t('dia para o fim', 'day left', '天后结束')
                                      : t(
                                          'dias para o fim',
                                          'days left',
                                          '天后结束',
                                        ),
                                ),
                              divider,
                              stat(
                                type,
                                t('disputa', 'contest', '比赛项目'),
                                size: 17,
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 28),
                    Text(
                      ended
                          ? t('RESULTADO FINAL', 'FINAL STANDINGS', '最终排名')
                          : weekly
                          ? t('PLACAR DA SEMANA', 'WEEKLY STANDINGS', '本周排名')
                          : t('Placar do grupo', 'Group standings', '群组排行榜'),
                      style: font(
                        11,
                        color: muted,
                        weight: FontWeight.w600,
                      ).copyWith(letterSpacing: 1),
                    ),
                    const SizedBox(height: 6),
                    if (failed)
                      TextButton(
                        onPressed: () =>
                            _load(choices.length > 1 ? goal : null),
                        child: Text(
                          t(
                            'Erro ao carregar · Tentar novamente',
                            'Could not load · Retry',
                            '加载失败，点击重试',
                          ),
                        ),
                      )
                    else if (loading && entries.isEmpty)
                      const LinearProgressIndicator()
                    else if (entries.isEmpty)
                      Text(
                        g == null
                            ? t(
                                'Nenhuma disputa ativa',
                                'No active contest',
                                '暂无进行中的比赛',
                              )
                            : t(
                                'Sem resultados ainda',
                                'No results yet',
                                '暂无成绩',
                              ),
                        style: font(14, color: muted),
                      ),
                  ],
                ),
              ),
              for (final r in entries)
                Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: r.isMe
                        ? const Color(0x10ffffff)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${r.rank}',
                          style: font(
                            17,
                            color: r.rank == 1 ? white : muted,
                            weight: FontWeight.w300,
                          ),
                        ),
                      ),
                      CommunityAvatar(
                        name: r.displayName,
                        avatarUrl: r.avatarUrl,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          r.isMe ? t('Você', 'You', '你') : r.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: font(15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: MediaQuery.sizeOf(context).width * .186,
                        child: LinearProgressIndicator(
                          value: standingBar(r.currentValue, leader, low),
                          minHeight: 2,
                          backgroundColor: const Color(0x18ffffff),
                          color: r.isMe ? orange : const Color(0xb3ffffff),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 60,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            standingValue(r.currentValue, g),
                            style: font(17, weight: FontWeight.w300),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (entries.isNotEmpty)
                Container(
                  margin: const EdgeInsets.fromLTRB(10, 24, 10, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x0fffffff),
                    borderRadius: BorderRadius.circular(18),
                    border: const Border(
                      top: BorderSide(color: Color(0x50ff6900)),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: AppSvgIcon(
                          AppSvgAssets.atlas,
                          size: 18,
                          color: white,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Atlas', style: font(13, color: orange)),
                            Text(
                              "${ended ? t('Resultado final', 'Final standings', '最终排名') : t('Placar ao vivo', 'Live standings', '实时排名')} · ${ended ? '${entries.first.displayName} · ${standingValue(entries.first.currentValue, g)}' : headline}. $remaining"
                                  .trim(),
                              style: font(15, color: const Color(0xb8ffffff)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: 8,
            bottom: math.max(24, MediaQuery.paddingOf(context).bottom),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(83, 48),
                  side: const BorderSide(color: stroke),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(t('Fechar', 'Close', '关闭'), style: font(13)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: white,
                    minimumSize: const Size(145, 48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    t('Abrir conversa', 'Open conversation', '打开群聊'),
                    style: font(13, color: const Color(0xff111519)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
