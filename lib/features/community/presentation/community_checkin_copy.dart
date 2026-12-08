import 'package:flutter/widgets.dart';

/// Check-in 面板与卡片的 pt/en/zh 文案。放在模块内而不是 generated l10n，
/// 避免为了一个新面板重生成整套本地化文件。
class CommunityCheckinCopy {
  const CommunityCheckinCopy(this.locale);

  final Locale locale;

  static CommunityCheckinCopy of(BuildContext context) => CommunityCheckinCopy(
    Localizations.maybeLocaleOf(context) ?? const Locale('pt', 'BR'),
  );

  static const Map<String, Map<String, String>> _strings = {
    'title': {
      'pt': 'Check-in de hoje',
      'en': 'Today\'s check-in',
      'zh': '今日打卡',
    },
    'subtitle': {
      'pt':
          'Escolha os dados de hoje que quer compartilhar: sono, recuperação, passos e treinos registrados. Enviar a mensagem não marca desafios como concluídos.',
      'en':
          'Choose today’s sleep, recovery, steps and saved workout data to share. Sending the message does not complete a challenge.',
      'zh': '选择要分享的今日睡眠、恢复、步数和已保存训练数据。发送卡片不会自动完成挑战。',
    },
    'section': {
      'pt': 'Mostrar ao time',
      'en': 'Share with the group',
      'zh': '分享给小组',
    },
    'phraseTitle': {'pt': 'Uma frase', 'en': 'One line', 'zh': '一句话'},
    'phraseHint': {
      'pt': 'Como foi o seu dia?',
      'en': 'How was your day?',
      'zh': '今天过得怎么样？',
    },
    'privacy': {
      'pt': 'Os dados selecionados serão enviados a esta conversa do grupo.',
      'en': 'The selected data will be sent to this group conversation.',
      'zh': '只发送到这里的小组对话，不会出现在主屏。',
    },
    'send': {'pt': 'Enviar', 'en': 'Send', 'zh': '发送'},
    'noData': {
      'pt': 'Sem leitura hoje',
      'en': 'No reading today',
      'zh': '今日无读数',
    },
    'needSelection': {
      'pt': 'Escolha ao menos um dado.',
      'en': 'Select at least one metric.',
      'zh': '请至少选择一项数据。',
    },
    'cardTitle': {
      'pt': 'Check-in de hoje',
      'en': 'Today\'s check-in',
      'zh': '今日打卡',
    },
  };

  String t(String key) {
    final lang = locale.languageCode == 'en'
        ? 'en'
        : locale.languageCode == 'zh'
        ? 'zh'
        : 'pt';
    return _strings[key]?[lang] ?? _strings[key]?['pt'] ?? key;
  }
}
