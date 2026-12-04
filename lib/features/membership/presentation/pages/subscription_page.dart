import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../design_system/design_system.dart';
import '../../../auth/presentation/auth_privacy_page.dart';
import '../../application/subscription_controller.dart';
import '../../data/membership_repository.dart';
import '../../data/models/paywall.dart';
import '../../data/purchases_gateway.dart';
import '../../data/subscription_service.dart';
import '../subscription_copy.dart';

/// BYND Premium 订阅 —— 客户合同要求的**三层付费墙**：
/// `宣传页 → 功能详情 → 套餐选择`。
///
/// 价格、名称与权益全部来自 `GET /membership/paywall`（CMS），购买走
/// RevenueCat / StoreKit / Play Billing，最终权益以后端判定为准。
/// 本页不编造倒计时、限时价或尚未接入的本地支付渠道。
class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key, this.repository, this.service});

  final MembershipRepository? repository;
  final SubscriptionService? service;

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage>
    with WidgetsBindingObserver {
  late final SubscriptionController _controller;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final service =
        widget.service ??
        (widget.repository == null
            ? SubscriptionService.instance
            : SubscriptionService(
                config: AppConfig.current,
                repository: widget.repository ?? MembershipRuntime.create(),
              ));
    _controller = SubscriptionController(service: service);
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_controller.busy) {
      unawaited(_controller.load());
    }
  }

  void _next() => setState(() => _step = (_step + 1).clamp(0, 2));

  void _previous() {
    if (_step > 0) {
      setState(() => _step--);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = SubscriptionCopy.of(context);
    final titles = <String>[
      copy.t('stepIntro'),
      copy.t('stepDetails'),
      copy.t('stepPlans'),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppPageHeader(
                  height: 48,
                  title: Text(
                    titles[_step],
                    style: const TextStyle(
                      fontFamily: AppFontFamilies.geist,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  leading: IconButton(
                    key: const ValueKey('subscription-back'),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: _previous,
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      size: 19,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                _StepIndicator(step: _step),
                const SizedBox(height: 26),
                switch (_controller.state) {
                  SubscriptionViewState.loading => _Loading(copy: copy),
                  SubscriptionViewState.error => _Error(
                    copy: copy,
                    onRetry: () => unawaited(_controller.load()),
                  ),
                  SubscriptionViewState.ready => switch (_step) {
                    0 => _IntroStep(
                      copy: copy,
                      onNext: _next,
                      onRestore: () =>
                          _handleOutcome(_controller.restorePurchases()),
                    ),
                    1 => _DetailsStep(
                      copy: copy,
                      controller: _controller,
                      onNext: _next,
                    ),
                    _ => _PlansStep(
                      copy: copy,
                      controller: _controller,
                      onBuy: () => _handleOutcome(_controller.buySelected()),
                      onRestore: () =>
                          _handleOutcome(_controller.restorePurchases()),
                      onManage: _openManagement,
                    ),
                  },
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleOutcome(Future<PurchaseOutcome> pending) async {
    final outcome = await pending;
    if (!mounted) return;
    final copy = SubscriptionCopy.of(context);
    final message = outcome.cancelled
        ? copy.t('purchaseCancelled')
        : outcome.success
        ? copy.t('purchaseSuccess')
        : outcome.pending
        ? copy.t('purchasePending')
        : outcome.message == 'No previous purchases found.'
        ? copy.t('restoreEmpty')
        : copy.t('purchaseFailed');
    AppNotice.show(
      context,
      kind: outcome.success
          ? AppNoticeKind.success
          : outcome.cancelled || outcome.pending
          ? AppNoticeKind.info
          : AppNoticeKind.error,
      message: message,
    );
  }

  Future<void> _openManagement() async {
    final url = _controller.entitlement.managementUrl;
    final copy = SubscriptionCopy.of(context);
    if (url == null || url.isEmpty) {
      AppNotice.show(
        context,
        kind: AppNoticeKind.info,
        message: copy.t('manageNote'),
      );
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      AppNotice.show(
        context,
        kind: AppNoticeKind.info,
        message: copy.t('manageNote'),
      );
    }
  }
}

/// 三层的可见进度，不写「1/3 限时」之类的营销文案。
class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      children: [
        for (var index = 0; index < 3; index++) ...[
          if (index > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              key: ValueKey('subscription-step-$index'),
              height: 3,
              decoration: BoxDecoration(
                color: index <= step ? AppColors.sage : AppColors.glassBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// 第 1 层：宣传页。只讲价值，不出现价格与倒计时。
class _IntroStep extends StatelessWidget {
  const _IntroStep({
    required this.copy,
    required this.onNext,
    required this.onRestore,
  });

  final SubscriptionCopy copy;
  final VoidCallback onNext;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        copy.t('heroEyebrow'),
        style: const TextStyle(
          fontFamily: AppFontFamilies.geist,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.2,
          color: AppColors.sage,
        ),
      ),
      const SizedBox(height: 14),
      Text(
        copy.t('heroTitle'),
        style: const TextStyle(
          fontFamily: AppFontFamilies.urbanist,
          fontSize: 32,
          fontWeight: FontWeight.w300,
          height: 1.2,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 14),
      Text(
        copy.t('heroBody'),
        style: const TextStyle(
          fontSize: 15,
          height: 1.55,
          color: AppColors.textSecondary,
        ),
      ),
      const SizedBox(height: 26),
      for (final key in const ['introBullet1', 'introBullet2', 'introBullet3'])
        _Bullet(text: copy.t(key)),
      const SizedBox(height: 30),
      AppButton(
        key: const ValueKey('subscription-intro-next'),
        label: copy.t('introCta'),
        expanded: true,
        onPressed: onNext,
      ),
      const SizedBox(height: 8),
      Center(
        child: TextButton(
          onPressed: onRestore,
          child: Text(
            copy.t('alreadySubscribed'),
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ),
    ],
  );
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_rounded, size: 16, color: AppColors.sage),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.4,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );
}

/// 第 2 层：功能详情。免费边界 + 全部 Premium 权益 + 订阅/支付说明。
class _DetailsStep extends StatelessWidget {
  const _DetailsStep({
    required this.copy,
    required this.controller,
    required this.onNext,
  });

  final SubscriptionCopy copy;
  final SubscriptionController controller;
  final VoidCallback onNext;

  String? get _renewal {
    final expires = controller.entitlement.expiresAt;
    if (expires != null) return _date(expires);
    final raw = controller.paywall?.membership.expiresAt ?? '';
    if (raw.isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    return parsed == null ? raw : _date(parsed);
  }

  static String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';

  @override
  Widget build(BuildContext context) {
    final paywall = controller.paywall;
    final benefits = paywall?.premiumBenefits ?? const <PaywallBenefit>[];
    final freeBenefits = paywall?.freeBenefits ?? const <PaywallBenefit>[];
    final renewal = _renewal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.t('pageSubtitle'),
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 28),
        _Kicker(copy.t('benefitsTitle')),
        const SizedBox(height: 14),
        for (final benefit in benefits) _BenefitRow(benefit: benefit),
        if (benefits.isEmpty)
          Text(
            copy.t('errorTitle'),
            style: const TextStyle(fontSize: 13, color: AppColors.textDim),
          ),
        const SizedBox(height: 28),
        _Kicker(copy.t('freeTitle')),
        const SizedBox(height: 12),
        Text(
          copy.t('freeNote'),
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.55,
            color: AppColors.textSecondary,
          ),
        ),
        if (freeBenefits.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final benefit in freeBenefits)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _BenefitRow(benefit: benefit),
            ),
        ],
        const SizedBox(height: 28),
        _Kicker(copy.t('howTitle')),
        const SizedBox(height: 12),
        _NoteBlock(
          lines: <String>[
            copy.t('renewalNote'),
            if (renewal != null) copy.t('renewsOn', {'date': renewal}),
            copy.t('manageNote'),
          ],
        ),
        const SizedBox(height: 18),
        _Kicker(copy.t('paymentTitle')),
        const SizedBox(height: 12),
        _NoteBlock(lines: <String>[copy.t('paymentNote'), copy.t('noUrgency')]),
        const SizedBox(height: 30),
        AppButton(
          key: const ValueKey('subscription-details-next'),
          label: copy.t('detailsCta'),
          expanded: true,
          onPressed: onNext,
        ),
      ],
    );
  }
}

class _Kicker extends StatelessWidget {
  const _Kicker(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontFamily: AppFontFamilies.geist,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.1,
      color: AppColors.textDim,
    ),
  );
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.benefit});

  final PaywallBenefit benefit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_rounded, size: 16, color: AppColors.sage),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                benefit.title,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: AppColors.textPrimary,
                ),
              ),
              if (benefit.description.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  benefit.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textDim,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _NoteBlock extends StatelessWidget {
  const _NoteBlock({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.glassBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Text(
            lines[i],
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    ),
  );
}

/// 第 3 层：套餐选择。价格全部来自 CMS，购买能力由商店 product 决定。
class _PlansStep extends StatelessWidget {
  const _PlansStep({
    required this.copy,
    required this.controller,
    required this.onBuy,
    required this.onRestore,
    required this.onManage,
  });

  final SubscriptionCopy copy;
  final SubscriptionController controller;
  final VoidCallback onBuy;
  final VoidCallback onRestore;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    if (controller.premium) {
      return _ActiveCard(
        copy: copy,
        planName: controller.planKey ?? copy.t('planFallback'),
        onManage: onManage,
        onRestore: onRestore,
        busy: controller.busy,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.t('plansTitle'),
          style: const TextStyle(
            fontFamily: AppFontFamilies.geist,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.1,
            color: AppColors.textDim,
          ),
        ),
        const SizedBox(height: 14),
        for (var index = 0; index < controller.plans.length; index++) ...[
          _PlanCard(
            copy: copy,
            plan: controller.plans[index],
            storePrice: controller.priceFor(controller.plans[index]),
            selected: index == controller.selectedIndex,
            enabled: !controller.busy,
            onTap: () => controller.select(index),
          ),
          const SizedBox(height: 10),
        ],
        if (controller.purchasePending)
          Text(copy.t('purchasePending'))
        else if (!controller.canPurchase)
          _Unavailable(
            copy: copy,
            bodyKey: !controller.service.hasAccount
                ? 'notSignedIn'
                : controller.service.isAvailable
                ? 'storePlanUnavailable'
                : 'unavailableBody',
            onRetry: controller.busy
                ? null
                : () => unawaited(controller.load()),
          ),
        const SizedBox(height: 18),
        AppButton(
          label: copy.t('buy'),
          loading: controller.busy,
          expanded: true,
          onPressed: controller.canPurchase && controller.plans.isNotEmpty
              ? onBuy
              : null,
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: controller.service.isAvailable && !controller.busy
                ? onRestore
                : null,
            child: Text(
              copy.t('restore'),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          copy.t('terms'),
          style: const TextStyle(
            fontSize: 11.5,
            height: 1.5,
            color: AppColors.textDim,
          ),
        ),
        Wrap(
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AuthPrivacyPage(),
                ),
              ),
              child: Text(copy.t('privacy')),
            ),
            TextButton(
              onPressed: () async {
                final opened = await launchUrl(
                  Uri.parse(
                    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
                  ),
                  mode: LaunchMode.externalApplication,
                );
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(copy.t('linkUnavailable'))),
                  );
                }
              },
              child: Text(copy.t('termsOfUse')),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          copy.t('paymentNote'),
          style: const TextStyle(
            fontSize: 11.5,
            height: 1.5,
            color: AppColors.textDim,
          ),
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.copy});
  final SubscriptionCopy copy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 70),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(height: 14),
          Text(
            copy.t('loading'),
            style: const TextStyle(fontSize: 13, color: AppColors.textDim),
          ),
        ],
      ),
    ),
  );
}

class _Error extends StatelessWidget {
  const _Error({required this.copy, required this.onRetry});
  final SubscriptionCopy copy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.t('errorTitle'),
          style: const TextStyle(fontSize: 17, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 18),
        AppButton(label: copy.t('retry'), onPressed: onRetry),
      ],
    ),
  );
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({
    required this.copy,
    required this.planName,
    required this.onManage,
    required this.onRestore,
    required this.busy,
  });

  final SubscriptionCopy copy;
  final String planName;
  final VoidCallback onManage;
  final VoidCallback onRestore;
  final bool busy;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.glassBorderStrong),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.t('activeTitle'),
          style: const TextStyle(
            fontFamily: AppFontFamilies.urbanist,
            fontSize: 22,
            fontWeight: FontWeight.w400,
            color: AppColors.sage,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          copy.t('activeBody'),
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${copy.t('currentPlan')}: $planName',
          style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        Text(
          copy.t('renewalNote'),
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.textDim,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: copy.t('manage'),
                variant: AppButtonVariant.secondary,
                onPressed: busy ? null : onManage,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: copy.t('restore'),
                variant: AppButtonVariant.ghost,
                onPressed: busy ? null : onRestore,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.copy,
    required this.plan,
    required this.storePrice,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final SubscriptionCopy copy;
  final PaywallPlan plan;
  final String? storePrice;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  String get _price {
    return storePrice ?? '—';
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: enabled ? onTap : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.sage : AppColors.glassBorder,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? AppColors.sage : AppColors.textDim,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        plan.title.isEmpty
                            ? copy.t('planFallback')
                            : plan.title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (plan.isRecommended)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.sage.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            copy.t('recommended'),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.sage,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    plan.subtitle.isEmpty
                        ? copy.period(plan.billingPeriod)
                        : plan.subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textDim,
                    ),
                  ),
                  if (plan.trialDays > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      copy.t('trialDays', {'days': '${plan.trialDays}'}),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.sage,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _price,
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.urbanist,
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  copy.period(plan.billingPeriod),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textDim,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({
    required this.copy,
    this.onRetry,
    this.bodyKey = 'unavailableBody',
  });
  final SubscriptionCopy copy;
  final VoidCallback? onRetry;
  final String bodyKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.t('unavailableTitle'),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          copy.t(bodyKey),
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.textDim,
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(copy.t('retry'))),
      ],
    ),
  );
}
