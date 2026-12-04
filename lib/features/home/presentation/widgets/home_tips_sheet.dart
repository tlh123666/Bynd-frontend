import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../../../design_system/tokens/app_home_style.dart';
import '../../../../l10n/app_localizations_context.dart';

enum HomeTip { direction, notices, signals }

class HomeTipsSheet extends StatefulWidget {
  const HomeTipsSheet({
    required this.hasNotices,
    required this.onTip,
    super.key,
  });

  final bool hasNotices;
  final ValueChanged<HomeTip> onTip;

  @override
  State<HomeTipsSheet> createState() => _HomeTipsSheetState();
}

class _HomeTipsSheetState extends State<HomeTipsSheet> {
  int _position = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tips = [
      HomeTip.direction,
      if (widget.hasNotices) HomeTip.notices,
      HomeTip.signals,
    ];
    final (title, body) = switch (tips[_position]) {
      HomeTip.direction => (l.homeTipDay, l.homeTipDayBody),
      HomeTip.notices => (l.homeTipNotices, l.homeTipNoticesBody),
      HomeTip.signals => (l.homeSignals, l.homeTipSignalsBody),
    };
    final last = _position == tips.length - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 15),
      child: Column(
        children: [
          AppPageHeader(
            title: Text(title, style: AppHomeStyle.section),
            padding: EdgeInsets.zero,
            leading: IconButton(
              icon: const Icon(Icons.close, size: 19),
              tooltip: l.homeClose,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: [
                Text(
                  l.homeTipNumber(_position + 1, tips.length).toUpperCase(),
                  style: AppHomeStyle.kicker,
                ),
                const SizedBox(height: 10),
                Text(body, style: AppHomeStyle.body),
              ],
            ),
          ),
          OverflowBar(
            alignment: MainAxisAlignment.center,
            overflowAlignment: OverflowBarAlignment.center,
            spacing: 8,
            overflowSpacing: 8,
            children: [
              AppButton(
                label: l.homeTipSkip,
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.pop(context),
              ),
              AppButton(
                label: last ? l.homeTipDone : l.homeTipNext,
                onPressed: () {
                  if (last) {
                    Navigator.pop(context);
                    return;
                  }
                  setState(() => _position++);
                  widget.onTip(tips[_position]);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
