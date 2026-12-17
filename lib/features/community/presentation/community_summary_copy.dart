import 'package:flutter/widgets.dart';

/// 小组摘要 / 按指标授权面板的 pt/en/zh 文案。
///
/// 与 `CommunityCheckinCopy` / `SubscriptionCopy` 一致，放在模块内而不是
/// generated l10n：新增面板不应触发整套 `app_localizations*.dart` 重生成。
/// 这些文案同时承载对客户的口径：**无排名、无记分板、不编造聚合读数**。
class CommunitySummaryCopy {
  const CommunitySummaryCopy(this.locale);

  final Locale locale;

  static CommunitySummaryCopy of(BuildContext context) => CommunitySummaryCopy(
    Localizations.maybeLocaleOf(context) ?? const Locale('pt', 'BR'),
  );

  static const pt = CommunitySummaryCopy(Locale('pt', 'BR'));
  static const en = CommunitySummaryCopy(Locale('en'));
  static const zh = CommunitySummaryCopy(Locale('zh'));

  String t(
    String key, [
    Map<String, String> params = const <String, String>{},
  ]) {
    final lang = locale.languageCode == 'en'
        ? 'en'
        : locale.languageCode == 'zh'
        ? 'zh'
        : 'pt';
    var text = _strings[key]?[lang] ?? _strings[key]?['pt'] ?? key;
    for (final entry in params.entries) {
      text = text.replaceAll('{${entry.key}}', entry.value);
    }
    return text;
  }

  static const Map<String, Map<String, String>> _strings = {
    'summaryTitle': {
      'pt': 'Resumo do time',
      'en': 'Group summary',
      'zh': '小组摘要',
    },
    'summaryIntro': {
      'pt':
          'Sem ranking e sem placar. Só o progresso coletivo e o que cada pessoa escolheu compartilhar.',
      'en':
          'No ranking and no scoreboard. Only collective progress and what each person chose to share.',
      'zh': '没有排名，也没有记分板。只展示集体进度，以及每位成员主动选择分享的内容。',
    },
    'noRanking': {
      'pt': 'Sem ranking · sem placar · sem comparação entre pessoas',
      'en': 'No ranking · no scoreboard · no person-to-person comparison',
      'zh': '无排名 · 无记分板 · 不做成员之间的比较',
    },
    'collectiveTitle': {
      'pt': 'Progresso coletivo',
      'en': 'Collective progress',
      'zh': '集体进度',
    },
    'collectiveEmpty': {
      'pt': 'Nenhum objetivo coletivo ainda.',
      'en': 'No collective goal yet.',
      'zh': '目前还没有集体目标。',
    },
    'participants': {
      'pt': '{count} participantes',
      'en': '{count} participants',
      'zh': '{count} 人参与',
    },
    'percentDone': {
      'pt': '{percent}% concluído',
      'en': '{percent}% complete',
      'zh': '已完成 {percent}%',
    },
    'teamProgressShort': {
      'pt': '{percent}% coletivo',
      'en': '{percent}% collective',
      'zh': '集体进度 {percent}%',
    },
    'personalTitle': {
      'pt': 'Suas leituras neste time',
      'en': 'Your own insights in this group',
      'zh': '你在这个小组里的个人洞察',
    },
    'personalNote': {
      'pt':
          'Estas são as suas próprias leituras no contexto do time. Nenhuma leitura individual de outra pessoa é exibida aqui.',
      'en':
          'These are your own insights in the group context. No other member\'s individual reading is shown here.',
      'zh': '这里是你在小组场景下的个人洞察，不会显示其他成员的个人读数。',
    },
    'personalEmpty': {
      'pt': 'Ainda não há leituras suas neste time.',
      'en': 'You have no insights in this group yet.',
      'zh': '你在这个小组里还没有洞察记录。',
    },
    'howTitle': {
      'pt': 'Como o resumo é gerado',
      'en': 'How the summary is generated',
      'zh': '摘要如何生成',
    },
    'howSource': {
      'pt':
          'Dados: progresso coletivo dos objetivos do time e as suas leituras autorizadas.',
      'en': 'Data: collective goal progress and your own authorized insights.',
      'zh': '数据：小组目标的集体进度，以及你自己已授权的洞察。',
    },
    'howFrequency': {
      'pt': 'Frequência: atualizado a cada abertura, sem previsões inventadas.',
      'en': 'Frequency: refreshed on every open, with no invented forecasts.',
      'zh': '频率：每次打开时刷新，不编造预测。',
    },
    'howVisibility': {
      'pt':
          'Visibilidade: nenhum número individual aparece para o time sem a sua autorização por métrica.',
      'en':
          'Visibility: no individual number is shown to the group without your per-metric consent.',
      'zh': '可见性：未经你按指标授权，任何个人数值都不会展示给小组。',
    },
    'exampleTitle': {
      'pt': 'Um exemplo com dados reais',
      'en': 'An example with real data',
      'zh': '一个基于真实数据的例子',
    },
    'exampleEmpty': {
      'pt':
          'Ainda não há dados suficientes para mostrar um exemplo. Nada é simulado.',
      'en':
          'There is not enough data for an example yet. Nothing is simulated.',
      'zh': '数据还不足以展示示例，不会用模拟数字填充。',
    },
    'exampleBody': {
      'pt':
          'Em "{title}", {count} pessoas participam e o progresso coletivo é de {percent}%.',
      'en':
          'In "{title}", {count} people take part and collective progress is {percent}%.',
      'zh': '在「{title}」中，有 {count} 人参与，集体进度为 {percent}%。',
    },
    'openSummary': {
      'pt': 'Abrir resumo do time',
      'en': 'Open group summary',
      'zh': '打开小组摘要',
    },
    'chooseGroup': {
      'pt': 'Escolha um time',
      'en': 'Choose a group',
      'zh': '选择小组',
    },
    'noGroups': {
      'pt': 'Entre em um time para ver o resumo.',
      'en': 'Join a group to see its summary.',
      'zh': '加入小组后才能查看摘要。',
    },
    'consentTitle': {
      'pt': 'O que o time vê',
      'en': 'What the group sees',
      'zh': '小组能看到什么',
    },
    'consentIntro': {
      'pt':
          'Escolha, métrica por métrica, o que você autoriza. Você pode desligar tudo a qualquer momento.',
      'en':
          'Choose, metric by metric, what you authorize. You can turn everything off at any time.',
      'zh': '按指标逐项选择你授权的内容，随时可以全部关闭。',
    },
    'atlasSharing': {
      'pt':
          'O Atlas pode usar os dados selecionados dos últimos 7 dias em respostas a membros Premium deste grupo. Desativar impede novas consultas, sem apagar mensagens ou resultados já compartilhados.',
      'en':
          'Atlas may use the selected data from the last 7 days in answers to Premium members of this group. Turning sharing off stops new queries without deleting shared posts or results.',
      'zh': '本群会员向 Atlas 提问时，回答可包含你已授权的近 7 天数据。关闭后停止新的查询，已分享的消息和活动成绩不受影响。',
    },
    'atlasSaved': {
      'pt': 'Preferências salvas para este grupo',
      'en': 'Settings saved for this group',
      'zh': '已保存本群授权',
    },
    'atlasRetry': {
      'pt': 'Falha ao sincronizar. Tentar novamente',
      'en': 'Sync failed. Retry',
      'zh': '同步失败，点击重试',
    },
    'consentNote': {
      'pt':
          'Hoje o servidor não compartilha nenhuma leitura individual com o time: só o progresso coletivo aparece no resumo. Estas preferências ficam guardadas neste aparelho e serão aplicadas quando o resumo por métrica estiver disponível no servidor.',
      'en':
          'Today the server does not share any individual reading with the group: the summary only shows collective progress. These preferences are stored on this device and will apply once per-metric summaries are available on the server.',
      'zh': '目前服务端不会把任何个人读数分享给小组，摘要里只有集体进度。这些偏好保存在本机，等服务端支持按指标摘要后才会生效。',
    },
    'metricSleep': {'pt': 'Sono', 'en': 'Sleep', 'zh': '睡眠'},
    'metricRecovery': {'pt': 'Recuperação', 'en': 'Recovery', 'zh': '恢复'},
    'metricSteps': {'pt': 'Passos', 'en': 'Steps', 'zh': '步数'},
    'metricWorkout': {'pt': 'Treino', 'en': 'Workout', 'zh': '运动'},
    'consentSave': {
      'pt': 'Salvar preferências',
      'en': 'Save preferences',
      'zh': '保存偏好',
    },
    'consentSaved': {
      'pt': 'Preferências salvas neste aparelho',
      'en': 'Preferences saved on this device',
      'zh': '偏好已保存在本机',
    },
    'consentAllOff': {
      'pt': 'Nenhuma métrica autorizada',
      'en': 'No metric authorized',
      'zh': '未授权任何指标',
    },
    'consentOn': {'pt': 'Autorizado', 'en': 'Shared', 'zh': '已授权'},
    'consentOff': {'pt': 'Não compartilhado', 'en': 'Not shared', 'zh': '未分享'},
    'retry': {'pt': 'Tentar novamente', 'en': 'Try again', 'zh': '重试'},
    'loadError': {
      'pt': 'Não foi possível carregar o resumo.',
      'en': 'Could not load the summary.',
      'zh': '无法加载摘要。',
    },
  };
}
