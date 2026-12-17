import 'package:flutter/material.dart';

import '../data/group_metric_consent.dart';
import '../data/remote_community_repository.dart';
import '../domain/community_models.dart';
import 'community_style.dart';
import 'community_summary_copy.dart';
import 'team_metric_consent_sheet.dart';

/// 「Resumo do time」—— 客户 12-01 承诺的小组摘要前端。
///
/// 数据全部来自真实接口，并且**刻意不做成员之间的比较**：
/// - `GET /groups/:id/goals` 的 `teamProgressPercent` / `participatingCount`
///   是后端已经算好的集体进度；
/// - `GET /groups/:id/atlas` 返回的是 `personal_in_group_context`，
///   因此这里明确标成「你自己的洞察」，不冒充小组聚合健康摘要。
///
/// 没有任何排名、名次、逐人数值或记分板，也不编造示例数字。
class GroupSummarySheet extends StatefulWidget {
  const GroupSummarySheet({
    required this.groupId,
    required this.groupName,
    required this.repository,
    this.consentStore,
    super.key,
  });

  final String groupId;
  final String groupName;
  final RemoteCommunityRepository repository;
  final GroupMetricConsentStore? consentStore;

  static Future<void> show(
    BuildContext context, {
    required String groupId,
    required String groupName,
    required RemoteCommunityRepository repository,
    GroupMetricConsentStore? consentStore,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x59080A0E),
    builder: (_) => GroupSummarySheet(
      groupId: groupId,
      groupName: groupName,
      repository: repository,
      consentStore: consentStore,
    ),
  );

  @override
  State<GroupSummarySheet> createState() => _GroupSummarySheetState();
}

class _GroupSummarySheetState extends State<GroupSummarySheet> {
  bool _loading = true;
  String? _error;
  List<CommunityGoal> _goals = const [];
  List<CommunityAtlasInsight> _insights = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        widget.repository
            .groupGoals(widget.groupId)
            .catchError((_) => <CommunityGoal>[]),
        widget.repository
            .groupAtlas(widget.groupId)
            .catchError((_) => <CommunityAtlasInsight>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _goals = results[0] as List<CommunityGoal>;
        _insights = results[1] as List<CommunityAtlasInsight>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = CommunitySummaryCopy.of(context);
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Container(
              height: constraints.maxHeight * 0.9,
              width: double.infinity,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                gradient: CommunityStyle.folhaBackground,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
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
                  _header(copy),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _error != null
                        ? _ErrorBody(copy: copy, onRetry: _load)
                        : _body(copy),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(CommunitySummaryCopy copy) {
    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            copy.t('summaryTitle'),
            style: const TextStyle(
              color: CommunityStyle.textBright,
              fontFamily: 'Urbanist',
              fontSize: 17,
              fontWeight: FontWeight.w500,
            ),
          ),
          Positioned(
            left: 0,
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(
                Icons.close_rounded,
                size: 22,
                color: CommunityStyle.textBright,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(CommunitySummaryCopy copy) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text(
          copy.t('summaryIntro'),
          style: const TextStyle(
            color: CommunityStyle.text72,
            fontFamily: 'Urbanist',
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: CommunityStyle.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CommunityStyle.stroke),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.block_flipped,
                size: 15,
                color: CommunityStyle.green,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  copy.t('noRanking'),
                  style: const TextStyle(
                    color: CommunityStyle.green,
                    fontFamily: 'Urbanist',
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        _SectionTitle(copy.t('collectiveTitle')),
        if (_goals.isEmpty)
          _EmptyLine(copy.t('collectiveEmpty'))
        else
          for (final goal in _goals) _CollectiveCard(copy: copy, goal: goal),
        const SizedBox(height: 24),
        _SectionTitle(copy.t('exampleTitle')),
        _Example(copy: copy, goals: _goals),
        const SizedBox(height: 24),
        _SectionTitle(copy.t('personalTitle')),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 10),
          child: Text(
            copy.t('personalNote'),
            style: const TextStyle(
              color: CommunityStyle.text50,
              fontFamily: 'Urbanist',
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ),
        if (_insights.isEmpty)
          _EmptyLine(copy.t('personalEmpty'))
        else
          for (final insight in _insights) _InsightCard(insight: insight),
        const SizedBox(height: 24),
        _SectionTitle(copy.t('howTitle')),
        const SizedBox(height: 10),
        for (final key in const ['howSource', 'howFrequency', 'howVisibility'])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: CommunityStyle.green,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    copy.t(key),
                    style: const TextStyle(
                      color: CommunityStyle.text72,
                      fontFamily: 'Urbanist',
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 22),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => TeamMetricConsentSheet.show(
              context,
              groupId: widget.groupId,
              store:
                  widget.consentStore ??
                  RemoteGroupMetricConsentStore(widget.repository),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: CommunityStyle.textBright,
              side: const BorderSide(color: CommunityStyle.strokeStrong),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: Text(
              copy.t('consentTitle'),
              style: const TextStyle(fontFamily: 'Urbanist', fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: const TextStyle(
        color: CommunityStyle.textBright,
        fontFamily: 'Urbanist',
        fontSize: 18,
        fontWeight: FontWeight.w400,
      ),
    ),
  );
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        color: CommunityStyle.text50,
        fontFamily: 'Urbanist',
        fontSize: 13,
        height: 1.45,
      ),
    ),
  );
}

/// 只画集体进度条：没有名次、没有逐人数值、没有 `rank` 字段。
class _CollectiveCard extends StatelessWidget {
  const _CollectiveCard({required this.copy, required this.goal});

  final CommunitySummaryCopy copy;
  final CommunityGoal goal;

  @override
  Widget build(BuildContext context) {
    final percent = goal.teamProgressPercent.clamp(0.0, 100.0);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CommunityStyle.card,
        borderRadius: BorderRadius.circular(CommunityStyle.cardRadius),
        border: Border.all(color: CommunityStyle.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            goal.title,
            style: const TextStyle(
              color: CommunityStyle.textBright,
              fontFamily: 'Urbanist',
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy.t('participants', {'count': '${goal.participatingCount}'}),
            style: const TextStyle(
              color: CommunityStyle.text50,
              fontFamily: 'Urbanist',
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: 6,
              backgroundColor: CommunityStyle.chip,
              valueColor: const AlwaysStoppedAnimation<Color>(
                CommunityStyle.green,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            copy.t('percentDone', {'percent': percent.toStringAsFixed(0)}),
            style: const TextStyle(
              color: CommunityStyle.text72,
              fontFamily: 'Urbanist',
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// 例子只用后端返回的真实数字；没有任何演示夹具。
class _Example extends StatelessWidget {
  const _Example({required this.copy, required this.goals});

  final CommunitySummaryCopy copy;
  final List<CommunityGoal> goals;

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) return _EmptyLine(copy.t('exampleEmpty'));
    final goal = goals.first;
    if (goal.participatingCount <= 0) {
      return _EmptyLine(copy.t('exampleEmpty'));
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CommunityStyle.card,
        borderRadius: BorderRadius.circular(CommunityStyle.cardRadius),
      ),
      child: Text(
        copy.t('exampleBody', {
          'title': goal.title,
          'count': '${goal.participatingCount}',
          'percent': goal.teamProgressPercent
              .clamp(0.0, 100.0)
              .toStringAsFixed(0),
        }),
        style: const TextStyle(
          color: CommunityStyle.text72,
          fontFamily: 'Urbanist',
          fontSize: 13.5,
          height: 1.5,
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});

  final CommunityAtlasInsight insight;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: CommunityStyle.card,
      borderRadius: BorderRadius.circular(CommunityStyle.cardRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          insight.title,
          style: const TextStyle(
            color: CommunityStyle.textBright,
            fontFamily: 'Urbanist',
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (insight.summary.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            insight.summary,
            style: const TextStyle(
              color: CommunityStyle.text72,
              fontFamily: 'Urbanist',
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ],
    ),
  );
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.copy, required this.onRetry});

  final CommunitySummaryCopy copy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          copy.t('loadError'),
          style: const TextStyle(color: CommunityStyle.text72),
        ),
        const SizedBox(height: 12),
        TextButton(onPressed: onRetry, child: Text(copy.t('retry'))),
      ],
    ),
  );
}
