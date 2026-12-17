import 'package:flutter/material.dart';

import '../data/group_metric_consent.dart';
import 'community_style.dart';
import 'community_summary_copy.dart';

/// 原型 `O que o time vê`（运行版 `Ee.metricasTime`）的逐指标开关。
///
/// 与原型一致：Sono / Recuperação / Passos，加上 Check-in 已有的 Treino。
/// 开关允许全部关闭（客户口径「可以随时关闭它」），不会像网页原型那样
/// 强制至少留一项。生产环境按群同步。
class TeamMetricConsentSheet extends StatefulWidget {
  const TeamMetricConsentSheet({
    required this.groupId,
    required this.store,
    super.key,
  });

  final String groupId;
  final GroupMetricConsentStore store;

  static Future<void> show(
    BuildContext context, {
    required String groupId,
    required GroupMetricConsentStore store,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x59080A0E),
    builder: (_) => TeamMetricConsentSheet(groupId: groupId, store: store),
  );

  @override
  State<TeamMetricConsentSheet> createState() => _TeamMetricConsentSheetState();
}

class _TeamMetricConsentSheetState extends State<TeamMetricConsentSheet> {
  GroupMetricConsent _consent = GroupMetricConsent.none;
  bool _loading = true;
  bool _saving = false, _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final consent = await widget.store.load(widget.groupId);
      if (!mounted) return;
      setState(() {
        _consent = consent;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.store.save(widget.groupId, _consent);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(CommunitySummaryCopy.of(context).t('atlasRetry')),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    final copy = CommunitySummaryCopy.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            copy.t(widget.store.isDeviceOnly ? 'consentSaved' : 'atlasSaved'),
          ),
        ),
      );
    // In production the sheet is a pushed route. Guard for embedded/test usage
    // where popping the only route would empty the Navigator history.
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  String _metricLabel(CommunitySummaryCopy copy, GroupMetric metric) =>
      switch (metric) {
        GroupMetric.sleep => copy.t('metricSleep'),
        GroupMetric.recovery => copy.t('metricRecovery'),
        GroupMetric.steps => copy.t('metricSteps'),
        GroupMetric.workout => copy.t('metricWorkout'),
      };

  IconData _metricIcon(GroupMetric metric) => switch (metric) {
    GroupMetric.sleep => Icons.bedtime_outlined,
    GroupMetric.recovery => Icons.favorite_border_rounded,
    GroupMetric.steps => Icons.directions_walk_rounded,
    GroupMetric.workout => Icons.fitness_center_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final copy = CommunitySummaryCopy.of(context);
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            gradient: CommunityStyle.folhaBackground,
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            20 + MediaQuery.paddingOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0x47FFFFFF),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        copy.t('consentTitle'),
                        style: const TextStyle(
                          color: CommunityStyle.textBright,
                          fontFamily: 'Urbanist',
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: CommunityStyle.text72,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  copy.t('consentIntro'),
                  style: const TextStyle(
                    color: CommunityStyle.text72,
                    fontFamily: 'Urbanist',
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                if (_failed)
                  TextButton(
                    onPressed: _load,
                    child: Text(copy.t('atlasRetry')),
                  )
                else if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  for (final metric in GroupMetric.values)
                    _MetricRow(
                      icon: _metricIcon(metric),
                      label: _metricLabel(copy, metric),
                      status: _consent.isEnabled(metric)
                          ? copy.t('consentOn')
                          : copy.t('consentOff'),
                      value: _consent.isEnabled(metric),
                      onChanged: (_) {
                        if (_saving) return;
                        setState(() => _consent = _consent.toggled(metric));
                      },
                    ),
                if (!_failed && !_loading && _consent.enabled.isEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    copy.t('consentAllOff'),
                    style: const TextStyle(
                      color: CommunityStyle.green,
                      fontFamily: 'Urbanist',
                      fontSize: 12.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: CommunityStyle.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: CommunityStyle.stroke),
                  ),
                  child: Text(
                    copy.t(
                      widget.store.isDeviceOnly
                          ? 'consentNote'
                          : 'atlasSharing',
                    ),
                    style: const TextStyle(
                      color: CommunityStyle.text50,
                      fontFamily: 'Urbanist',
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _failed || _loading || _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: CommunityStyle.textBright,
                      foregroundColor: const Color(0xFF121418),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      copy.t('consentSave'),
                      style: const TextStyle(
                        fontFamily: 'Urbanist',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.icon,
    required this.label,
    required this.status,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String status;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 20, color: CommunityStyle.text72),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontSize: 15,
                  ),
                ),
                Text(
                  status,
                  style: const TextStyle(
                    color: CommunityStyle.text50,
                    fontFamily: 'Urbanist',
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
