/// DTOs for `GET /api/v1/membership/paywall`.
///
/// The backend owns prices, localized titles and benefits through the CMS,
/// so the client must never hardcode plan amounts. Parsing is deliberately
/// lenient: a missing/renamed field degrades to an empty value instead of
/// throwing and leaving the whole page unusable.
library;

class PaywallMembership {
  const PaywallMembership({
    this.tier = 'free',
    this.premium = false,
    this.status = '',
    this.planKey = '',
    this.expiresAt = '',
  });

  factory PaywallMembership.fromJson(Map<String, dynamic> json) {
    return PaywallMembership(
      tier: _text(json['tier'], 'free'),
      premium: _bool(json['premium']) || _bool(json['isPremium']),
      status: _text(json['status']),
      planKey: _text(json['planKey']),
      expiresAt: _text(json['expiresAt']),
    );
  }

  final String tier;
  final bool premium;
  final String status;
  final String planKey;
  final String expiresAt;

  bool get isPremium => premium || tier.toLowerCase() == 'premium';
}

class PaywallBenefit {
  const PaywallBenefit({
    this.key = '',
    this.tier = '',
    this.title = '',
    this.description = '',
    this.icon = '',
    this.sortOrder = 0,
  });

  factory PaywallBenefit.fromJson(Map<String, dynamic> json) {
    return PaywallBenefit(
      key: _text(json['key']),
      tier: _text(json['tier']),
      title: _text(json['title']),
      description: _text(json['description']),
      icon: _text(json['icon']),
      sortOrder: _int(json['sortOrder']),
    );
  }

  final String key;
  final String tier;
  final String title;
  final String description;
  final String icon;
  final int sortOrder;
}

class PaywallPlan {
  const PaywallPlan({
    this.key = '',
    this.tier = '',
    this.billingPeriod = '',
    this.billingIntervalCount = 1,
    this.title = '',
    this.subtitle = '',
    this.currency = 'BRL',
    this.priceAmount = 0,
    this.introPriceAmount,
    this.introPeriods,
    this.originalPriceAmount,
    this.discountLabel,
    this.trialDays = 0,
    this.isRecommended = false,
    this.sortOrder = 0,
  });

  factory PaywallPlan.fromJson(Map<String, dynamic> json) {
    return PaywallPlan(
      key: _text(json['key']),
      tier: _text(json['tier']),
      billingPeriod: _text(json['billingPeriod']),
      billingIntervalCount: _int(json['billingIntervalCount'], 1),
      title: _text(json['title']),
      subtitle: _text(json['subtitle']),
      currency: _text(json['currency'], 'BRL'),
      priceAmount: _double(json['priceAmount']),
      introPriceAmount: _nullableDouble(json['introPriceAmount']),
      introPeriods: _nullableInt(json['introPeriods']),
      originalPriceAmount: _nullableDouble(json['originalPriceAmount']),
      discountLabel: json['discountLabel'] is String
          ? json['discountLabel'] as String
          : null,
      trialDays: _int(json['trialDays']),
      isRecommended: _bool(json['isRecommended']),
      sortOrder: _int(json['sortOrder']),
    );
  }

  final String key;
  final String tier;
  final String billingPeriod;
  final int billingIntervalCount;
  final String title;
  final String subtitle;
  final String currency;
  final double priceAmount;
  final double? introPriceAmount;
  final int? introPeriods;
  final double? originalPriceAmount;
  final String? discountLabel;
  final int trialDays;
  final bool isRecommended;
  final int sortOrder;
}

class PaywallData {
  const PaywallData({
    this.membership = const PaywallMembership(),
    this.freeBenefits = const <PaywallBenefit>[],
    this.premiumBenefits = const <PaywallBenefit>[],
    this.plans = const <PaywallPlan>[],
  });

  factory PaywallData.fromJson(Map<String, dynamic> json) {
    return PaywallData(
      membership: PaywallMembership.fromJson(_map(json['membership'])),
      freeBenefits: _list(json['freeBenefits'], PaywallBenefit.fromJson),
      premiumBenefits: _list(json['premiumBenefits'], PaywallBenefit.fromJson),
      plans: _list(json['plans'], PaywallPlan.fromJson),
    );
  }

  final PaywallMembership membership;
  final List<PaywallBenefit> freeBenefits;
  final List<PaywallBenefit> premiumBenefits;
  final List<PaywallPlan> plans;

  /// Only paid plans with a usable price are worth a purchase card.
  List<PaywallPlan> get purchasablePlans =>
      plans
          .where(
            (plan) => plan.priceAmount > 0 && plan.tier.toLowerCase() != 'free',
          )
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

List<T> _list<T>(dynamic value, T Function(Map<String, dynamic> json) parse) {
  if (value is! List) return <T>[];
  final items = <T>[];
  for (final entry in value) {
    if (entry is Map) items.add(parse(entry.cast<String, dynamic>()));
  }
  return items;
}

String _text(dynamic value, [String fallback = '']) =>
    value is String ? value : fallback;

bool _bool(dynamic value) => value == true || value == 1 || value == 'true';

int _int(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}

double _double(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? fallback;
}

double? _nullableDouble(dynamic value) =>
    value is num ? value.toDouble() : null;

int? _nullableInt(dynamic value) => value is int ? value : null;
