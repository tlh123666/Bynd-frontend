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
  bool _scrolled = false, _tabsHidden = false;
  double _lastOffset = 0;
  final Set<String> _joining = {};
  String t(String pt, String en, String zh) =>
      switch (Localizations.localeOf(context).languageCode) {
        'zh' => zh,
        'en' => en,
        _ => pt,
      };
  static const _text = Color(0xFFF4F5F7), _muted = Color(0x8CF4F5F7);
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
      final y = _scroll.offset.clamp(0.0, double.infinity);
      final delta = y - _lastOffset;
      final hidden = y < 120
          ? false
          : delta > 6
          ? true
          : delta < -6
          ? false
          : _tabsHidden;
      final scrolled = y > 8;
      if (hidden != _tabsHidden || scrolled != _scrolled) {
        setState(() {
          _tabsHidden = hidden;
          _scrolled = scrolled;
        });
      }
      if (delta.abs() > 6 || y < 120) _lastOffset = y;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pages.dispose();
    super.dispose();
  }

  void select(int index) {
    setState(() {
      _tab = index;
      _tabsHidden = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final headerHeight = top + 61;
    return Scaffold(
      backgroundColor: const Color(0xFF111519),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, .45, 1],
            colors: [Color(0xFF182026), Color(0xFF151B20), Color(0xFF111519)],
          ),
        ),
        child: Stack(
          children: [
            AppPullToRefresh(
              onRefresh: widget.onRefresh,
              child: ListView(
                key: const Key('community-home-scroll'),
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  top: headerHeight + 52,
                  bottom: 120 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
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
              child: Stack(
                children: [
                  if (_scrolled)
                    IgnorePointer(
                      // A ShaderMask/Opacity above this filter introduces an
                      // offscreen layer and isolates it from the scrolling list.
                      child: ClipRect(
                        child: BackdropFilter(
                          key: const Key('community-header-backdrop'),
                          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                          child: Container(
                            height: headerHeight + (_tabsHidden ? 20 : 52),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0, .6, 1],
                                colors: [
                                  Color(0xB8111519),
                                  Color(0x80111519),
                                  Color(0x00111519),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Column(
                    children: [
                      SizedBox(
                        height: headerHeight,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              top: top + 26,
                              left: 52,
                              right: 52,
                              child: Text(
                                context.l10n.community,
                                textAlign: TextAlign.center,
                                style: font(
                                  17,
                                  weight: FontWeight.w500,
                                ).copyWith(height: 20 / 17),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              top: top + 20,
                              child: SizedBox(
                                width: 44,
                                height: 34,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: IconButton(
                                        key: const Key(
                                          'community-notifications',
                                        ),
                                        tooltip: context.l10n.communityInvites,
                                        padding: EdgeInsets.zero,
                                        onPressed: widget.onInvitations,
                                        icon: const _CommunitySiteIcon(
                                          Icons.notifications_none_rounded,
                                          size: 22,
                                          color: Color(0xB8F4F5F7),
                                        ),
                                      ),
                                    ),
                                    if (widget.invitationCount > 0)
                                      Positioned(
                                        right: 7,
                                        top: 3,
                                        child: IgnorePointer(
                                          child: Container(
                                            height: 16,
                                            constraints: const BoxConstraints(
                                              minWidth: 16,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFF6900),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${widget.invitationCount}',
                                              textAlign: TextAlign.center,
                                              style: font(
                                                11,
                                                weight: FontWeight.w500,
                                              ).copyWith(height: 16 / 11),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IgnorePointer(
                        ignoring: _tabsHidden,
                        child: AnimatedSlide(
                          offset: _tabsHidden
                              ? const Offset(0, -30 / 52)
                              : Offset.zero,
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeInOut,
                          child: AnimatedOpacity(
                            opacity: _tabsHidden ? 0 : 1,
                            duration: const Duration(milliseconds: 320),
                            child: _tabs(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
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
      constraints: const BoxConstraints(maxWidth: 280),
      height: 52,
      padding: const EdgeInsets.all(4),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0x5714181E),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x1AFFFFFF), width: 1),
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
                        ? const Color(0x1FFFFFFF)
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
                            style: const TextStyle(color: Color(0xFFFF6900)),
                          ),
                      ],
                    ),
                    style: font(
                      13,
                      color: _tab == i ? _text : const Color(0x99F4F5F7),
                    ),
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
    const SizedBox(height: 46),
    _section(
      Icons.outlined_flag,
      t('Seus desafios', 'Your challenges', '你的挑战'),
      t('Ver todos', 'View all', '查看全部'),
      () => select(2),
    ),
    const SizedBox(height: 14),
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
        height: 141,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          itemCount: widget.challenges.where((c) => !c.isCompleted).length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) => _challenge(
            widget.challenges.where((c) => !c.isCompleted).elementAt(i),
          ),
        ),
      ),
    const SizedBox(height: 46),
    _section(
      Icons.emoji_events_outlined,
      t('Nos seus grupos', 'In your groups', '你的群组'),
      t('Ver grupos', 'View groups', '查看群组'),
      () => select(1),
    ),
    const SizedBox(height: 14),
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
        height: 344,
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
      const SizedBox(height: 14),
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
    padding: const EdgeInsets.only(left: 22, right: 20),
    child: Row(
      children: [
        _CommunitySiteIcon(icon, size: 18, color: const Color(0xB8F4F5F7)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: font(
              20,
              weight: FontWeight.w300,
            ).copyWith(height: 25 / 20, letterSpacing: -.2),
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 25),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            children: [
              Text(action, style: font(13, color: const Color(0xB8F4F5F7))),
              const SizedBox(width: 4),
              const _CommunitySiteIcon(
                Icons.chevron_right,
                size: 14,
                color: _muted,
              ),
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
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
        itemCount: people.length + widget.groups.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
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
              width: 74,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: group.unreadCount > 0
                            ? const Color(0xFFFF6900)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: CommunityAvatar(
                      name: member?.displayName ?? group.name,
                      avatarUrl: member?.avatarUrl ?? group.avatarUrl,
                      size: 58,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    member?.displayName ?? group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: font(13, color: const Color(0xB8F4F5F7)),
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
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: 168,
          height: 141,
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 13),
          color: const Color(0x5714181E),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _CommunitySiteIcon(
                    _challengeIcon(c),
                    size: 17,
                    color: const Color(0xB8F4F5F7),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: font(
                        13,
                        color: const Color(0xB8F4F5F7),
                      ).copyWith(height: 17 / 13),
                    ),
                  ),
                  const _CommunitySiteIcon(
                    Icons.chevron_right,
                    size: 14,
                    color: Color(0xB8F4F5F7),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text.rich(
                TextSpan(
                  text: '${c.completedDayCount}',
                  style: font(
                    30,
                    weight: FontWeight.w300,
                  ).copyWith(height: 33 / 30, letterSpacing: -.45),
                  children: [
                    TextSpan(
                      text: ' ${t('de', 'of', '/')} ${c.durationDays}',
                      style: font(13, color: const Color(0x80F4F5F7)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _todayLabel(c),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: font(
                  11,
                  color: c.today?.completed == true
                      ? const Color(0xFF8FD6AB)
                      : const Color(0xFFF1D98C),
                  weight: FontWeight.w500,
                ).copyWith(height: 13.2 / 11, letterSpacing: 1.54),
              ),
              const SizedBox(height: 3),
              Text(
                '${c.isSleep ? t('Noite', 'Night', '第') : t('Dia', 'Day', '第')} ${c.currentDayNumber}',
                style: font(
                  13,
                  color: const Color(0x80F4F5F7),
                ).copyWith(height: 16 / 13),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  IconData _challengeIcon(CuratedChallenge c) {
    if (c.isSleep) return Icons.bedtime_outlined;
    if (c.domain == 'body') {
      return Icons.directions_walk_outlined;
    }
    if ('${c.slug} ${c.title}'.toLowerCase().contains('alco')) {
      return Icons.wine_bar_outlined;
    }
    return Icons.outlined_flag;
  }

  String _todayLabel(CuratedChallenge c) {
    if (c.today?.completed == true) {
      return t('MARCADO HOJE', 'DONE TODAY', '今日已完成');
    }
    if (c.today?.checkedIn == true) {
      return t('NÃO CONTOU', 'NOT COUNTED', '未达成');
    }
    if (c.isSleep) {
      return t('ESTA NOITE', 'TONIGHT', '今晚');
    }
    return t('FALTA HOJE', 'PENDING TODAY', '今日待完成');
  }

  Widget _group(CommunityGroup g) {
    final goal = widget.goals[g.id];
    final entries = widget.rankings[g.id] ?? const <CommunityRankingEntry>[];
    final mine = entries.where((r) => r.isMe).firstOrNull;
    final visibleEntries = entries.take(4).toList();
    if (mine != null && !visibleEntries.contains(mine)) {
      visibleEntries[visibleEntries.length - 1] = mine;
    }
    return Container(
      key: ValueKey('community-card-${g.id}'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: const Border(top: BorderSide(color: Color(0x1AFFFFFF))),
        color: const Color(0x5714181E),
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
                  style: font(13, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _teamHeadline(g, goal, entries, mine),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: font(17).copyWith(height: 22 / 17),
          ),
          const SizedBox(height: 2),
          Text(
            goal == null
                ? t(
                    'Converse e acompanhe seu time',
                    'Keep up with your team',
                    '与群组保持联系',
                  )
                : goal.title,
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
                children: visibleEntries.map((r) {
                  final member = g.members
                      .where((m) => m.userId == r.userId)
                      .firstOrNull;
                  return Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: r.isMe
                            ? const Color(0x0FFFFFFF)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 18,
                            child: Text(
                              '${r.rank}',
                              style: font(17, color: _muted),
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
                            width: MediaQuery.sizeOf(context).width < 350
                                ? 40
                                : 70,
                            child: LinearProgressIndicator(
                              minHeight: 2,
                              value: (r.progressPercent / 100).clamp(0, 1),
                              backgroundColor: const Color(0xFF30363B),
                              color: r.isMe
                                  ? const Color(0xFFFF6900)
                                  : const Color(0xFFB3B7BA),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 58,
                            child: Text(
                              _rankingValue(r.currentValue, goal),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              style: font(17, weight: FontWeight.w300),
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
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 17),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                key: ValueKey('community-standings-${g.id}'),
                onPressed: () => _showStandings(g),
                child: Text(
                  '${t('Ver todos', 'View all', '查看全部')}  ›',
                  style: font(13, color: const Color(0xB8F4F5F7)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showStandings(CommunityGroup group) async {
    final entries =
        widget.rankings[group.id] ?? const <CommunityRankingEntry>[];
    final goal = widget.goals[group.id];
    final mine = entries.where((e) => e.isMe).firstOrNull;
    final openConversation = await showAppContentSheet<bool>(
      context,
      (sheetContext) => Column(
        children: [
          SizedBox(
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  group.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: font(17, weight: FontWeight.w500),
                ),
                Positioned(
                  left: 8,
                  child: IconButton(
                    key: const Key('community-standings-close'),
                    tooltip: MaterialLocalizations.of(
                      sheetContext,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close, size: 20, color: _text),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              key: const Key('community-standings-list'),
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              children: [
                Row(
                  children: [
                    CommunityAvatar(
                      name: group.name,
                      avatarUrl: group.avatarUrl,
                      size: 56,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _teamHeadline(group, goal, entries, mine),
                            style: font(17),
                          ),
                          if (goal != null)
                            Text(goal.title, style: font(13, color: _muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Divider(height: 1, color: Color(0x14FFFFFF)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      if (mine != null)
                        Expanded(
                          child: Text(
                            '${mine.rank}º ${t('de', 'of', '/')} ${entries.length}',
                            style: font(26, weight: FontWeight.w300),
                          ),
                        ),
                      if (goal?.endsAt != null)
                        Expanded(
                          child: Text(
                            _remaining(goal),
                            style: font(15, color: _muted),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0x14FFFFFF)),
                const SizedBox(height: 20),
                Text(
                  t('Placar do grupo', 'Group standings', '群组排行榜'),
                  style: font(13, color: _muted),
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  Text(
                    t('Sem resultados ainda', 'No results yet', '暂无成绩'),
                    style: font(14, color: _muted),
                  ),
                for (final entry in entries)
                  Container(
                    key: ValueKey('community-standings-row-${entry.userId}'),
                    height: 44,
                    decoration: BoxDecoration(
                      color: entry.isMe
                          ? const Color(0x0FFFFFFF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          child: Text(
                            '${entry.rank}',
                            style: font(17, color: _muted),
                          ),
                        ),
                        const SizedBox(width: 12),
                        CommunityAvatar(
                          name: entry.displayName,
                          avatarUrl: entry.avatarUrl,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            entry.isMe
                                ? t('Você', 'You', '你')
                                : entry.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: font(15),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 48,
                          child: LinearProgressIndicator(
                            minHeight: 2,
                            value: (entry.progressPercent / 100).clamp(0, 1),
                            color: entry.isMe
                                ? const Color(0xFFFF6900)
                                : const Color(0xB3F4F5F7),
                            backgroundColor: const Color(0x1AFFFFFF),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 58,
                          child: Text(
                            _rankingValue(entry.currentValue, goal),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            style: font(17, weight: FontWeight.w300),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(100, 48),
                      foregroundColor: _text,
                      side: const BorderSide(color: Color(0x1AFFFFFF)),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(t('Fechar', 'Close', '关闭'), style: font(13)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        backgroundColor: _text,
                        foregroundColor: const Color(0xFF111519),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        t('Abrir conversa', 'Open conversation', '打开群聊'),
                        style: font(13, color: const Color(0xFF111519)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (mounted && openConversation == true) widget.onGroup(group);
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
    if (['sleep', 'sleep_recovery'].contains(goal?.category) &&
        ['min', 'minutes', 'minutos'].contains(goal?.unit)) {
      final minutes = value.round();
      return '${minutes ~/ 60}h${(minutes % 60).toString().padLeft(2, '0')}';
    }
    return '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1)} ${goal?.unit ?? ''}';
  }

  Widget _recommendation(CuratedChallenge c) =>
      _challengeCoverCard(c, _ChallengeSection.open);
}

/// Paths copied from the SVG symbols in the live community HTML page.
class _CommunitySiteIcon extends StatelessWidget {
  const _CommunitySiteIcon(
    this.icon, {
    this.size = 18,
    this.color = const Color(0xB8F4F5F7),
  });
  final IconData icon;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final name = switch (icon) {
      Icons.notifications_none_rounded => 'sino',
      Icons.outlined_flag || Icons.flag_outlined => 'bandeira',
      Icons.emoji_events_outlined => 'trofeu',
      Icons.bedtime_outlined => 'lua',
      Icons.wine_bar_outlined => 'taca',
      Icons.directions_walk_outlined => 'anda',
      Icons.calendar_today_outlined => 'cal',
      Icons.check_circle_outline => 'certo',
      Icons.chevron_right || Icons.chevron_right_rounded => 'chev',
      _ => null,
    };
    return name == null
        ? Icon(icon, size: size, color: color)
        : AppSvgIcon(
            'assets/icons/site/community-$name.svg',
            size: size,
            color: color,
          );
  }
}
