import 'package:flutter/widgets.dart';

/// Localized strings for the membership module.
///
/// Mapa already uses this in-file three-locale pattern instead of the generated
/// ARB catalogue: the subscription page is a single surface, and keeping its
/// copy here avoids regenerating `lib/l10n/generated/*` (three very large files)
/// for a screen that is not part of the shared phrase set.
class SubscriptionCopy {
  const SubscriptionCopy._(this._locale);

  final String _locale;

  static SubscriptionCopy of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'pt';
    return SubscriptionCopy._(
      code == 'zh'
          ? 'zh'
          : code == 'en'
          ? 'en'
          : 'pt',
    );
  }

  static const SubscriptionCopy pt = SubscriptionCopy._('pt');
  static const SubscriptionCopy en = SubscriptionCopy._('en');
  static const SubscriptionCopy zh = SubscriptionCopy._('zh');

  String t(
    String key, [
    Map<String, String> params = const <String, String>{},
  ]) {
    var text = _strings[key]?[_locale] ?? _strings[key]?['pt'] ?? key;
    for (final entry in params.entries) {
      text = text.replaceAll('{${entry.key}}', entry.value);
    }
    return text;
  }

  /// Human label for the backend `billingPeriod` value.
  String period(String billingPeriod) {
    final normalized = billingPeriod.toLowerCase();
    if (normalized.contains('year') ||
        normalized.contains('annual') ||
        normalized.contains('anual')) {
      return t('perYear');
    }
    if (normalized.contains('six') ||
        normalized.contains('semi') ||
        normalized.contains('6month') ||
        normalized.contains('6 month') ||
        normalized.contains('semestral')) {
      return t('perSixMonths');
    }
    return t('perMonth');
  }
}

const _strings = <String, Map<String, String>>{
  'privacy': {'pt': 'Privacidade', 'en': 'Privacy', 'zh': '隐私说明'},
  'termsOfUse': {'pt': 'Termos de uso', 'en': 'Terms of Use', 'zh': '使用条款'},
  'linkUnavailable': {
    'pt': 'Não foi possível abrir o link. Tente novamente.',
    'en': 'Could not open the link. Please try again.',
    'zh': '无法打开链接，请重试。',
  },
  'pageTitle': {'pt': 'BYND Premium', 'en': 'BYND Premium', 'zh': 'BYND 会员'},
  'pageSubtitle': {
    'pt': 'Mais contexto sobre o seu corpo, todos os dias.',
    'en': 'More context about your body, every day.',
    'zh': '每天更懂你的身体。',
  },
  'entryTitle': {'pt': 'Assinatura', 'en': 'Subscription', 'zh': '订阅'},
  'entrySubtitle': {
    'pt': 'Planos e benefícios',
    'en': 'Plans and benefits',
    'zh': '套餐与权益',
  },
  'benefitsTitle': {
    'pt': 'O que muda com o Premium',
    'en': 'What Premium unlocks',
    'zh': '会员可解锁',
  },
  'plansTitle': {
    'pt': 'Escolha seu plano',
    'en': 'Choose your plan',
    'zh': '选择套餐',
  },
  'recommended': {'pt': 'Mais escolhido', 'en': 'Most popular', 'zh': '最受欢迎'},
  'buy': {'pt': 'Assinar', 'en': 'Subscribe', 'zh': '订阅'},
  'restore': {
    'pt': 'Restaurar compras',
    'en': 'Restore purchases',
    'zh': '恢复购买',
  },
  'manage': {
    'pt': 'Gerenciar na loja',
    'en': 'Manage in the store',
    'zh': '在商店管理',
  },
  'activeTitle': {
    'pt': 'Premium ativo',
    'en': 'Premium is active',
    'zh': '会员已生效',
  },
  'activeBody': {
    'pt': 'Todos os recursos estão liberados nesta conta.',
    'en': 'Every feature is unlocked on this account.',
    'zh': '此账号已解锁全部功能。',
  },
  'currentPlan': {'pt': 'Plano atual', 'en': 'Current plan', 'zh': '当前套餐'},
  'unavailableTitle': {
    'pt': 'Assinaturas indisponíveis',
    'en': 'Subscriptions unavailable',
    'zh': '订阅暂不可用',
  },
  'unavailableBody': {
    'pt':
        'As compras não estão disponíveis neste dispositivo ou a chave da loja não foi configurada.',
    'en':
        'Purchases are not available on this device, or the store key is not configured.',
    'zh': '此设备无法购买，或商店密钥尚未配置。',
  },
  'notSignedIn': {
    'pt': 'Entre na sua conta para assinar.',
    'en': 'Sign in to subscribe.',
    'zh': '登录后才能订阅。',
  },
  'storePlanUnavailable': {
    'pt': 'Não foi possível carregar este plano na loja. Tente novamente.',
    'en': 'This plan could not be loaded from the store. Please try again.',
    'zh': '暂未能从商店加载此套餐，请点击重试。',
  },
  'loading': {
    'pt': 'Carregando planos…',
    'en': 'Loading plans…',
    'zh': '正在加载套餐…',
  },
  'errorTitle': {
    'pt': 'Não foi possível carregar os planos',
    'en': 'Could not load the plans',
    'zh': '无法加载套餐',
  },
  'retry': {'pt': 'Tentar novamente', 'en': 'Try again', 'zh': '重试'},
  'purchaseSuccess': {
    'pt': 'Assinatura ativada',
    'en': 'Subscription activated',
    'zh': '订阅已生效',
  },
  'purchasePending': {
    'pt':
        'Aguardando confirmação da compra. Não é necessário comprar novamente.',
    'en':
        'Waiting for purchase confirmation. You do not need to purchase again.',
    'zh': '正在等待购买确认，无需重复购买。',
  },
  'purchaseCancelled': {
    'pt': 'Compra cancelada',
    'en': 'Purchase cancelled',
    'zh': '已取消购买',
  },
  'purchaseFailed': {
    'pt': 'Não foi possível concluir a compra',
    'en': 'Could not complete the purchase',
    'zh': '无法完成购买',
  },
  'restoreEmpty': {
    'pt': 'Nenhuma compra anterior encontrada',
    'en': 'No previous purchases found',
    'zh': '没有可恢复的购买记录',
  },
  'terms': {
    'pt':
        'A assinatura é renovada automaticamente. Cancele quando quiser nas configurações da loja.',
    'en':
        'Subscriptions renew automatically. Cancel any time in your store settings.',
    'zh': '订阅会自动续期，可随时在商店设置中取消。',
  },
  'trialDays': {
    'pt': '{days} dias grátis',
    'en': '{days} days free',
    'zh': '免费试用 {days} 天',
  },
  'perMonth': {'pt': 'por mês', 'en': 'per month', 'zh': '每月'},
  'perSixMonths': {
    'pt': 'a cada 6 meses',
    'en': 'every 6 months',
    'zh': '每 6 个月',
  },
  'perYear': {'pt': 'por ano', 'en': 'per year', 'zh': '每年'},
  'planFallback': {'pt': 'Premium', 'en': 'Premium', 'zh': '会员'},
  'planUnavailable': {
    'pt': 'Indisponível nesta loja',
    'en': 'Not available in this store',
    'zh': '此商店暂不支持',
  },

  // ---- 三层付费墙（宣传页 → 功能详情 → 套餐选择）----
  // 客户合同要求：免费边界必须写清楚；不得做虚假限时/倒计时营销；
  // Pix / boleto / 12x 目前没有支付渠道，必须如实说明而不是画个按钮。
  'stepIntro': {'pt': 'Assinatura', 'en': 'Subscription', 'zh': '订阅'},
  'stepDetails': {'pt': 'O que muda', 'en': 'What changes', 'zh': '权益详情'},
  'stepPlans': {'pt': 'Planos', 'en': 'Plans', 'zh': '套餐'},
  'heroEyebrow': {'pt': 'BYND PREMIUM', 'en': 'BYND PREMIUM', 'zh': 'BYND 会员'},
  'heroTitle': {
    'pt': 'Entenda o porquê, não só o que aconteceu.',
    'en': 'Understand why, not just what happened.',
    'zh': '不只看到发生了什么，更看懂为什么。',
  },
  'heroBody': {
    'pt':
        'O grátis mostra o que o seu corpo registrou. O Premium cruza esses sinais, explica as relações e sugere o que fazer amanhã.',
    'en':
        'Free shows what your body recorded. Premium connects those signals, explains the relationships and suggests what to do tomorrow.',
    'zh': '免费版展示身体记录到的数据；会员版把这些信号关联起来，解释彼此关系，并给出明天的建议。',
  },
  'introBullet1': {
    'pt': 'Relações entre sono, recuperação e treino',
    'en': 'Relationships between sleep, recovery and training',
    'zh': '睡眠、恢复与训练之间的关联',
  },
  'introBullet2': {
    'pt': 'Explicações com as evidências usadas',
    'en': 'Explanations with the evidence behind them',
    'zh': '附带所用证据的解释',
  },
  'introBullet3': {
    'pt': 'Relatórios de longo prazo e orientações para amanhã',
    'en': 'Long-term reports and guidance for tomorrow',
    'zh': '长期报告与次日建议',
  },
  'introCta': {
    'pt': 'Ver o que muda',
    'en': 'See what changes',
    'zh': '查看权益详情',
  },
  'alreadySubscribed': {
    'pt': 'Já sou assinante · restaurar compras',
    'en': 'I already subscribed · restore purchases',
    'zh': '我已订阅 · 恢复购买',
  },
  'freeTitle': {
    'pt': 'O que continua grátis',
    'en': 'What stays free',
    'zh': '保持免费的部分',
  },
  'freeNote': {
    'pt':
        'Todas as medições da pulseira, o resumo do dia, os gráficos de 7 e 30 dias, o Diário, a Comunidade e os desafios da BYND. Nada do que você já mediu some se você sair do Premium.',
    'en':
        'Every band measurement, the daily summary, 7- and 30-day charts, the Diary, the Community and BYND challenges. Nothing you already measured disappears if you leave Premium.',
    'zh': '手环的全部读数、每日摘要、7 天与 30 天图表、日记、社区和 BYND 挑战都保持免费。退出会员后，已经记录的数据也不会消失。',
  },
  'freeEmpty': {
    'pt': 'Nenhum benefício gratuito foi configurado no CMS ainda.',
    'en': 'No free benefit has been configured in the CMS yet.',
    'zh': 'CMS 尚未配置免费权益。',
  },
  'howTitle': {'pt': 'Como funciona', 'en': 'How it works', 'zh': '订阅说明'},
  'renewalNote': {
    'pt':
        'A assinatura renova automaticamente. Você pode cancelar quando quiser nas configurações da loja.',
    'en':
        'The subscription renews automatically. You can cancel any time in your store settings.',
    'zh': '订阅会自动续期，可随时在商店设置中取消。',
  },
  'renewsOn': {
    'pt': 'Próxima renovação: {date}',
    'en': 'Next renewal: {date}',
    'zh': '下次续期：{date}',
  },
  'manageNote': {
    'pt':
        'Para trocar de plano, cancelar ou consultar a renovação, abra «Gerenciar na loja». O BYND não guarda dados de cartão.',
    'en':
        'To change plan, cancel or check renewal, open "Manage in the store". BYND does not store card details.',
    'zh': '更换套餐、取消订阅或查询续期，请打开「在商店管理」。BYND 不保存银行卡信息。',
  },
  'paymentTitle': {
    'pt': 'Formas de pagamento',
    'en': 'Payment methods',
    'zh': '支付方式',
  },
  'paymentNote': {
    'pt':
        'Nesta versão, a assinatura é cobrada pela App Store ou pelo Google Play. Pix, boleto e parcelamento em 12x ainda não estão disponíveis.',
    'en':
        'In this version, the subscription is billed through the App Store or Google Play. Pix, boleto and 12-installment card payments are not available yet.',
    'zh': '当前版本通过 App Store 或 Google Play 扣款，暂不支持 Pix、boleto 和信用卡 12 期分期。',
  },
  'noUrgency': {
    'pt': 'Sem contagem regressiva e sem preço por tempo limitado.',
    'en': 'No countdown and no limited-time pricing.',
    'zh': '没有倒计时，也没有限时价格。',
  },
  'detailsCta': {'pt': 'Ver planos', 'en': 'See plans', 'zh': '查看套餐'},
};
