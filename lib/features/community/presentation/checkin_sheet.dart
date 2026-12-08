import 'package:flutter/material.dart';
import '../../../design_system/design_system.dart';

import '../data/checkin_card.dart';
import '../data/checkin_metrics_source.dart';
import 'community_checkin_copy.dart';
import 'community_style.dart';

/// 原型的「Check-in de hoje」：从手环读数里按指标逐项勾选，
/// 再附一句话，生成一条群聊卡片消息。没有读数的指标不可勾选，
/// 不编数字，也不会把数据发到主屏。
class CheckinSheet extends StatefulWidget {
  const CheckinSheet({required this.source, super.key});

  final CheckinMetricsSource source;

  static Future<String?> show(
    BuildContext context, {
    required CheckinMetricsSource source,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x59080A0E),
    builder: (_) => CheckinSheet(source: source),
  );

  @override
  State<CheckinSheet> createState() => _CheckinSheetState();
}

class _CheckinSheetState extends State<CheckinSheet> {
  final TextEditingController _note = TextEditingController();
  List<CheckinMetric> _metrics = const [];
  final Set<CheckinMetricKey> _selected = {};
  bool _loading = true;
  bool _started = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Localizations 是 inherited widget，必须等 didChangeDependencies 才能读。
    if (_started) return;
    _started = true;
    _load(Localizations.maybeLocaleOf(context)?.languageCode ?? 'pt');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load(String locale) async {
    try {
      final metrics = await widget.source.load(locale);
      if (!mounted) return;
      // 与原型一致：默认勾选前两项已有读数，其余由成员自己决定。
      final defaults = metrics.where((m) => m.hasValue).take(2);
      setState(() {
        _metrics = metrics;
        _selected.addAll(defaults.map((m) => m.key));
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _submit(CommunityCheckinCopy copy) {
    final selected = _metrics
        .where((m) => m.hasValue && _selected.contains(m.key))
        .toList();
    if (selected.isEmpty) {
      AppNotice.show(
        context,
        kind: AppNoticeKind.info,
        message: copy.t('needSelection'),
      );
      return;
    }
    Navigator.of(context).pop(
      CommunityCheckinCard(metrics: selected, note: _note.text.trim()).encode(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = CommunityCheckinCopy.of(context);
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'pt';
    final height = MediaQuery.sizeOf(context).height * 0.86;
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Container(
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: CommunityStyle.sheet,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: CommunityStyle.stroke),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 38,
                  height: 5,
                  decoration: BoxDecoration(
                    color: CommunityStyle.text50,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                _header(copy),
                Expanded(
                  child: _loading
                      ? const Center(child: AppLoadingIndicator())
                      : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: CommunityStyle.text50,
                              ),
                            ),
                          ),
                        )
                      : _body(copy, locale),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    8,
                    24,
                    18 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: SizedBox(
                    width: 196,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: CommunityStyle.textBright,
                        foregroundColor: const Color(0xFF14181D),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _loading || _error != null
                          ? null
                          : () => _submit(copy),
                      child: Text(
                        copy.t('send'),
                        key: const ValueKey('checkin-send'),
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

  Widget _header(CommunityCheckinCopy copy) => SizedBox(
    height: 52,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          left: 12,
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: CommunityStyle.text72),
          ),
        ),
        Text(
          copy.t('title'),
          style: const TextStyle(
            color: CommunityStyle.textBright,
            fontFamily: 'Urbanist',
            fontSize: 17,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  Widget _body(CommunityCheckinCopy copy, String locale) =>
      SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.favorite_border_rounded,
                  size: 18,
                  color: CommunityStyle.textBright,
                ),
                const SizedBox(width: 8),
                Text(
                  copy.t('section'),
                  key: const ValueKey('checkin-section'),
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              copy.t('subtitle'),
              style: const TextStyle(
                color: CommunityStyle.text50,
                fontFamily: 'Urbanist',
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            for (final metric in _metrics)
              _MetricRow(
                metric: metric,
                label: metric.key.label(locale),
                selected: _selected.contains(metric.key),
                noData: copy.t('noData'),
                onToggle: metric.hasValue
                    ? () => setState(() {
                        if (!_selected.remove(metric.key)) {
                          _selected.add(metric.key);
                        }
                      })
                    : null,
              ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Icon(
                  Icons.edit_outlined,
                  size: 17,
                  color: CommunityStyle.textBright,
                ),
                const SizedBox(width: 8),
                Text(
                  copy.t('phraseTitle'),
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              maxLines: 2,
              maxLength: 180,
              style: const TextStyle(
                color: CommunityStyle.textBright,
                fontFamily: 'Urbanist',
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: copy.t('phraseHint'),
                hintStyle: const TextStyle(color: CommunityStyle.text50),
                filled: true,
                fillColor: CommunityStyle.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),
            Text(
              copy.t('privacy'),
              style: const TextStyle(
                color: CommunityStyle.text50,
                fontFamily: 'Urbanist',
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      );
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.metric,
    required this.label,
    required this.selected,
    required this.noData,
    required this.onToggle,
  });

  final CheckinMetric metric;
  final String label;
  final bool selected;
  final String noData;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onToggle,
    child: Container(
      height: 72,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: CommunityStyle.stroke)),
      ),
      child: Row(
        children: [
          Icon(
            metric.key.icon,
            size: 20,
            color: metric.hasValue
                ? CommunityStyle.text72
                : CommunityStyle.text50,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: metric.hasValue
                        ? CommunityStyle.textBright
                        : CommunityStyle.text50,
                    fontFamily: 'Urbanist',
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  metric.hasValue ? metric.value! : noData,
                  style: const TextStyle(
                    color: CommunityStyle.text50,
                    fontFamily: 'Urbanist',
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? CommunityStyle.textBright : Colors.transparent,
              border: Border.all(
                color: selected
                    ? CommunityStyle.textBright
                    : CommunityStyle.text50,
              ),
            ),
            child: selected
                ? const Icon(
                    Icons.check_rounded,
                    size: 17,
                    color: Color(0xFF14181D),
                  )
                : null,
          ),
        ],
      ),
    ),
  );
}
