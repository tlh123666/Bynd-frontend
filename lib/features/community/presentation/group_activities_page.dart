import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../design_system/design_system.dart';
import '../../activity/data/activity_type_directory_service.dart';
import '../data/remote_community_repository.dart';
import 'group_photo_message.dart';
import 'group_edit_sheet.dart';

String activityDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String ac(BuildContext c, String zh, String en, String pt) =>
    switch (Localizations.localeOf(c).languageCode) {
      'zh' => zh,
      'en' => en,
      _ => pt,
    };
String activitySource(BuildContext c, String source) => switch (source) {
  'manual' => ac(c, '手动录入', 'Manual', 'Manual'),
  'health' => ac(c, '每日手环数据', 'Daily wearable data', 'Dados diários'),
  'workout' => ac(c, '运动记录', 'Saved workouts', 'Treinos salvos'),
  'device' => ac(c, '设备同步', 'Device sync', 'Pulseira'),
  _ => ac(c, '导入或混合来源', 'Imported / mixed', 'Importado / misto'),
};
String activityAggregation(BuildContext c, String mode) => switch (mode) {
  'streak' => ac(c, '连续达标天数', 'Longest streak', 'Maior sequência'),
  'improvement' => ac(c, '个人进步比例', 'Personal improvement', 'Evolução pessoal'),
  'sum' => ac(c, '累计值', 'Total', 'Acumulado'),
  'average' => ac(c, '每日平均', 'Daily average', 'Média diária'),
  _ => ac(c, '达标天数', 'Days meeting target', 'Dias com meta atingida'),
};
const activityMetrics = {
  'bedtime': ('早睡', 'Early bedtime', 'Dormir cedo', '0/1'),
  'wake_time': ('规律起床', 'Regular wake time', 'Acordar no horário', '0/1'),
  'sleep_regular': (
    '睡眠规律性',
    'Sleep consistency',
    'Regularidade do sono',
    '0/1',
  ),
  'active_calories': ('活动热量', 'Active calories', 'Calorias ativas', 'kcal'),
  'zone2_minutes': ('心率二区训练', 'Zone 2 training', 'Treino na zona 2', 'min'),
  'meal_steps': ('饭后散步', 'After-meal walk', 'Caminhada após refeição', 'steps'),
  'active_hours': ('久坐打断', 'Active hours', 'Horas ativas', 'h'),
  'recovery_score': (
    '恢复目标',
    'Recovery target',
    'Meta de recuperação',
    'points',
  ),
  'steps': ('步数', 'Steps', 'Passos', 'steps'),
  'hrv_ms': ('心率变异性', 'HRV', 'VFC', 'ms'),
  'sleep_minutes': ('睡眠时长', 'Sleep duration', 'Duração do sono', 'min'),
  'sleep_score': ('睡眠评分', 'Sleep score', 'Nota do sono', 'points'),
  'distance_km': ('运动距离', 'Distance', 'Distância', 'km'),
  'active_minutes': ('运动时长', 'Active minutes', 'Minutos ativos', 'min'),
  'calories': ('热量', 'Calories', 'Calorias', 'kcal'),
  'workout_count': ('训练次数', 'Workouts', 'Treinos', 'sessions'),
};
String metricLabel(BuildContext c, String k) {
  final v = activityMetrics[k];
  return v == null ? k : ac(c, v.$1, v.$2, v.$3);
}

const _binaryMetrics = {'bedtime', 'wake_time', 'sleep_regular'};
const _clockDefaults = {'bedtime': 1380, 'wake_time': 420, 'meal_steps': 720};
const _targets = {
  'steps': '8000',
  'active_minutes': '30',
  'workout_count': '1',
  'calories': '300',
  'active_calories': '300',
  'distance_km': '3',
  'sleep_minutes': '480',
  'sleep_score': '80',
  'hrv_ms': '',
  'zone2_minutes': '20',
  'active_hours': '6',
  'meal_steps': '1000',
  'recovery_score': '70',
};

List<String> rankingModes(String source, String metric) {
  if (_binaryMetrics.contains(metric) ||
      metric == 'hrv_ms' ||
      metric == 'recovery_score') {
    return ['days', 'streak'];
  }
  return [
    'sum',
    'average',
    'days',
    'streak',
    if (source == 'health' && !{'meal_steps', 'active_hours'}.contains(metric))
      'improvement',
  ];
}

String clockLabel(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
String ruleText(
  BuildContext c,
  String metric,
  String aggregation,
  int? minute,
) {
  final at = clockLabel(minute ?? 0);
  final description = switch (metric) {
    'bedtime' => ac(
      c,
      '当地时间 $at 前入睡（含当刻，按起床日记）',
      'Asleep by $at local time, counted on wake day',
      'Dormir até $at no horário local, pelo dia de acordar',
    ),
    'wake_time' => ac(
      c,
      '当地时间 $at 前后 30 分钟内起床',
      'Wake within 30 min of $at local time',
      'Acordar até 30 min antes ou depois de $at, hora local',
    ),
    'sleep_regular' => ac(
      c,
      '与前一晚相比，入睡和起床时间偏差均不超过 30 分钟',
      'Bedtime and wake time both within 30 min of the previous night',
      'Dormir e acordar com variação de até 30 min em relação à noite anterior',
    ),
    'meal_steps' => ac(
      c,
      '从当地时间 $at 起一小时内的步数，按设定时段估算',
      'Steps in the hour starting at $at local time, using a fixed meal window',
      'Passos na hora após $at, usando um intervalo fixo local',
    ),
    'active_hours' => ac(
      c,
      '每个走满 100 步的自然小时计一次，估算活动频次',
      'Each clock hour with 100+ steps counts once, as an activity estimate',
      'Cada hora com 100 passos ou mais conta uma vez como estimativa de atividade',
    ),
    'zone2_minutes' => ac(
      c,
      '仅统计运动心率记录中第二区间的分钟数',
      'Minutes in heart rate zone 2 during workouts',
      'Minutos de treino na zona cardíaca 2',
    ),
    'active_calories' => ac(
      c,
      '只统计活动消耗，不含基础代谢',
      'Activity only, excluding resting calories',
      'Somente gasto ativo, sem metabolismo basal',
    ),
    _ => '',
  };
  return [
    if (description.isNotEmpty) description,
    if (aggregation == 'streak')
      ac(
        c,
        '按最长连续达标天数排名，缺失日期会中断连续记录。',
        'Longest run of days meeting target. Gaps break the run.',
        'Maior sequência de dias com meta atingida. Dias sem registro interrompem a sequência.',
      ),
    if (aggregation == 'improvement')
      ac(
        c,
        '比较所选时段与活动前 7 天的日均值。基准至少 3 天且均值大于零，仅用同步记录。',
        'Average change vs. the 7 days before the event. Requires 3+ synced days and a positive baseline.',
        'Variação da média em relação aos 7 dias anteriores. Exige 3 dias sincronizados e média inicial positiva.',
      ),
  ].join('\n');
}

class GroupActivitiesPage extends StatefulWidget {
  const GroupActivitiesPage({
    super.key,
    required this.repository,
    required this.groupId,
    required this.groupName,
  });
  final RemoteCommunityRepository repository;
  final String groupId, groupName;
  static Future<void> openDetail(
    BuildContext context, {
    required RemoteCommunityRepository repository,
    required String groupId,
    required String goalId,
  }) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => _ActivityDetail(
        repository: repository,
        groupId: groupId,
        goalId: goalId,
      ),
    ),
  );
  @override
  State<GroupActivitiesPage> createState() => _ActivitiesState();
}

class _ActivitiesState extends State<GroupActivitiesPage> {
  List<Map<String, dynamic>> _items = [];
  bool _busy = true, _manage = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final group = await widget.repository.groupDetail(widget.groupId);
      final data = await widget.repository.activityRequest(
        'GET',
        widget.groupId,
      );
      if (mounted) {
        setState(() {
          _items = (data['items'] as List? ?? [])
              .whereType<Map>()
              .map((r) => Map<String, dynamic>.from(r))
              .toList();
          _manage = ['owner', 'admin'].contains(group.role);
          _error = null;
          _busy = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _busy = false;
        });
      }
    }
  }

  Future<void> _manageActivity(Map<String, dynamic> goal) async {
    final id = goal['id'] as String;
    final edit = ac(context, '编辑活动', 'Edit activity', 'Editar atividade');
    final end = ac(context, '结束活动', 'End activity', 'Encerrar atividade');
    final delete = ac(context, '删除活动', 'Delete activity', 'Excluir atividade');
    final active =
        goal['status'] == 'active' &&
        !(DateTime.tryParse('${goal['endsAt']}')?.isBefore(DateTime.now()) ??
            false);
    final action = await AppFrostedModalSheet.show<String>(
      context,
      waitForExit: true,
      surfaceTint: const Color(0xf5161b21),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active)
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: Colors.white),
                title: Text(edit, style: const TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(ctx, 'edit'),
              ),
            if (active)
              ListTile(
                leading: const Icon(
                  Icons.flag_outlined,
                  color: Color(0xffff9488),
                ),
                title: Text(
                  end,
                  style: const TextStyle(color: Color(0xffff9488)),
                ),
                onTap: () => Navigator.pop(ctx, 'end'),
              ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: Color(0xffff9488),
              ),
              title: Text(
                delete,
                style: const TextStyle(color: Color(0xffff9488)),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
      final ok = await confirmGroupChange(
        context,
        goal['title'] as String,
        ac(
          context,
          '永久删除活动、打卡和排名？群消息和原始健康记录会保留。',
          'Delete activity, check-ins and rankings permanently? Messages and original health data remain.',
          'Excluir atividade, registros e placar para sempre? Mensagens e dados de saúde originais serão mantidos.',
        ),
        delete,
      );
      if (!ok || !mounted) return;
      try {
        await widget.repository.activityRequest(
          'DELETE',
          widget.groupId,
          suffix: '/$id',
        );
        if (mounted) await _load();
      } catch (e) {
        if (mounted) AppNotice.error(context, e.toString());
      }
      return;
    }
    if (action == 'edit') {
      final saved = await editGroupInfo(
        context,
        name: goal['title'] as String,
        description: goal['description'] as String? ?? '',
        rename: true,
        activity: true,
        save: (title, description) async {
          await widget.repository.activityRequest(
            'PATCH',
            widget.groupId,
            suffix: '/$id/details',
            body: {'title': title, 'description': description},
          );
        },
      );
      if (saved && mounted) await _load();
      return;
    }
    final ok = await confirmGroupChange(
      context,
      goal['title'] as String,
      ac(
        context,
        '结束后无法继续打卡。',
        'Check-ins will close.',
        'Não será possível fazer novos registros.',
      ),
      end,
    );
    if (!mounted || !ok) return;
    try {
      await widget.repository.endGroupGoal(widget.groupId, id);
      if (mounted) await _load();
    } catch (e) {
      if (mounted) AppNotice.error(context, e.toString());
    }
  }

  Future<void> _create() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _ActivityEditor(
          repository: widget.repository,
          groupId: widget.groupId,
        ),
      ),
    );
    if (result == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    backgroundColor: const Color(0xFF151A1F),
    appBar: AppBar(
      title: Text(ac(c, '小组活动', 'Group activities', 'Atividades do grupo')),
      actions: [
        if (_manage)
          IconButton(
            key: const Key('create-group-activity'),
            onPressed: _create,
            icon: const Icon(Icons.add),
          ),
      ],
    ),
    body: _busy
        ? const Center(child: AppLoadingIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_error != null)
                  AppNotice(kind: AppNoticeKind.error, message: _error!),
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      ac(c, '还没有活动', 'No activities yet', 'Nenhuma atividade'),
                    ),
                  ),
                for (final g in _items)
                  Card(
                    child: ListTile(
                      title: Text('${g['title']}'),
                      subtitle: Text(
                        '${metricLabel(c, '${g['metric']}')} · ${g['status']} · ${g['aggregation'] == 'improvement' && g['myRanked'] != true ? '—' : "${g['myCurrentValue']} ${g['scoreUnit'] ?? g['unit']}"}',
                      ),
                      trailing: _manage
                          ? IconButton(
                              key: ValueKey('manage-activity-${g['id']}'),
                              tooltip: ac(
                                c,
                                '管理活动',
                                'Manage activity',
                                'Gerenciar atividade',
                              ),
                              icon: const Icon(Icons.more_horiz),
                              onPressed: () => _manageActivity(g),
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: () async {
                        if ('${g['aggregation'] ?? ''}'.isEmpty) {
                          AppNotice.show(
                            c,
                            kind: AppNoticeKind.info,
                            message: ac(
                              c,
                              '旧活动仅保留原进度，请创建每日活动',
                              'Legacy activity: create a daily activity',
                              'Atividade antiga: crie uma atividade diária',
                            ),
                          );
                          return;
                        }
                        await Navigator.push(
                          c,
                          MaterialPageRoute(
                            builder: (_) => _ActivityDetail(
                              repository: widget.repository,
                              groupId: widget.groupId,
                              goalId: '${g['id']}',
                            ),
                          ),
                        );
                        if (mounted) await _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
  );
}

class _ActivityEditor extends StatefulWidget {
  const _ActivityEditor({required this.repository, required this.groupId});
  final RemoteCommunityRepository repository;
  final String groupId;
  @override
  State<_ActivityEditor> createState() => _ActivityEditorState();
}

class _ActivityEditorState extends State<_ActivityEditor> {
  final _title = TextEditingController(),
      _description = TextEditingController(),
      _target = TextEditingController(text: '8000'),
      _duration = TextEditingController(text: '21');
  String _metric = 'steps',
      _source = 'health',
      _aggregation = 'sum',
      _sport = '';
  int? _minute;
  void _selectMetric(String metric, {String? mode}) {
    _metric = metric;
    _minute = _clockDefaults[metric];
    _aggregation =
        mode ??
        (metric == 'recovery_score' ||
                metric == 'hrv_ms' ||
                _binaryMetrics.contains(metric)
            ? 'days'
            : 'sum');
    _target.text = _aggregation == 'improvement'
        ? '10'
        : _targets[metric] ?? '1';
  }

  bool _manual = true, _saving = false;
  String? _error;
  List<(String, String)> _sports = [];
  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sports.isEmpty) _loadSports();
  }

  Future<void> _loadSports() async {
    try {
      final d = await ActivityTypeDirectoryService(
        client: widget.repository.client,
      ).load(locale: Localizations.localeOf(context).languageCode);
      if (mounted) {
        setState(
          () => _sports = d.types
              .where((t) => t.isTraining)
              .map((t) => (t.id, t.displayName ?? t.id))
              .toList(),
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final target = double.tryParse(_target.text.replaceAll(',', '.')),
        days = int.tryParse(_duration.text);
    if (_saving) return;
    if (_title.text.trim().isEmpty ||
        target == null ||
        !target.isFinite ||
        target <= 0 ||
        (_metric == 'recovery_score' && target > 100) ||
        (_metric == 'active_hours' && _aggregation != 'sum' && target > 24) ||
        days == null ||
        days < 1 ||
        days > 366) {
      setState(
        () => _error = ac(
          context,
          '填写标题、正数目标和 1–366 天周期',
          'Enter a title, positive target and 1–366 days',
          'Informe título, meta positiva e 1–366 dias',
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final now = DateTime.now().toUtc();
      final start = DateTime.utc(now.year, now.month, now.day);
      await widget.repository.activityRequest(
        'POST',
        widget.groupId,
        body: {
          'title': _title.text.trim(),
          'description': _description.text.trim(),
          'category': _source == 'health' ? 'health' : 'training',
          'metric': _metric,
          'trackingMode': _source,
          'activityCode': _source == 'workout' ? _sport : '',
          'aggregation': _aggregation,
          if (_minute != null) 'windowMinute': _minute,
          'allowManual': _manual && _aggregation != 'improvement',
          'targetValue': target,
          'unit': activityMetrics[_metric]!.$4,
          'startsAt': start.toIso8601String(),
          'endsAt': start
              .add(Duration(days: days))
              .subtract(const Duration(milliseconds: 1))
              .toIso8601String(),
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext c) =>
      PopScope(canPop: !_saving, child: _buildContent(c));

  Widget _buildContent(BuildContext c) => Scaffold(
    appBar: AppBar(
      title: Text(ac(c, '发布活动', 'Publish activity', 'Criar atividade')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: PopupMenuButton<String>(
            key: const Key('activity-templates'),
            enabled: !_saving,
            onSelected: (k) => setState(() {
              final streak = k == 'streak', improvement = k == 'improvement';
              _source = streak || k == 'zone2_minutes' ? 'workout' : 'health';
              _sport = '';
              _selectMetric(
                streak
                    ? 'workout_count'
                    : improvement
                    ? 'steps'
                    : k,
                mode: streak || improvement ? k : null,
              );
            }),
            itemBuilder: (_) => [
              for (final key in [
                'bedtime',
                'wake_time',
                'streak',
                'active_calories',
                'zone2_minutes',
                'meal_steps',
                'active_hours',
                'sleep_regular',
                'recovery_score',
                'improvement',
              ])
                PopupMenuItem(
                  value: key,
                  child: Text(
                    key == 'streak'
                        ? ac(
                            c,
                            '连续运动',
                            'Workout streak',
                            'Treinos consecutivos',
                          )
                        : key == 'improvement'
                        ? activityAggregation(c, key)
                        : metricLabel(c, key),
                  ),
                ),
            ],
            child: Chip(
              avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
              label: Text(
                ac(c, '选择活动模板', 'Activity templates', 'Modelos de atividade'),
              ),
            ),
          ),
        ),
        TextField(
          key: const Key('activity-title'),
          controller: _title,
          readOnly: _saving,
          maxLength: 160,
          decoration: InputDecoration(
            labelText: ac(c, '活动名称', 'Title', 'Título'),
          ),
        ),
        TextField(
          key: const Key('activity-description'),
          controller: _description,
          readOnly: _saving,
          maxLength: 1000,
          maxLines: 3,
          minLines: 1,
          decoration: InputDecoration(
            labelText: ac(c, '活动简介', 'Description', 'Descrição'),
          ),
        ),
        DropdownButtonFormField<String>(
          key: ValueKey(('source', _source)),
          initialValue: _source,
          items: [
            for (final s in ['health', 'workout', 'manual'])
              DropdownMenuItem(
                value: s,
                child: Text(switch (s) {
                  'health' => ac(
                    c,
                    '每日手环数据',
                    'Daily wearable data',
                    'Dados diários da pulseira',
                  ),
                  'workout' => ac(
                    c,
                    '已保存的运动记录',
                    'Saved workouts',
                    'Treinos salvos',
                  ),
                  _ => ac(c, '手动打卡', 'Manual check-ins', 'Registro manual'),
                }),
              ),
          ],
          onChanged: _saving
              ? null
              : (v) => setState(() {
                  _source = v!;
                  _selectMetric('steps');
                  _sport = '';
                }),
          decoration: InputDecoration(
            labelText: ac(c, '数据来源', 'Data source', 'Fonte'),
          ),
        ),
        DropdownButtonFormField<String>(
          key: ValueKey((_source, _metric)),
          isExpanded: true,
          initialValue: _metric,
          items: [
            for (final k in activityMetrics.keys.where(
              (k) => switch (_source) {
                'health' => !{'workout_count', 'zone2_minutes'}.contains(k),
                'workout' => {
                  'steps',
                  'workout_count',
                  'distance_km',
                  'active_minutes',
                  'calories',
                  'zone2_minutes',
                }.contains(k),
                _ => {
                  'steps',
                  'sleep_minutes',
                  'sleep_score',
                  'distance_km',
                  'active_minutes',
                  'calories',
                  'workout_count',
                }.contains(k),
              },
            ))
              DropdownMenuItem(value: k, child: Text(metricLabel(c, k))),
          ],
          onChanged: _saving
              ? null
              : (v) => setState(() {
                  _selectMetric(
                    v!,
                    mode:
                        _aggregation == 'improvement' &&
                            rankingModes(_source, v).contains('improvement')
                        ? 'improvement'
                        : null,
                  );
                }),
          decoration: InputDecoration(
            labelText: ac(c, '统计指标', 'Metric', 'Métrica'),
          ),
        ),
        if (_source == 'workout')
          DropdownButtonFormField<String>(
            initialValue: _sport,
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(ac(c, '所有训练', 'All training', 'Todos os treinos')),
              ),
              for (final s in _sports)
                DropdownMenuItem(value: s.$1, child: Text(s.$2)),
            ],
            onChanged: _saving ? null : (v) => setState(() => _sport = v!),
            isExpanded: true,
            decoration: InputDecoration(
              labelText: ac(
                c,
                '运动类型（可选择跑步）',
                'Sport (e.g. running)',
                'Modalidade (ex.: corrida)',
              ),
            ),
          ),
        if (_minute != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: Text(ac(c, '当地时间', 'Local time', 'Hora local')),
            trailing: Text(
              clockLabel(_minute!),
              style: Theme.of(c).textTheme.titleLarge,
            ),
            onTap: _saving
                ? null
                : () async {
                    final picked = await showTimePicker(
                      context: c,
                      initialTime: TimeOfDay(
                        hour: _minute! ~/ 60,
                        minute: _minute! % 60,
                      ),
                    );
                    if (!mounted || picked == null) return;
                    setState(() {
                      final m = picked.hour * 60 + picked.minute;
                      _minute = _metric == 'meal_steps'
                          ? (m ~/ 10 * 10).clamp(0, 1380)
                          : m;
                    });
                  },
          ),
        DropdownButtonFormField<String>(
          key: ValueKey(('mode', _source, _metric, _aggregation)),
          initialValue: _aggregation,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: ac(c, '排名方式', 'Ranking', 'Classificação'),
          ),
          items: [
            for (final mode in rankingModes(_source, _metric))
              DropdownMenuItem(
                value: mode,
                child: Text(activityAggregation(c, mode)),
              ),
          ],
          onChanged: _saving
              ? null
              : (v) => setState(() {
                  if (v == 'improvement') {
                    _target.text = '10';
                  } else if (_aggregation == 'improvement') {
                    _target.text = _targets[_metric] ?? '1';
                  }
                  _aggregation = v!;
                }),
        ),
        if (ruleText(c, _metric, _aggregation, _minute).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              ruleText(c, _metric, _aggregation, _minute),
              style: Theme.of(c).textTheme.bodySmall,
            ),
          ),
        if (!_binaryMetrics.contains(_metric))
          TextField(
            controller: _target,
            readOnly: _saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              suffixText: _aggregation == 'improvement'
                  ? '%'
                  : activityMetrics[_metric]!.$4,
              labelText: {'days', 'streak'}.contains(_aggregation)
                  ? ac(c, '每日达标阈值', 'Daily threshold', 'Meta diária')
                  : ac(c, '目标值', 'Target', 'Meta'),
            ),
          ),
        TextField(
          controller: _duration,
          readOnly: _saving,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: ac(
              c,
              '活动天数（1–366）',
              'Duration (1–366 days)',
              'Duração (1–366 dias)',
            ),
          ),
        ),
        if (_source != 'manual' && _aggregation != 'improvement')
          SwitchListTile(
            value: _manual,
            onChanged: _saving ? null : (v) => setState(() => _manual = v),
            title: Text(
              ac(
                c,
                '允许手动补录',
                'Allow manual entries',
                'Permitir registro manual',
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            ac(
              c,
              '活动按 UTC 日期统计；成员参加后分享所选指标。规则发布后固定，缺失数据不计入平均或排名。',
              'UTC calendar days; joining shares the selected metric. Rules are fixed after publication. Missing data is excluded.',
              'Datas em UTC; ao participar, você compartilha a métrica escolhida. Regras fixas e dados ausentes excluídos.',
            ),
          ),
        ),
        if (_error != null)
          AppNotice(kind: AppNoticeKind.error, message: _error!),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(ac(c, '发布活动', 'Publish', 'Publicar')),
        ),
      ],
    ),
  );
}

class _ActivityDetail extends StatefulWidget {
  const _ActivityDetail({
    required this.repository,
    required this.groupId,
    required this.goalId,
  });
  final RemoteCommunityRepository repository;
  final String groupId, goalId;
  @override
  State<_ActivityDetail> createState() => _ActivityDetailState();
}

class _ActivityDetailState extends State<_ActivityDetail> {
  Map<String, dynamic>? _data;
  String? _error, _date;
  bool _busy = false;
  Map<String, dynamic> get g =>
      Map<String, dynamic>.from(_data?['goal'] as Map? ?? {});
  @override
  void initState() {
    super.initState();
    _load();
  }

  int _revision = 0;
  Future<void> _load() async {
    final revision = ++_revision;
    try {
      final d = await widget.repository.activityRequest(
        'GET',
        widget.groupId,
        suffix:
            '/${widget.goalId}/activity${_date == null ? '' : '?date=$_date'}',
      );
      if (mounted && revision == _revision) {
        setState(() {
          _data = d;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && revision == _revision) {
        setState(() => _error = e.toString());
      }
    }
  }

  Future<void> _participate() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.repository.updateGoalParticipation(
        widget.groupId,
        widget.goalId,
        state: g['myParticipationState'] == 'participating'
            ? 'standby'
            : 'participating',
      );
      await _load();
    } catch (e) {
      if (mounted) AppNotice.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _day([Map? previous]) async {
    await AppFrostedModalSheet.show<void>(
      context,
      waitForExit: true,
      constrainContentHeight: true,
      builder: (_) => _DailyEditor(
        repository: widget.repository,
        groupId: widget.groupId,
        goal: g,
        previous: previous,
        records: (_data?['days'] as List? ?? []).whereType<Map>().toList(),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _end() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(ac(c, '结束活动？', 'End activity?', 'Encerrar atividade?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(ac(c, '取消', 'Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(ac(c, '结束', 'End', 'Encerrar')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await widget.repository.endGroupGoal(widget.groupId, widget.goalId);
      await _load();
    } catch (e) {
      if (mounted) AppNotice.error(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext c) {
    final rows = (_data?['days'] as List? ?? []).whereType<Map>().toList();
    final today = rows
        .where((r) => r['date'] == activityDate(DateTime.now().toUtc()))
        .firstOrNull;
    final rule = ruleText(
      c,
      '${g['metric']}',
      '${g['aggregation']}',
      g['windowMinute'] as int?,
    );
    final rank = (_data?['ranking'] as Map? ?? {})['items'] as List? ?? [];
    return Scaffold(
      appBar: AppBar(
        title: Text('${g['title'] ?? ac(c, '活动详情', 'Activity', 'Atividade')}'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_error != null)
              AppNotice(kind: AppNoticeKind.error, message: _error!),
            if (_data == null && _error == null) const AppLoadingIndicator(),
            if (_data != null) ...[
              if ((g['description'] as String? ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(g['description'] as String),
                ),
              Text(
                '${metricLabel(c, '${g['metric']}')} · ${activityAggregation(c, '${g['aggregation']}')} · ${activitySource(c, '${g['trackingMode']}')}',
              ),
              Text('${g['startsAt']} → ${g['endsAt']} · UTC'),
              if (!_binaryMetrics.contains(g['metric']))
                Text(
                  "${g['targetValue']} ${g['aggregation'] == 'improvement' ? '%' : g['unit']}",
                ),
              if (rule.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(rule),
                ),
              if (g['aggregation'] == 'improvement' &&
                  g['myParticipationState'] == 'participating' &&
                  g['myBaselineReady'] == false)
                Text(
                  ac(
                    c,
                    '活动前的同步数据不足或均值为零，暂不参与排名。',
                    'Insufficient history or zero baseline. You are currently unranked.',
                    'Histórico insuficiente ou média inicial zero. Você ainda não está no ranking.',
                  ),
                  style: TextStyle(color: Theme.of(c).colorScheme.primary),
                ),
              Text(
                ac(
                  c,
                  '参加活动即同意向本群展示所选指标和排名，仅缺失时可补录，同步后优先使用设备值。',
                  'Joining shares the metric and rank with this group. Synced readings take priority over manual entries.',
                  'Participar compartilha a métrica e posição com o grupo. Dados sincronizados têm prioridade sobre registros manuais.',
                ),
              ),
              if (g['myParticipationState'] == 'participating' ||
                  (g['status'] == 'active' &&
                      !(DateTime.tryParse(
                            '${g['endsAt']}',
                          )?.isBefore(DateTime.now().toUtc()) ??
                          false)))
                FilledButton(
                  onPressed: _busy ? null : _participate,
                  child: Text(
                    g['myParticipationState'] == 'participating'
                        ? ac(c, '退出活动', 'Leave activity', 'Sair da atividade')
                        : ac(
                            c,
                            '参加活动并分享指标',
                            'Join and share metric',
                            'Participar e compartilhar métrica',
                          ),
                  ),
                ),
              if (g['status'] == 'active' &&
                  !(DateTime.tryParse(
                        '${g['endsAt']}',
                      )?.isBefore(DateTime.now().toUtc()) ??
                      false) &&
                  g['myParticipationState'] == 'participating')
                FilledButton.tonal(
                  key: const Key('activity-checkin'),
                  onPressed: () => _day(today),
                  child: Text(
                    today == null && g['trackingMode'] != 'manual'
                        ? (g['allowManual'] == true
                              ? ac(
                                  c,
                                  '今日暂无同步数据 · 手动打卡',
                                  'No reading today · Add manually',
                                  'Sem dados hoje · Registrar manualmente',
                                )
                              : ac(
                                  c,
                                  '等待同步 · 查看日期',
                                  'Awaiting sync · Check dates',
                                  'Aguardando sincronização · Ver datas',
                                ))
                        : ac(
                            c,
                            '今日打卡 / 补录',
                            'Check in / edit day',
                            'Registrar / corrigir dia',
                          ),
                  ),
                ),
              const SizedBox(height: 20),
              Text(
                ac(c, '排行榜', 'Leaderboard', 'Classificação'),
                style: Theme.of(c).textTheme.titleLarge,
              ),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(ac(c, '总榜', 'Overall', 'Geral')),
                    selected: _date == null,
                    onSelected: (_) {
                      setState(() => _date = null);
                      _load();
                    },
                  ),
                  for (final period in [
                    'week',
                    activityDate(
                      DateTime.now().toUtc().subtract(const Duration(days: 1)),
                    ),
                  ])
                    ChoiceChip(
                      label: Text(
                        period == 'week'
                            ? ac(c, '本周', 'This week', 'Esta semana')
                            : ac(c, '昨日', 'Yesterday', 'Ontem'),
                      ),
                      selected: _date == period,
                      onSelected: (_) {
                        setState(() => _date = period);
                        _load();
                      },
                    ),
                  ActionChip(
                    label: Text(
                      (_date == 'week' ? null : _date) ??
                          ac(
                            c,
                            '选择每日榜',
                            'Daily leaderboard',
                            'Classificação diária',
                          ),
                    ),
                    onPressed: () async {
                      final now = DateTime.now().toUtc();
                      final d = await showDatePicker(
                        context: c,
                        initialDate: now,
                        firstDate: DateTime.parse('${g['startsAt']}'),
                        lastDate: now,
                      );
                      if (d != null) {
                        setState(() => _date = activityDate(d));
                        await _load();
                      }
                    },
                  ),
                ],
              ),
              if (rank.isEmpty)
                Text(
                  ac(
                    c,
                    '暂无有效打卡数据',
                    'No recorded data yet',
                    'Ainda sem registros',
                  ),
                ),
              for (final r in rank)
                ListTile(
                  leading: Text('${r['rank']}'),
                  title: Text('${r['displayName']}'),
                  subtitle: Text(
                    ac(
                      c,
                      '${r['recordedDays']} 天 · 手动 ${r['manualDays']} 天',
                      '${r['recordedDays']} days · ${r['manualDays']} manual',
                      '${r['recordedDays']} dias · ${r['manualDays']} manuais',
                    ),
                  ),
                  trailing: Text(
                    '${r['currentValue']} ${(_data?['ranking'] as Map?)?['unit'] ?? g['unit']}',
                  ),
                ),
              const SizedBox(height: 20),
              Text(
                ac(c, '我的每日记录', 'My daily records', 'Meus registros diários'),
                style: Theme.of(c).textTheme.titleLarge,
              ),
              for (final r in rows)
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(
                          '${r['date']} · ${_binaryMetrics.contains(g['metric']) ? (r['value'] == 1 ? ac(c, '达标', 'Met', 'Atingida') : ac(c, '未达标', 'Missed', 'Não atingida')) : "${r['value']} ${g['unit']}"}',
                        ),
                        subtitle: Text(
                          '${activitySource(c, '${r['source']}')} · ${r['note'] ?? ''}',
                        ),
                        trailing:
                            g['status'] == 'active' &&
                                !(DateTime.tryParse(
                                      '${g['endsAt']}',
                                    )?.isBefore(DateTime.now().toUtc()) ??
                                    false)
                            ? const Icon(Icons.edit_outlined)
                            : null,
                        onTap:
                            g['status'] == 'active' &&
                                !(DateTime.tryParse(
                                      '${g['endsAt']}',
                                    )?.isBefore(DateTime.now().toUtc()) ??
                                    false)
                            ? () => _day(r)
                            : null,
                      ),
                      if (r['photoUrl'] != null)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: GroupPhotoMessage(
                            url: '${r['photoUrl']}',
                            caption: '${r['note'] ?? ''}',
                          ),
                        ),
                    ],
                  ),
                ),
              if (g['canManage'] == true &&
                  g['status'] == 'active' &&
                  !(DateTime.tryParse(
                        '${g['endsAt']}',
                      )?.isBefore(DateTime.now().toUtc()) ??
                      false))
                TextButton(
                  onPressed: _end,
                  child: Text(
                    ac(c, '结束活动', 'End activity', 'Encerrar atividade'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DailyEditor extends StatefulWidget {
  const _DailyEditor({
    required this.repository,
    required this.groupId,
    required this.goal,
    this.previous,
    required this.records,
  });
  final RemoteCommunityRepository repository;
  final String groupId;
  final Map<String, dynamic> goal;
  final Map? previous;
  final List<Map> records;
  @override
  State<_DailyEditor> createState() => _DailyEditorState();
}

class _DailyEditorState extends State<_DailyEditor> {
  late final _value = TextEditingController(
        text: '${widget.previous?['value'] ?? ''}',
      ),
      _note = TextEditingController(text: '${widget.previous?['note'] ?? ''}');
  late String _date =
      widget.previous?['date'] as String? ??
      activityDate(DateTime.now().toUtc());
  late String _source =
      (widget.previous == null && widget.goal['allowManual'] == true) ||
          widget.previous?['source'] == 'manual' ||
          widget.goal['trackingMode'] == 'manual'
      ? 'manual'
      : 'device';
  Uint8List? _photo;
  String? _photoId, _error;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _photoId = widget.previous?['photoMessageId'] as String?;
  }

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final f = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 2000,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (f != null) {
        final b = await f.readAsBytes();
        if (mounted) {
          setState(() {
            _photo = b;
            _photoId = null;
            _request = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  String _request = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  Future<void> _save() async {
    if (_saving) return;
    final value = double.tryParse(_value.text.replaceAll(',', '.'));
    if (_source == 'manual' &&
        (value == null || !value.isFinite || value < 0)) {
      setState(
        () => _error = ac(
          context,
          '请输入有效数值',
          'Enter a valid number',
          'Informe um número válido',
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_photo != null && _photoId == null) {
        final sent = await widget.repository.sendPhotoMessage(
          widget.groupId,
          _photo!,
          clientRequestId: _request,
          caption: '${widget.goal['title']} · $_date · ${_note.text}'.characters
              .take(280)
              .toString(),
        );
        _photoId = sent.id;
      }
      await widget.repository.activityRequest(
        'PUT',
        widget.groupId,
        suffix: '/${widget.goal['id']}/days',
        body: {
          'date': _date,
          'source': _source,
          'value': value ?? 0,
          'note': _note.text.trim(),
          'photoMessageId': ?_photoId,
        },
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext c) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          ac(c, '每日打卡', 'Daily check-in', 'Registro diário'),
          style: Theme.of(c).textTheme.titleLarge,
        ),
        TextButton(
          onPressed: _saving
              ? null
              : () async {
                  final d = await showDatePicker(
                    context: c,
                    initialDate: DateTime.parse(_date),
                    firstDate: DateTime.parse('${widget.goal['startsAt']}'),
                    lastDate: DateTime.now().toUtc(),
                  );
                  if (d != null && mounted && activityDate(d) != _date) {
                    setState(() {
                      _date = activityDate(d);
                      final row = widget.records
                          .where((r) => r['date'] == _date)
                          .firstOrNull;
                      _photoId = row?['photoMessageId'] as String?;
                      _photo = null;
                      _value.text = '${row?['value'] ?? ''}';
                      _note.text = '${row?['note'] ?? ''}';
                      _source =
                          widget.goal['trackingMode'] == 'manual' ||
                              row?['source'] == 'manual' ||
                              (row == null &&
                                  widget.goal['allowManual'] == true)
                          ? 'manual'
                          : 'device';
                      _request = DateTime.now().microsecondsSinceEpoch
                          .toRadixString(36);
                    });
                  }
                },
          child: Text('$_date · UTC'),
        ),
        DropdownButtonFormField<String>(
          key: ValueKey(_date),
          initialValue: _source,
          items: [
            if (widget.goal['trackingMode'] != 'manual')
              DropdownMenuItem(
                value: 'device',
                child: Text(
                  ac(
                    c,
                    '使用同步记录（数值由服务器读取）',
                    'Use synced reading',
                    'Usar leitura sincronizada',
                  ),
                ),
              ),
            if (widget.goal['trackingMode'] == 'manual' ||
                (widget.goal['allowManual'] == true &&
                    !widget.records.any(
                      (r) => r['date'] == _date && r['source'] != 'manual',
                    )))
              DropdownMenuItem(
                value: 'manual',
                child: Text(ac(c, '手动录入', 'Manual entry', 'Registro manual')),
              ),
          ],
          onChanged: _saving ? null : (v) => setState(() => _source = v!),
        ),
        if (_source == 'manual' &&
            _binaryMetrics.contains(widget.goal['metric']))
          SegmentedButton<String>(
            emptySelectionAllowed: true,
            segments: [
              ButtonSegment(
                value: '1',
                label: Text(ac(c, '达标', 'Met', 'Atingida')),
              ),
              ButtonSegment(
                value: '0',
                label: Text(ac(c, '未达标', 'Missed', 'Não atingida')),
              ),
            ],
            selected: _value.text.isEmpty
                ? {}
                : {double.tryParse(_value.text) == 1 ? '1' : '0'},
            onSelectionChanged: _saving
                ? null
                : (v) => setState(() => _value.text = v.firstOrNull ?? ''),
          )
        else if (_source == 'manual')
          TextField(
            key: const Key('activity-daily-value'),
            controller: _value,
            readOnly: _saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText:
                  '${metricLabel(c, '${widget.goal['metric']}')} (${widget.goal['unit']})',
            ),
          ),
        TextField(
          controller: _note,
          readOnly: _saving,
          maxLength: 400,
          decoration: InputDecoration(
            labelText: ac(c, '备注', 'Note', 'Observação'),
          ),
        ),
        if (_photo != null)
          SizedBox(
            height: 160,
            child: Image.memory(_photo!, fit: BoxFit.contain),
          ),
        Wrap(
          children: [
            TextButton.icon(
              onPressed: _saving ? null : () => _pick(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(ac(c, '拍照打卡', 'Camera', 'Câmera')),
            ),
            TextButton.icon(
              onPressed: _saving ? null : () => _pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_outlined),
              label: Text(ac(c, '相册', 'Gallery', 'Galeria')),
            ),
            if (_photo != null || _photoId != null)
              TextButton(
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _photo = null;
                        _photoId = null;
                      }),
                child: Text(ac(c, '移除照片', 'Remove photo', 'Remover foto')),
              ),
          ],
        ),
        if (_error != null)
          AppNotice(kind: AppNoticeKind.error, message: _error!),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(ac(c, '保存打卡', 'Save check-in', 'Salvar registro')),
        ),
      ],
    ),
  );
}
