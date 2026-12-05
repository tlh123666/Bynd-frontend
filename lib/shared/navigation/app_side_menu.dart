import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../features/device/application/device_scope.dart';
import '../../features/device/presentation/widgets/device_menu_tile.dart';
import '../../l10n/app_localizations_context.dart';

class AppSideMenu extends StatelessWidget {
  const AppSideMenu({
    required this.visible,
    required this.onClose,
    required this.onSettings,
    required this.onOtherSelected,
    required this.onDevice,
    super.key,
  });

  final bool visible;
  final VoidCallback onClose;
  final VoidCallback onSettings;
  final ValueChanged<String> onOtherSelected;
  final VoidCallback onDevice;

  @override
  Widget build(BuildContext context) {
    final animate = AppMotion.enabled(context);
    final strings = context.l10n;
    final devices = DeviceScope.maybeOf(context);
    final insets = MediaQuery.viewPaddingOf(context);
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !visible,
        child: ExcludeFocus(
          excluding: !visible,
          child: ExcludeSemantics(
            excluding: !visible,
            child: BlockSemantics(
              blocking: visible,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Semantics(
                      label: strings.close,
                      button: true,
                      child: GestureDetector(
                        key: const Key('menu-backdrop'),
                        behavior: HitTestBehavior.opaque,
                        onTap: onClose,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: visible ? 1.0 : 0.0),
                          duration: animate ? AppMotion.veil : Duration.zero,
                          curve: Curves.ease,
                          builder: (context, progress, _) {
                            if (progress == 0) return const SizedBox.expand();
                            final blur = AppSideMenuStyle.blurSigma * progress;
                            return ClipRect(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: blur,
                                  sigmaY: blur,
                                ),
                                child: ColoredBox(
                                  color: AppColors.drawerVeil.withValues(
                                    alpha: AppColors.drawerVeil.a * progress,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: AppSideMenuStyle.widthFactor,
                      heightFactor: 1,
                      child: AnimatedSlide(
                        duration: animate ? AppMotion.drawer : Duration.zero,
                        curve: AppMotion.drawerCurve,
                        offset: visible ? Offset.zero : const Offset(-1.02, 0),
                        child: AppFrostedSurface(
                          key: const Key('side-menu-panel'),
                          borderRadius: AppSideMenuStyle.panelRadius,
                          blurSigma: AppSideMenuStyle.blurSigma,
                          saturation: AppSideMenuStyle.saturation,
                          tintColor: AppColors.menuPanel,
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              border: Border(right: AppBorders.glass),
                            ),
                            child: ListView(
                              primary: false,
                              padding: EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                math.max(20.0, insets.top) + 20,
                                AppSpacing.md + AppBorders.hairline,
                                26 + insets.bottom,
                              ),
                              children: [
                                DeviceMenuTile(
                                  device: devices?.device,
                                  loading: devices?.loading ?? false,
                                  onTap: onDevice,
                                ),
                                _GroupTitle(strings.youGroup),
                                _MenuGroup(
                                  children: [
                                    _MenuItem(
                                      strings.diary,
                                      AppSvgAssets.diary,
                                      () => onOtherSelected(strings.diary),
                                    ),
                                    _MenuItem(
                                      strings.activities,
                                      AppSvgAssets.activities,
                                      () => onOtherSelected(strings.activities),
                                    ),
                                    _MenuItem(
                                      strings.community,
                                      AppSvgAssets.menuCommunity,
                                      () => onOtherSelected(strings.community),
                                    ),
                                    _MenuItem(
                                      strings.goals,
                                      AppSvgAssets.goals,
                                      () => onOtherSelected(strings.goals),
                                    ),
                                  ],
                                ),
                                _GroupTitle(strings.appGroup),
                                _MenuGroup(
                                  children: [
                                    _MenuItem(
                                      strings.settings,
                                      AppSvgAssets.settings,
                                      onSettings,
                                    ),
                                    _MenuItem(
                                      strings.help,
                                      AppSvgAssets.help,
                                      () => onOtherSelected(strings.help),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 28),
                                _MenuGroup(
                                  children: [
                                    _MenuItem(
                                      strings.signOut,
                                      AppSvgAssets.menuSignOut,
                                      () => onOtherSelected(strings.signOut),
                                      signOut: true,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.xxs, 28, AppSpacing.xxs, 18),
    child: Text(title.toUpperCase(), style: AppSideMenuStyle.groupTitle),
  );
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppGradientCard(
    color: AppColors.menuCard,
    borderRadius: AppSideMenuStyle.cardRadius,
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        children.first,
        for (final child in children.skip(1))
          Stack(
            children: [
              child,
              const Positioned(
                top: 0,
                left: AppSpacing.md,
                right: AppSpacing.md,
                child: IgnorePointer(
                  child: SizedBox(
                    height: AppBorders.hairline,
                    child: ColoredBox(color: AppColors.glassBorder),
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class _MenuItem extends StatelessWidget {
  const _MenuItem(
    this.label,
    this.iconAsset,
    this.onTap, {
    this.signOut = false,
  });

  final String label;
  final String iconAsset;
  final VoidCallback onTap;
  final bool signOut;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.buttonRegular),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            AppSvgIcon(
              iconAsset,
              size: 20,
              color: signOut ? AppColors.menuExit : AppColors.textSecondary,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: signOut
                    ? AppSideMenuStyle.label.copyWith(color: AppColors.menuExit)
                    : AppSideMenuStyle.label,
              ),
            ),
            if (!signOut) ...[
              const SizedBox(width: 14),
              const AppSvgIcon(
                AppSvgAssets.menuNext,
                size: 14,
                color: AppColors.textHalf,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
