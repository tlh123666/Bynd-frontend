part of 'community_page.dart';

/// The shell owns the floating bottom navigation. This page scrolls underneath
/// it and reserves enough space to reach the last card with either system inset.
class _CommunityHomeSurface extends StatefulWidget {
  const _CommunityHomeSurface({
    required this.loading,
    required this.error,
    required this.groups,
    required this.challenges,
    required this.recommendations,
    required this.goals,
    required this.rankings,
    required this.previews,
    required this.onCreate,
    required this.onCode,
    required this.invitationCount,
    required this.onRefresh,
    required this.onInvitations,
    required this.onMenu,
    required this.onGroup,
    required this.onChallenge,
    required this.onJoin,
    required this.groupRows,
    required this.challengeRows,
  });
  final bool loading;
  final String? error;
  final List<CommunityGroup> groups;
  final List<CuratedChallenge> challenges, recommendations;
  final Map<String, CommunityGoal?> goals;
  final Map<String, List<CommunityRankingEntry>> rankings;
  final Map<String, CommunityMessage?> previews;
  final VoidCallback onCreate, onCode;
  final int invitationCount;
  final Future<void> Function() onRefresh;
  final VoidCallback onInvitations, onMenu;
  final ValueChanged<CommunityGroup> onGroup;
  final ValueChanged<CuratedChallenge> onChallenge;
  final Future<void> Function(CuratedChallenge) onJoin;
  final List<Widget> groupRows, challengeRows;
  @override
  State<_CommunityHomeSurface> createState() => _CommunityHomeSurfaceState();
}

class _CommunityHomeSurfaceState extends State<_CommunityHomeSurface> {
  final _scroll = ScrollController();
  final _pages = PageController(viewportFraction: .90);
  int _tab = 0, _page = 0;
  bool _scrolled = false;
  final Set<String> _joining = {};
  String t(String pt, String en, String zh) =>
      switch (Localizations.localeOf(context).languageCode) {
        'zh' => zh,
        'en' => en,
        _ => pt,
      };
  static const _text = Color(0xFFF4F5F7), _muted = Color(0xFF93979A);
  TextStyle font(
    double size, {
    Color color = _text,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Urbanist',
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.3,
  );
  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final next = _scroll.offset > 8;
      if (next != _scrolled) setState(() => _scrolled = next);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pages.dispose();
    super.dispose();
  }

  void select(int index) {
    setState(() => _tab = index);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: const Color(0xFF111519),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1B2227), Color(0xFF161B1F), Color(0xFF101417)],
          ),
        ),
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: widget.onRefresh,
              child: ListView(
                key: const Key('community-home-scroll'),
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  top: top + 64,
                  bottom: 124 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  if (_tab == 0) _tabs() else const SizedBox(height: 60),
                  if (widget.loading &&
                      widget.groups.isEmpty &&
                      widget.challenges.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: AppLoadingIndicator()),
                    )
                  else if (widget.error != null &&
                      widget.groups.isEmpty &&
                      widget.challenges.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            t(
                              'Não foi possível carregar a comunidade.',
                              'Could not load community.',
                              '暂时无法加载社区',
                            ),
                            style: font(15),
                          ),
                          TextButton(
                            onPressed: widget.onRefresh,
                            child: Text(t('Tentar novamente', 'Retry', '重试')),
                          ),
                        ],
                      ),
                    )
                  else if (_tab == 0)
                    ..._forYou()
                  else if (_tab == 1)
                    ..._groupsContent()
                  else
                    ..._challengesContent(),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: _scrolled ? 18 : 0,
                    sigmaY: _scrolled ? 18 : 0,
                  ),
                  child: Container(
                    padding: EdgeInsets.only(top: top),
                    height: top + (_tab == 0 ? 64 : 124),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _scrolled
                            ? [
                                const Color(0xEB192025),
                                const Color(0xB3181E23),
                                const Color(0x00181E23),
                              ]
                            : [Colors.transparent, Colors.transparent],
                      ),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 64,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                context.l10n.community,
                                style: font(18, weight: FontWeight.w500),
                              ),
                              Positioned(
                                right: 16,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    IconButton(
                                      key: const Key('community-notifications'),
                                      tooltip: context.l10n.communityInvites,
                                      onPressed: widget.onInvitations,
                                      icon: const Icon(
                                        Icons.notifications_none_rounded,
                                        size: 24,
                                        color: Color(0xFFB5B8BB),
                                      ),
                                    ),
                                    if (widget.invitationCount > 0)
                                      Positioned(
                                        right: 2,
                                        top: 2,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          constraints: const BoxConstraints(
                                            minWidth: 18,
                                            minHeight: 18,
                                          ),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFEE742C),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '${widget.invitationCount}',
                                            textAlign: TextAlign.center,
                                            style: font(11),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_tab != 0) _tabs(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _joinChallenge(CuratedChallenge challenge) async {
    if (_joining.contains(challenge.id)) return;
    setState(() => _joining.add(challenge.id));
    try {
      await widget.onJoin(challenge);
    } finally {
      if (mounted) setState(() => _joining.remove(challenge.id));
    }
  }

  Widget _tabs() => Center(
    child: Container(
      key: const Key('community-home-tabs'),
      width: 280,
      height: 44,
      padding: const EdgeInsets.all(4),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0x99131920),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF2D343B), width: 1.3),
      ),
      child: Row(
        children: List.generate(
          3,
          (i) => Expanded(
            child: Semantics(
              selected: _tab == i,
              child: GestureDetector(
                key: ValueKey('community-tab-$i'),
                onTap: () => select(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tab == i
                        ? const Color(0xFF31373D)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: [
                        t('Para você', 'For you', '为你推荐'),
                        t('Grupos', 'Groups', '群组'),
                        t('Desafios', 'Challenges', '挑战'),
                      ][i],
                      children: [
                        if (i == 1 && widget.groups.isNotEmpty)
                          TextSpan(
                            text: '  ${widget.groups.length}',
                            style: const TextStyle(color: Color(0xFFEE742C)),
                          ),
                      ],
                    ),
                    style: font(14, color: _tab == i ? _text : _muted),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  List<Widget> _forYou() => [
    _people(),
    const SizedBox(height: 40),
    _section(
      Icons.outlined_flag,
      t('Seus desafios', 'Your challenges', '你的挑战'),
      t('Ver todos', 'View all', '查看全部'),
      () => select(2),
    ),
    const SizedBox(height: 20),
    if (widget.challenges.where((c) => !c.isCompleted).isEmpty)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Text(
          t(
            'Escolha um desafio para começar.',
            'Choose a challenge to get started.',
            '选择一个挑战开始吧',
          ),
          style: font(14, color: _muted),
        ),
      )
    else
      SizedBox(
        height: 120,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: widget.challenges.where((c) => !c.isCompleted).length,
          separatorBuilder: (_, _) => const SizedBox(width: 18),
          itemBuilder: (_, i) => _challenge(
            widget.challenges.where((c) => !c.isCompleted).elementAt(i),
          ),
        ),
      ),
    const SizedBox(height: 42),
    _section(
      Icons.emoji_events_outlined,
      t('Nos seus grupos', 'In your groups', '你的群组'),
      t('Ver grupos', 'View groups', '查看群组'),
      () => select(1),
    ),
    const SizedBox(height: 16),
    if (widget.groups.isEmpty)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            Text(
              t(
                'Crie um time ou entre com um convite.',
                'Create a team or join with an invitation.',
                '创建群组或接受邀请加入',
              ),
              style: font(14, color: _muted),
            ),
            const SizedBox(height: 18),
            ...widget.groupRows,
          ],
        ),
      )
    else ...[
      SizedBox(
        height: 346,
        child: PageView.builder(
          key: const Key('community-group-carousel'),
          controller: _pages,
          padEnds: false,
          itemCount: widget.groups.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.only(left: 8, right: 0),
            child: _group(widget.groups[i]),
          ),
        ),
      ),
      const SizedBox(height: 18),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          widget.groups.length,
          (i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => _pages.animateToPage(
                i,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 6,
                width: i == _page ? 20 : 6,
                decoration: BoxDecoration(
                  color: i == _page ? _text : const Color(0xFF4A4F53),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
    const SizedBox(height: 24),
    ...widget.recommendations.take(1).map(_recommendation),
  ];
  Widget _section(
    IconData icon,
    String title,
    String action,
    VoidCallback onTap,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFFB5B8BB)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, style: font(20, weight: FontWeight.w300)),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 36),
          ),
          child: Row(
            children: [
              Text(action, style: font(13, color: const Color(0xFFB5B8BB))),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 16, color: _muted),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _people() {
    final members = <String, CommunityMember>{};
    for (final g in widget.groups) {
      for (final m in g.members) {
        members[m.userId] = m;
      }
    }
    final people = members.values.toList()
      ..sort(
        (a, b) => a.isMe == b.isMe
            ? 0
            : a.isMe
            ? -1
            : 1,
      );
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: people.length + widget.groups.length,
        separatorBuilder: (_, _) => const SizedBox(width: 18),
        itemBuilder: (_, i) {
          final member = i < people.length ? people[i] : null;
          final group = member == null
              ? widget.groups[i - people.length]
              : widget.groups.firstWhere(
                  (g) => g.members.any((m) => m.userId == member.userId),
                );
          // A ring represents a real unread conversation, never a fabricated story.
          return GestureDetector(
            onTap: () => widget.onGroup(group),
            child: SizedBox(
              width: 64,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: group.unreadCount > 0
                            ? const Color(0xFFEF792D)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: CommunityAvatar(
                      name: member?.displayName ?? group.name,
                      avatarUrl: member?.avatarUrl ?? group.avatarUrl,
                      size: 54,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    member?.displayName ?? group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: font(13, color: const Color(0xFFB5B8BB)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _challenge(CuratedChallenge c) => GestureDetector(
    onTap: () => widget.onChallenge(c),
    child: SizedBox(
      width: (MediaQuery.sizeOf(context).width - 66) / 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                c.domain == 'sleep'
                    ? Icons.bedtime_outlined
                    : Icons.wine_bar_outlined,
                size: 17,
                color: _muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  c.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: font(14, color: const Color(0xFFB5B8BB)),
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: _muted),
            ],
          ),
          const SizedBox(height: 18),
          Text.rich(
            TextSpan(
              text: '${c.completedDayCount}',
              style: font(30, weight: FontWeight.w300),
              children: [
                TextSpan(
                  text: ' ${t('de', 'of', '/')} ${c.durationDays}',
                  style: font(14, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            c.today?.completed == true
                ? t('MARCADO HOJE', 'DONE TODAY', '今日已完成')
                : t('FALTA HOJE', 'PENDING TODAY', '今日待完成'),
            style: font(11, color: const Color(0xFFE5D17D)),
          ),
          const SizedBox(height: 4),
          Text(
            '${t('Dia', 'Day', '第')} ${c.today?.dayNumber ?? 1}',
            style: font(13, color: _muted),
          ),
        ],
      ),
    ),
  );
  Widget _group(CommunityGroup g) {
    final goal = widget.goals[g.id];
    final entries = widget.rankings[g.id] ?? const <CommunityRankingEntry>[];
    final mine = entries.where((r) => r.isMe).firstOrNull;
    return Container(
      key: ValueKey('community-card-${g.id}'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2D3338)),
        color: const Color(0x15161C21),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => widget.onGroup(g),
            child: Row(
              children: [
                CommunityAvatar(name: g.name, avatarUrl: g.avatarUrl, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    g.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: font(15),
                  ),
                ),
                Text(
                  mine == null
                      ? context.l10n.communityMemberCount(g.memberCount)
                      : '${t('você', 'you', '你')} · ${mine.rank}º ${t('de', 'of', '/')} ${entries.length}',
                  style: font(12, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _teamHeadline(g, goal, entries, mine),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: font(18),
          ),
          const SizedBox(height: 4),
          Text(
            goal == null
                ? t(
                    'Converse e acompanhe seu time',
                    'Keep up with your team',
                    '与群组保持联系',
                  )
                : '${goal.teamProgressPercent.toStringAsFixed(0)}% · ${goal.participatingCount} ${t('participantes', 'participants', '人参与')}',
            style: font(13, color: _muted),
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            Expanded(
              child: Center(
                child: Text(
                  t(
                    'Os resultados aparecem aqui quando disponíveis.',
                    'Results appear here when available.',
                    '有可用数据时将在这里显示成绩',
                  ),
                  textAlign: TextAlign.center,
                  style: font(14, color: _muted),
                ),
              ),
            )
          else
            Expanded(
              child: Column(
                children: entries.take(4).map((r) {
                  final member = g.members
                      .where((m) => m.userId == r.userId)
                      .firstOrNull;
                  return Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: r.isMe
                            ? const Color(0xFF252A2F)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '${r.rank}',
                              style: font(16, color: _muted),
                            ),
                          ),
                          CommunityAvatar(
                            name: r.displayName,
                            avatarUrl: r.avatarUrl ?? member?.avatarUrl,
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              r.isMe ? t('Você', 'You', '你') : r.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: font(15),
                            ),
                          ),
                          SizedBox(
                            width: 52,
                            child: LinearProgressIndicator(
                              minHeight: 2,
                              value: (r.progressPercent / 100).clamp(0, 1),
                              backgroundColor: const Color(0xFF30363B),
                              color: r.isMe
                                  ? const Color(0xFFEE742C)
                                  : const Color(0xFFB3B7BA),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 54,
                            child: Text(
                              _rankingValue(r.currentValue, goal),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              style: font(13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFF2A3035)),
          Row(
            children: [
              Expanded(
                child: Text(_remaining(goal), style: font(13, color: _muted)),
              ),
              TextButton(
                onPressed: () => widget.onGroup(g),
                child: Text(
                  '${t('Ver todos', 'View all', '查看全部')}  ›',
                  style: font(13, color: const Color(0xFFB5B8BB)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _teamHeadline(
    CommunityGroup group,
    CommunityGoal? goal,
    List<CommunityRankingEntry> entries,
    CommunityRankingEntry? mine,
  ) {
    if (mine != null && mine.rank > 1) {
      final ahead = entries.where((r) => r.rank == mine.rank - 1).firstOrNull;
      if (ahead != null && ahead.currentValue > mine.currentValue) {
        final difference = ahead.currentValue - mine.currentValue;
        final value =
            '${difference.toStringAsFixed(difference == difference.roundToDouble() ? 0 : 1)} ${goal?.unit ?? ''}'
                .trim();
        return t(
          '${ahead.displayName} está $value na sua frente',
          '${ahead.displayName} is $value ahead of you',
          '${ahead.displayName} 领先你 $value',
        );
      }
    }
    return goal?.title ?? group.name;
  }

  String _remaining(CommunityGoal? goal) {
    if (goal?.endsAt == null) return '';
    final end = goal!.endsAt!.toLocal();
    final now = DateTime.now();
    final days = DateTime(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (days < 0) return t('Concluído', 'Ended', '已结束');
    if (days == 0) return t('Termina hoje', 'Ends today', '今天结束');
    return t('faltam $days dias', '$days days left', '还剩 $days 天');
  }

  String _rankingValue(double value, CommunityGoal? goal) {
    if (goal?.category == 'sleep' &&
        ['min', 'minutes', 'minutos'].contains(goal?.unit)) {
      final minutes = value.round();
      return '${minutes ~/ 60}h${(minutes % 60).toString().padLeft(2, '0')}';
    }
    return '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1)} ${goal?.unit ?? ''}';
  }

  Widget _recommendation(CuratedChallenge c) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
    child: Container(
      padding: const EdgeInsets.all(18),
      constraints: const BoxConstraints(minHeight: 186),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: const DecorationImage(
          image: AssetImage('assets/images/mapa-noite-azul.webp'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Color(0x750A141F), BlendMode.darken),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t('DESAFIO · BYND', 'CHALLENGE · BYND', 'BYND 挑战'),
            style: font(11, color: const Color(0xFFB5B8BB)),
          ),
          const SizedBox(height: 8),
          Text(c.title, style: font(18)),
          const SizedBox(height: 8),
          Text(
            c.summary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: font(14, color: const Color(0xFFB5B8BB)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${c.durationDays} ${t('dias', 'days', '天')}',
                  style: font(13, color: const Color(0xFFB5B8BB)),
                ),
              ),
              FilledButton(
                onPressed: _joining.contains(c.id)
                    ? null
                    : () async {
                        setState(() => _joining.add(c.id));
                        try {
                          await widget.onJoin(c);
                        } finally {
                          if (mounted) setState(() => _joining.remove(c.id));
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: _text,
                  foregroundColor: const Color(0xFF111519),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                ),
                child: Text(
                  t('Participar', 'Join', '参与'),
                  style: font(14, color: const Color(0xFF111519)),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
