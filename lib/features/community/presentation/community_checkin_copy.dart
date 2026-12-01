import 'package:flutter/widgets.dart';

/// Check-in 面板与卡片的 pt/en/zh 文案。放在模块内而不是 generated l10n，
/// 避免为了一个新面板重生成整套本地化文件。
class CommunityCheckinCopy {
  const CommunityCheckinCopy(this.locale);

  final Locale locale;

  static CommunityCheckinCopy of(BuildContext context) =>
      CommunityCheckinCopy(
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
          'Os números vêm da pulseira e o desafio é confirmado sozinho. '
          'Aqui você só escolhe o que mostrar.',
      'en':
          'Numbers come from the band and the challenge is confirmed '
          'automatically. Here you only choose what to show.',
      'zh':
          '数值来自手环，挑战会自动确认。这里你只需选择要展示的内容。',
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
      'pt': 'Vai só para a conversa da Família, nunca para a tela principal.',
      'en': 'It goes only to the Family conversation, never to the home screen.',
      'zh': '只发送到这里的小组对话，不会出现在主屏。',
    },
    'send': {'pt': 'Enviar', 'en': 'Send', 'zh': '发送'},
    'noData': {'pt': 'Sem leitura hoje', 'en': 'No reading today', 'zh': '今日无读数'},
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
