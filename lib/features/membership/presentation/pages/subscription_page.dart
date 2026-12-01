import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../design_system/design_system.dart';
import '../../application/subscription_controller.dart';
import '../../data/membership_repository.dart';
import '../../data/models/paywall.dart';
import '../../data/purchases_gateway.dart';
import '../../data/subscription_service.dart';
import '../subscription_copy.dart';

/// BYND Premium subscription page.
///
/// Prices, names and benefits come from `GET /membership/paywall` (CMS), the
/// purchase sheet from RevenueCat / StoreKit / Play Billing, and the final
/// entitlement from the backend. The page is self-contained: it builds its own
/// repository/service by default, but tests can inject both.
class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key, this.repository, this.service});

  final MembershipRepository? repository;
  final SubscriptionService? service;

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  late final SubscriptionController _controller;

  @override
  void initState() {
    super.initState();
    final service =
        widget.service ??
        SubscriptionService(
          config: AppConfig.current,
          repository: widget.repository ?? MembershipRuntime.create(),
        );
    _controller = SubscriptionController(service: service);
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = SubscriptionCopy.of(context);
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
                    copy.t('entryTitle'),
                    style: const TextStyle(
                      fontFamily: AppFontFamilies.geist,
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  leading: IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      size: 19,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  copy.t('pageTitle'),
                  style: const TextStyle(
                    fontFamily: AppFontFamilies.urbanist,
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                    height: 1.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  copy.t('pageSubtitle'),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 28),
                switch (_controller.state) {
                  SubscriptionViewState.loading => _Loading(copy: copy),
                  SubscriptionViewState.error => _Error(
                    copy: copy,
                    onRetry: () => unawaited(_controller.load()),
                  ),
                  SubscriptionViewState.ready => _Content(
                    copy: copy,
                    controller: _controller,
                    onBuy: () => _handleOutcome(_controller.buySelected()),
                    onRestore: () =>
                        _handleOutcome(_controller.restorePurchases()),
                    onManage: _openManagement,
                  ),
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
        : outcome.message == 'No previous purchases found.'
        ? copy.t('restoreEmpty')
        : copy.t('purchaseFailed');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openManagement() async {
    final url = _controller.entitlement.managementUrl;
    final copy = SubscriptionCopy.of(context);
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(copy.t('terms'))));
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(copy.t('terms'))));
    }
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

class _Content extends StatelessWidget {
  const _Content({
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
    final paywall = controller.paywall;
    final benefits = paywall?.premiumBenefits ?? const <PaywallBenefit>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.premium) ...[
          _ActiveCard(
            copy: copy,
            planName: controller.planKey ?? copy.t('planFallback'),
            onManage: onManage,
            onRestore: onRestore,
            busy: controller.busy,
          ),
          const SizedBox(height: 30),
        ],
        if (benefits.isNotEmpty) ...[
          Text(
            copy.t('benefitsTitle'),
            style: const TextStyle(
              fontFamily: AppFontFamilies.geist,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.1,
              color: AppColors.textDim,
            ),
          ),
          const SizedBox(height: 14),
          for (final benefit in benefits.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: AppColors.sage,
                    ),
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
            ),
          const SizedBox(height: 24),
        ],
        if (!controller.premium) ...[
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
              selected: index == controller.selectedIndex,
              enabled: controller.canPurchase && !controller.busy,
              onTap: () => controller.select(index),
            ),
            const SizedBox(height: 10),
          ],
          if (!controller.canPurchase) _Unavailable(copy: copy),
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
              onPressed: controller.canPurchase && !controller.busy
                  ? onRestore
                  : null,
              child: Text(
                copy.t('restore'),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          copy.t('terms'),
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
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final SubscriptionCopy copy;
  final PaywallPlan plan;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  String get _price {
    final currency = plan.currency.toUpperCase();
    final symbol = switch (currency) {
      'BRL' => r'R$',
      'USD' => r'US$',
      _ => '$currency ',
    };
    return '$symbol ${plan.priceAmount.toStringAsFixed(2)}';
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
                if (plan.discountLabel != null &&
                    plan.discountLabel!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    plan.discountLabel!,
                    style: const TextStyle(fontSize: 11, color: AppColors.sage),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.copy});
  final SubscriptionCopy copy;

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
          copy.t('unavailableBody'),
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.textDim,
          ),
        ),
      ],
    ),
  );
}
