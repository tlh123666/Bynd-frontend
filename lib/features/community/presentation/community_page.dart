import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/storage/account_cache.dart';
import '../domain/community_story.dart';
import 'community_story_rail.dart';
import 'community_story_viewer.dart';
import 'community_story_capture.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/remote_community_repository.dart';
import '../../membership/presentation/pages/subscription_page.dart';
import '../domain/community_models.dart';
import 'community_avatar.dart';
import 'group_activities_page.dart' show metricLabel, activityMetrics;
import 'community_invitations_page.dart';
import 'community_new_page.dart';
import 'community_style.dart';
import 'community_summary_copy.dart';
import 'group_chat_page.dart';
import 'group_standings_sheet.dart';
import 'group_summary_sheet.dart';

part 'community_home_surface.dart';
part 'community_browse_sections.dart';

/// Community landing page: scrolling tabs, stories and snapping team cards.
class CommunityPage extends StatefulWidget {
  const CommunityPage({this.repository, super.key});

  final RemoteCommunityRepository? repository;

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  late final RemoteCommunityRepository _repo =
      widget.repository ??
      RemoteCommunityRepository(
        ApiClient.configured(),
        expectedAccessToken: AuthSession.instance.accessToken,
      );

  final Map<String, List<CommunityRankingEntry>> _rankings = {};
  final Map<String, CommunityMessage?> _previews = {};
  List<CommunityStory> _stories = const [];
  final _storyCache = AccountCache('community.stories.v1');
  Map<String, dynamic> _storySnapshot = {};
  List<CuratedChallenge> _catalog = const [];
  bool _loading = true;
  int _loadEpoch = 0;
  bool _premiumPromptOpen = false;
  String? _error;
  List<CommunityGroup> _groups = const [];
  List<CommunityInvitation> _invitations = const [];
  List<CuratedChallenge> _mine = const [];
  // The supplied December 7 reference restores the team standings carousel.
  final Map<String, CommunityGoal?> _teamGoals = {};

  @override
  void initState() {
    super.initState();
    _reload();
    unawaited(_preloadStoryContext());
  }

  Future<void> _preloadStoryContext() async {
    try {
      final value = await _repo.storyContext();
      if (mounted) _storySnapshot = value;
    } catch (_) {}
  }

  Future<void> _newStory() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CommunityStoryCapture(
          repository: _repo,
          groups: _groups.where((g) => g.membershipState == 'joined').toList(),
        ),
      ),
    );
    if (mounted && result == true) await _reload();
  }

  Future<void> _openStory(CommunityStory story) async {
    final viewed = <String>{};
    final result = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(
        builder: (_) => CommunityStoryViewer(
          stories: _stories,
          initialStory: story,
          repository: _repo,
          viewerSnapshot: _storySnapshot,
          onViewed: viewed.add,
        ),
      ),
    );
    if (!mounted) return;
    // System back completes the route without an explicit result.
    final seen = result ?? viewed.toList();
    if (seen.isNotEmpty) {
      setState(
        () => _stories = _stories
            .map((s) => seen.contains(s.seenKey) ? s.markViewed() : s)
            .toList(),
      );
    }
    unawaited(_refreshStories());
  }

  Future<void> _refreshStories() async {
    try {
      final stories = await _repo.listStories();
      if (!mounted) return;
      setState(() => _stories = stories);
      await _storyCache.merge({
        'items': stories.map((s) => s.toJson()).toList(),
      });
    } catch (_) {}
  }

  Future<void> _reload({bool reuse = false}) async {
    if (!mounted) return;
    final epoch = ++_loadEpoch;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var failures = 0;
      Future<T> retainOnFailure<T>(Future<T> request, T previous) async {
        try {
          return await request;
        } catch (_) {
          failures++;
          return previous;
        }
      }

      final storyCache = await _storyCache.read();
      if (!mounted || epoch != _loadEpoch) return;
      if (_stories.isEmpty && storyCache?['items'] is List) {
        _stories = (storyCache!['items'] as List)
            .whereType<Map>()
            .map((j) => CommunityStory.fromJson(Map<String, dynamic>.from(j)))
            .where((s) => !s.isExpired)
            .toList();
      }
      final storiesRequest = _repo.listStories().catchError((_) => _stories);
      final initial = await Future.wait<Object>([
        retainOnFailure(_repo.listGroups(), _groups),
        retainOnFailure(_repo.listInvitations(), _invitations),
        retainOnFailure(_repo.listChallenges(), _catalog),
        storiesRequest,
      ]);
      if (failures == 3) {
        throw StateError('Community is temporarily unavailable');
      }
      final groups = initial[0] as List<CommunityGroup>;
      final invitations = initial[1] as List<CommunityInvitation>;
      final catalog = initial[2] as List<CuratedChallenge>;
      final stories = initial[3] as List<CommunityStory>;
      // Reconcile verified tasks after device sync, without marking manual days.
      final mine = await Future.wait(
        catalog.where((c) => c.enrolled).map((challenge) async {
          try {
            if (challenge.accessState != 'locked' &&
                challenge.enrollmentStatus == 'participating' &&
                challenge.today?.automatic == true) {
              return await _repo.syncChallengeWorkouts(challenge.id);
            }
            if (challenge.progressSummaryAvailable) return challenge;
            return await _repo.challengeDetail(challenge.id);
          } catch (_) {
            return challenge;
          }
        }),
      );
      // Only load standings for joined teams, using the existing permission boundary.
      final joinedGroups = groups
          .where((g) => g.membershipState == 'joined')
          .toList(growable: false);
      final teamGoals = <String, CommunityGoal?>{};
      final rankings = <String, List<CommunityRankingEntry>>{};
      final previews = <String, CommunityMessage?>{};
      await Future.wait(
        joinedGroups.map((group) async {
          teamGoals[group.id] = _teamGoals[group.id];
          rankings[group.id] = _rankings[group.id] ?? const [];
          previews[group.id] = _previews[group.id];
          await Future.wait([
            () async {
              try {
                final goals = CommunityGoal.standings(
                  await _repo.groupGoals(group.id, reuse: reuse),
                );
                teamGoals[group.id] = goals.isEmpty ? null : goals.first;
                rankings[group.id] = const [];
                if (goals.isNotEmpty) {
                  rankings[group.id] = await _repo.goalRanking(
                    group.id,
                    goals.first.id,
                    reuse: reuse,
                  );
                }
              } catch (_) {
                /* A missing summary never hides the conversation. */
              }
            }(),
            () async {
              try {
                if (group.messagePreviewAvailable) {
                  previews[group.id] = group.lastMessage;
                  return;
                }
                final messages = await _repo.listMessages(
                  group.id,
                  reuse: reuse,
                );
                messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
                previews[group.id] = messages.lastOrNull;
              } catch (_) {
                /* Keep the group usable without a message preview. */
              }
            }(),
          ]);
        }),
      );
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _teamGoals
          ..clear()
          ..addAll(teamGoals);
        _rankings
          ..clear()
          ..addAll(rankings);
        _previews
          ..clear()
          ..addAll(previews);
        _stories = stories;
        _catalog = catalog;
        _groups = groups;
        _invitations = invitations;
        _mine = mine;
        _loading = false;
      });
      await _storyCache.merge({
        'items': stories.map((s) => s.toJson()).toList(),
      });
    } catch (error) {
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _markDone(CuratedChallenge challenge) async {
    final today = challenge.today;
    if (today == null || today.automatic || challenge.isCompleted) {
      return;
    }
    try {
      await _repo.markChallengeDay(
        challenge.id,
        today.dayNumber,
        completed: true,
      );
      if (!mounted) return;
      AppNotice.success(context, context.l10n.communityMarkedDone);
      await _reload();
    } catch (error) {
      if (!mounted) return;
      AppNotice.error(context, context.l10n.homeChallengeSaveError);
    }
  }

  Future<void> _openChat(CommunityGroup group) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GroupChatPage(
          groupId: group.id,
          groupName: group.name,
          groupAvatarUrl: group.avatarUrl,
          repository: _repo,
        ),
      ),
    );
    if (mounted) await _reload(reuse: true);
  }

  Future<void> _openNew({bool code = false}) async {
    await CommunityNewPage.showEntry(context, repository: _repo, code: code);
    if (mounted) await _reload();
  }

  /// 小组摘要入口：只有一个已加入的群时直接打开，多个时先选群。
  void _openGroupSummary() {
    final joined = _groups
        .where((g) => g.membershipState == 'joined')
        .toList(growable: false);
    if (joined.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(CommunitySummaryCopy.of(context).t('noGroups'))),
      );
      return;
    }
    if (joined.length == 1) {
      _showSummary(joined.first);
      return;
    }
    final copy = CommunitySummaryCopy.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: CommunityStyle.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
              child: Text(
                copy.t('chooseGroup'),
                style: const TextStyle(
                  color: CommunityStyle.textBright,
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Urbanist',
                ),
              ),
            ),
            for (final group in joined)
              ListTile(
                leading: CommunityAvatar(
                  name: group.name,
                  avatarUrl: group.avatarUrl,
                  size: 32,
                ),
                title: Text(
                  group.name,
                  style: const TextStyle(color: CommunityStyle.textBright),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _showSummary(group);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showSummary(CommunityGroup group) {
    unawaited(
      GroupSummarySheet.show(
        context,
        groupId: group.id,
        groupName: group.name,
        repository: _repo,
      ),
    );
  }

  // 挑战今日状态 → (文案, 颜色)，对应源码 seloHoje：Feito hoje(绿) /
  // Não contou(灰) / Falta hoje(黄)。未开始的挑战没有开始日期字段，
  // 用「Não começou」灰标兜底。
  (String, Color) _seloHoje(CuratedChallenge challenge, AppLocalizations s) {
    final today = challenge.today;
    if (today == null) return (s.communityNotStarted, CommunityStyle.seloApaga);
    return today.completed
        ? (s.communityDoneToday, CommunityStyle.seloVerde)
        : (s.communityPendingToday, CommunityStyle.seloAmarelo);
  }

  @override
  Widget build(BuildContext context) => _CommunityHomeSurface(
    repository: _repo,
    stories: _stories,
    onNewStory: _newStory,
    onStory: _openStory,
    loading: _loading,
    error: _error,
    groups: _groups.where((g) => g.membershipState == 'joined').toList(),
    challenges: _mine,
    recommendations: _catalog.where((c) => !c.enrolled).toList(),
    goals: _teamGoals,
    rankings: _rankings,
    previews: _previews,
    onCreate: () => _openNew(),
    onCode: () => _openNew(code: true),
    invitationCount: _invitations.length,
    onRefresh: _reload,
    onInvitations: _openInvitations,
    onMenu: _openMenu,
    onGroup: _openChat,
    onChallenge: _openChallengeSheet,
    onJoin: _joinRecommendation,
    groupRows: [
      if (_invitations.isNotEmpty) _invitesRow(context.l10n),
      ..._groups
          .where((g) => g.membershipState == 'joined')
          .map((g) => _teamRow(context.l10n, g)),
      _bottomButtons(context.l10n),
    ],
    challengeRows: [
      ..._mine.map((c) => _challengeRow(context.l10n, c)),
      if (_mine.isNotEmpty)
        _concludedRow(
          context.l10n,
          _mine.where((c) => c.enrollmentStatus == 'completed').length,
        ),
    ],
  );

  bool _premiumDenied(ApiException error, CuratedChallenge challenge) =>
      error.statusCode == 403 &&
      (challenge.premiumRequired ||
          error.message.toLowerCase().contains('premium'));

  String _premiumCopy(String pt, String en, String zh) =>
      switch (Localizations.localeOf(context).languageCode) {
        'zh' => zh,
        'en' => en,
        _ => pt,
      };

  Future<void> _showPremiumRequired() async {
    if (!mounted || _premiumPromptOpen) return;
    _premiumPromptOpen = true;
    try {
      final viewPlans = await AppFrostedModalSheet.show<bool>(
        context,
        waitForExit: true,
        builder: (sheetContext) => Padding(
          key: const Key('community-premium-required'),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 28,
                color: CommunityStyle.text72,
              ),
              const SizedBox(height: 16),
              Text(
                _premiumCopy(
                  'Desafios BYND Premium',
                  'BYND Premium challenges',
                  'BYND Premium 会员挑战',
                ),
                style: const TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 22,
                  color: CommunityStyle.textBright,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _premiumCopy(
                  'Para participar deste desafio, você precisa de uma assinatura BYND Premium ativa. Conheça os planos para liberar a participação e acompanhar seu progresso.',
                  'An active BYND Premium subscription is required to join this challenge. View plans to unlock participation and track your progress.',
                  '加入此挑战需要有效的 BYND Premium 会员。开通会员后，即可参与挑战并记录完成进度。',
                ),
                style: const TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 15,
                  height: 1.5,
                  color: CommunityStyle.text72,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  key: const Key('community-premium-plans'),
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: CommunityStyle.textBright,
                    foregroundColor: const Color(0xFF111519),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _premiumCopy('Ver planos', 'View plans', '查看会员方案'),
                    style: const TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  key: const Key('community-premium-later'),
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  child: Text(
                    _premiumCopy('Agora não', 'Not now', '暂不开通'),
                    style: const TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 14,
                      color: CommunityStyle.text72,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      if (!mounted || viewPlans != true) return;
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const SubscriptionPage()));
      if (mounted) await _reload();
    } finally {
      _premiumPromptOpen = false;
    }
  }

  Future<void> _joinRecommendation(CuratedChallenge challenge) async {
    if (challenge.accessState == 'locked') {
      await _showPremiumRequired();
      return;
    }
    try {
      await _repo.joinChallenge(challenge.id);
      if (mounted) await _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_premiumDenied(error, challenge)) {
        await _showPremiumRequired();
      } else {
        AppNotice.error(context, context.l10n.homeChallengeSaveError);
      }
    } catch (_) {
      if (mounted) {
        AppNotice.error(context, context.l10n.homeChallengeSaveError);
      }
    }
  }

  // .cmt-cvl：邀请玻璃条（一条，计数徽章），点开邀请弹层。
  Widget _invitesRow(AppLocalizations strings) {
    final n = _invitations.length;
    final subtitle = n == 1
        ? strings.communityInviteFromShort(_invitations.first.inviterName)
        : '${_invitations.where((i) => i.groupId.isNotEmpty).length} ${strings.communityInviteTeam}';
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: CommunityStyle.glass,
            border: Border.all(color: const Color(0x1AFFFFFF)),
          ),
          child: _cmbRow(
            compact: true,
            divider: false,
            leading: const Icon(
              Icons.notifications_none_rounded,
              size: 20,
              color: CommunityStyle.textBright,
            ),
            title: n == 1
                ? strings.communityInviteOne
                : strings.communityInvites,
            subtitle: subtitle,
            trailing: _countBadge(n),
            onTap: _openInvitations,
          ),
        ),
      ),
    );
  }

  // .cmb-ln：一行（72 高，底部细线到右缘）：ft 32 + 名/副行 + 徽章 + chevron。
  // 副行只写人数与集体进度，不写「Xº de N」名次。
  Widget _teamRow(AppLocalizations strings, CommunityGroup group) {
    final copy = CommunitySummaryCopy.of(context);
    final goal = _teamGoals[group.id];
    final members = strings.communityMemberCount(group.memberCount);
    final collective = goal == null
        ? null
        : copy.t('teamProgressShort', {
            'percent': goal.teamProgressPercent
                .clamp(0.0, 100.0)
                .toStringAsFixed(0),
          });
    final subtitle = collective == null ? members : '$members · $collective';
    return _cmbRow(
      onTap: () => _openChat(group),
      leading: CommunityAvatar(
        name: group.name,
        avatarUrl: group.avatarUrl,
        size: 32,
      ),
      title: group.name,
      subtitle: subtitle,
      trailing: group.unreadCount > 0 ? _countBadge(group.unreadCount) : null,
    );
  }

  // .cmb-ln：挑战行（图标 + 名 + dia X de Y + 今日 selo）。
  Widget _challengeRow(AppLocalizations strings, CuratedChallenge challenge) {
    final (label, color) = _seloHoje(challenge, strings);
    final started = challenge.today != null;
    final subtitle = started
        ? strings.communityDayOfTotal(
            challenge.today!.dayNumber,
            challenge.durationDays,
          )
        : strings.communityDurationDays(challenge.durationDays);
    return _cmbRow(
      onTap: () => _openChallengeSheet(challenge),
      leading: SizedBox(
        width: 32,
        child: Icon(
          Icons.track_changes_rounded,
          size: 20,
          color: CommunityStyle.text72,
        ),
      ),
      title: challenge.title,
      subtitle: subtitle,
      trailing: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.4,
          fontFamily: 'Urbanist',
        ),
      ),
    );
  }

  // 「Desafios concluídos」行：结果计数。
  Widget _concludedRow(AppLocalizations strings, int count) {
    return _cmbRow(
      leading: SizedBox(
        width: 32,
        child: Icon(
          Icons.flag_outlined,
          size: 20,
          color: CommunityStyle.text72,
        ),
      ),
      title: strings.communityConcluded,
      subtitle: strings.communityConcludedSub,
      trailing: Text(
        '$count',
        style: const TextStyle(
          color: CommunityStyle.text72,
          fontSize: 14,
          fontFamily: 'Urbanist',
        ),
      ),
      onTap: _openConcludedSheet,
    );
  }

  // .cmb-ln 行通用结构：min-height 72，底部 1px 细线，行尾固定 chevron。
  Widget _cmbRow({
    required Widget leading,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool compact = false,
    bool divider = true,
  }) {
    final row = Container(
      constraints: BoxConstraints(minHeight: compact ? 60 : 72),
      padding: const EdgeInsets.fromLTRB(0, 12, 20, 12),
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: CommunityStyle.stroke))
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Align(alignment: Alignment.centerLeft, child: leading),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontSize: 15,
                    height: 19 / 15,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Urbanist',
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CommunityStyle.text50,
                    fontSize: 13,
                    height: 17 / 13,
                    fontWeight: FontWeight.w300,
                    fontFamily: 'Urbanist',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (trailing != null) ...[trailing, const SizedBox(width: 8)],
          const Icon(
            Icons.chevron_right_rounded,
            size: 12,
            color: CommunityStyle.text50,
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }

  // Prototype .nl: white dot followed by a lightweight unread count.
  Widget _countBadge(int count) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: CommunityStyle.textBright,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 6),
      Text(
        '$count',
        style: const TextStyle(
          color: CommunityStyle.textBright,
          fontSize: 15,
          fontWeight: FontWeight.w300,
          fontFamily: 'Urbanist',
        ),
      ),
    ],
  );

  // .cmm-pe：底部双按钮（玻璃左「Entrar com código」+ 白右「Criar time」，
  // 132 + 8 + 132）。
  Widget _bottomButtons(AppLocalizations strings) {
    return Padding(
      padding: const EdgeInsets.only(top: 36),
      child: Row(
        children: [
          Expanded(
            child: _pillButton(
              label: strings.communityJoinWithCode,
              glass: true,
              onTap: () => _openNew(code: true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _pillButton(
              label: strings.communityCreateTeam,
              glass: false,
              onTap: _openNew,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillButton({
    required String label,
    required bool glass,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 132,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: glass ? CommunityStyle.glass : CommunityStyle.textBright,
          border: glass ? Border.all(color: CommunityStyle.strokeStrong) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: glass ? CommunityStyle.textBright : const Color(0xFF121418),
            fontSize: 13,
            fontWeight: glass ? FontWeight.w400 : FontWeight.w500,
            fontFamily: 'Urbanist',
          ),
        ),
      ),
    );
  }

  // ---- 弹层 ----

  void _openMenu() {
    final strings = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: CommunityStyle.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetItem(
              sheetContext,
              icon: Icons.groups_rounded,
              label: strings.communityCreateTeam,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openNew();
              },
            ),
            _sheetItem(
              sheetContext,
              icon: Icons.link_rounded,
              label: strings.communityJoinWithCode,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openNew(code: true);
              },
            ),
            _sheetItem(
              sheetContext,
              icon: Icons.insights_outlined,
              label: CommunitySummaryCopy.of(context).t('openSummary'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openGroupSummary();
              },
            ),
            _sheetItem(
              sheetContext,
              icon: Icons.flag_outlined,
              label: strings.communityConcluded,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openConcludedSheet();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openInvitations() async {
    var changed = false;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CommunityInvitationsPage(
          repository: _repo,
          invitations: _invitations,
          onChanged: () => changed = true,
        ),
      ),
    );
    if (mounted && changed) await _reload();
  }

  Future<void> _openChallengeSheet(CuratedChallenge challenge) async {
    if (challenge.accessState == 'locked') {
      await _showPremiumRequired();
      return;
    }
    try {
      challenge =
          challenge.enrollmentStatus == 'participating' &&
              challenge.accessState != 'locked'
          ? await _repo.syncChallengeWorkouts(challenge.id)
          : await _repo.challengeDetail(challenge.id);
      if (mounted && challenge.enrolled) {
        setState(
          () => _mine = [
            for (final entry in _mine)
              if (entry.id == challenge.id) challenge else entry,
          ],
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_premiumDenied(error, challenge)) {
        await _showPremiumRequired();
      } else {
        AppNotice.error(context, context.l10n.homeChallengeSaveError);
      }
      return;
    } catch (_) {
      if (!mounted) return;
      AppNotice.error(context, context.l10n.homeChallengeSaveError);
      return;
    }
    if (!mounted) return;
    final strings = context.l10n;
    final (label, color) = challenge.isCompleted
        ? (strings.communityConcluded, CommunityStyle.text72)
        : _seloHoje(challenge, strings);
    final done = challenge.today?.completed ?? false;
    final days = [...challenge.days];
    final current = days.indexWhere(
      (d) => d.dayNumber == challenge.today?.dayNumber,
    );
    if (current > 0) days.insert(0, days.removeAt(current));
    final count = days.where((day) => day.completed).length;
    final total = challenge.durationDays;
    String number(double value) =>
        value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1);
    String local(String pt, String en, String zh) =>
        switch (Localizations.localeOf(context).languageCode) {
          'zh' => zh,
          'en' => en,
          _ => pt,
        };
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: CommunityStyle.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                challenge.title,
                style: const TextStyle(
                  color: CommunityStyle.textBright,
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Urbanist',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                challenge.today != null
                    ? strings.communityDayOfTotal(
                        challenge.today!.dayNumber,
                        challenge.durationDays,
                      )
                    : strings.communityDurationDays(challenge.durationDays),
                style: const TextStyle(
                  color: CommunityStyle.text72,
                  fontSize: 13,
                  fontFamily: 'Urbanist',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.4,
                  fontFamily: 'Urbanist',
                ),
              ),
              if (challenge.enrolled && days.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        local('Meu progresso', 'My progress', '我的进度'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    Text(
                      '$count / $total',
                      style: const TextStyle(color: Color(0xff9ed5b5)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: total > 0 ? (count / total).clamp(0, 1) : 0,
                  minHeight: 5,
                  color: const Color(0xff9ed5b5),
                  backgroundColor: Colors.white12,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: days.length > 3 ? 230 : days.length * 78.0,
                  child: ListView.builder(
                    itemExtent: 78,
                    controller: null,
                    primary: false,
                    itemCount: days.length,
                    itemBuilder: (context, index) {
                      final day = days[index];
                      final active =
                          day.dayNumber == challenge.today?.dayNumber;
                      final unit = activityMetrics[day.metric]?.$4 ?? '';
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        tileColor: active ? Colors.white10 : null,
                        leading: Icon(
                          day.completed
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: day.completed
                              ? const Color(0xff9ed5b5)
                              : active
                              ? Colors.orange
                              : Colors.white38,
                        ),
                        title: Text(
                          '${active ? local("Hoje · ", "Today · ", "今天 · ") : ""}${local("Dia", "Day", "第")} ${day.dayNumber} · ${day.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          day.automatic && day.target != null
                              ? '${metricLabel(context, day.metric)} · ${number(day.value)} / ${number(day.target!)} $unit'
                              : day.action,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white60),
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (challenge.today != null &&
                  !challenge.isCompleted &&
                  challenge.today?.automatic != true) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: TextButton(
                    onPressed: done
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            _markDone(challenge);
                          },
                    style: TextButton.styleFrom(
                      backgroundColor: done
                          ? CommunityStyle.chip
                          : CommunityStyle.textBright,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      done
                          ? strings.communityDoneToday
                          : strings.communityMarkDay,
                      style: TextStyle(
                        color: done
                            ? CommunityStyle.text72
                            : const Color(0xFF121418),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Urbanist',
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openConcludedSheet() {
    final strings = context.l10n;
    final concluded = _mine.where((c) => c.isCompleted);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: CommunityStyle.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          children: [
            Text(
              strings.communityConcluded,
              style: const TextStyle(
                color: CommunityStyle.textBright,
                fontSize: 17,
                fontWeight: FontWeight.w500,
                fontFamily: 'Urbanist',
              ),
            ),
            const SizedBox(height: 8),
            for (final challenge in concluded)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.title,
                      style: const TextStyle(
                        color: CommunityStyle.textBright,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Urbanist',
                      ),
                    ),
                    Text(
                      strings.communityDurationDays(challenge.durationDays),
                      style: const TextStyle(
                        color: CommunityStyle.text72,
                        fontSize: 13,
                        fontFamily: 'Urbanist',
                      ),
                    ),
                  ],
                ),
              ),
            if (concluded.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  strings.communityConcludedEmpty,
                  style: const TextStyle(
                    color: CommunityStyle.text50,
                    fontSize: 13,
                    fontFamily: 'Urbanist',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sheetItem(
    BuildContext sheetContext, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, size: 20, color: CommunityStyle.text72),
      title: Text(
        label,
        style: const TextStyle(
          color: CommunityStyle.textBright,
          fontSize: 15,
          fontFamily: 'Urbanist',
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: CommunityStyle.text50,
      ),
    );
  }
}
