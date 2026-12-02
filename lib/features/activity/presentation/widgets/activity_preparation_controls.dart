import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations_context.dart';

/// 准备页的演示面板；数值仅用于展示，不代表设备或实际建议。
class ActivityPreparationControls extends StatefulWidget {
  const ActivityPreparationControls({required this.onStart, super.key});

  final VoidCallback onStart;

  @override
  State<ActivityPreparationControls> createState() =>
      _ActivityPreparationControlsState();
}

class _ActivityPreparationControlsState
    extends State<ActivityPreparationControls>
    with SingleTickerProviderStateMixin {
  bool _enabled = true;
  late final AnimationController _extent = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  final _contentKey = GlobalKey();

  void _snap(double velocity) {
    final expand = velocity.abs() > 300 ? velocity < 0 : _extent.value >= .5;
    _extent.animateTo(expand ? 1 : 0, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _extent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return AppFrostedSurface.modalSheet(
      key: const ValueKey('activity-preparation-controls'),
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet),
      ),
      child: Padding(
        // 安全区放在材质内部，避免真机底部露出地图背景形成空带。
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              key: const ValueKey('activity-panel-handle'),
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (details) {
                final height = _contentKey.currentContext?.size?.height ?? 200;
                if (height > 0) {
                  _extent.value = (_extent.value - details.delta.dy / height)
                      .clamp(0, 1);
                }
              },
              onVerticalDragEnd: (details) =>
                  _snap(details.primaryVelocity ?? 0),
              onVerticalDragCancel: () => _snap(0),
              onTap: () => _extent.animateTo(
                _extent.value > .5 ? 0 : 1,
                curve: Curves.easeOut,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 8,
                ),
                child: Container(
                  width: 38,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: AppRadii.pillBorder,
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _extent,
              builder: (context, child) => ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: _extent.value,
                  child: IgnorePointer(
                    ignoring: _extent.value < .99,
                    child: ExcludeSemantics(
                      excluding: _extent.value < .99,
                      child: child,
                    ),
                  ),
                ),
              ),
              child: Column(
                key: _contentKey,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0x12ffffff),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.cloud_outlined,
                              size: 20,
                              color: Color(0xfff1d98c),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '26°',
                              style: AppTypography.page.copyWith(fontSize: 24),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Brasília',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                s.preparationWeatherOk,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.preparationWeatherExample,
                          style: AppTypography.body.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.preparationDemoLabel,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(
                          value: _enabled ? .24 : 0,
                          strokeWidth: 2,
                          color: AppColors.textPrimary,
                          backgroundColor: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _enabled ? '24' : '–',
                              style: AppTypography.page.copyWith(
                                fontSize: 24,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (_enabled)
                              Text.rich(
                                TextSpan(
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '${s.preparationLoadBase} · ',
                                    ),
                                    TextSpan(
                                      text: s.preparationLoadLevel,
                                      style: const TextStyle(
                                        color: Color(0xff86d4a3),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Text(
                                s.preparationLoadOff,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            if (_enabled)
                              Text(
                                s.activityDemoLoad,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _enabled,
                        onChanged: (value) => setState(() => _enabled = value),
                        activeTrackColor: const Color(0xff505257),
                        thumbColor: const WidgetStatePropertyAll(Colors.white),
                        trackOutlineColor: const WidgetStatePropertyAll(
                          Color(0xff898c90),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 272,
              height: 48,
              child: AppButton(
                label: s.startActivityButton,
                onPressed: widget.onStart,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
