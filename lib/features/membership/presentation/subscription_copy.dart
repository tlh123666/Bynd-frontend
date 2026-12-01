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
    'pt': 'Compra concluída, aguardando confirmação.',
    'en': 'Purchase complete, waiting for confirmation.',
    'zh': '购买完成，等待确认。',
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
};
