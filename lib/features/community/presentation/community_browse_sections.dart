part of 'community_page.dart';

extension _CommunityBrowseSections on _CommunityHomeSurfaceState {
  List<Widget> _groupsContent() => [
    Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(
        children: [
          for (var i = 0; i < widget.groups.length; i++) ...[
            _conversationRow(widget.groups[i]),
            if (i + 1 < widget.groups.length)
              const Divider(height: 1, color: Color(0x14FFFFFF)),
          ],
          if (widget.groups.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Text(
                t(
                  'Crie um grupo ou entre com um convite.',
                  'Create a group or join with an invitation.',
                  '创建群组或通过邀请加入',
                ),
                style: font(14, color: _CommunityHomeSurfaceState._muted),
              ),
            ),
          const SizedBox(height: 40),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('community-create-group'),
                  onPressed: widget.onCreate,
                  icon: const Icon(Icons.add, size: 20),
                  label: Text(t('Criar grupo', 'Create group', '创建群组')),
                  style: FilledButton.styleFrom(
                    backgroundColor: _CommunityHomeSurfaceState._text,
                    foregroundColor: const Color(0xFF111519),
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: font(13, weight: FontWeight.w500),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('community-join-code'),
                  onPressed: widget.onCode,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _CommunityHomeSurfaceState._text,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    side: const BorderSide(color: Color(0xFF2D3338)),
                  ),
                  child: Text(
                    context.l10n.communityJoinWithCode,
                    style: font(13),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    ),
  ];

  Widget _conversationRow(CommunityGroup group) {
    final message = widget.previews[group.id];
    final goal = widget.goals[group.id];
    final names = group.members
        .map((m) => m.isMe ? t('você', 'you', '你') : m.displayName)
        .join(', ');
    final participants = names.isEmpty
        ? context.l10n.communityMemberCount(group.memberCount)
        : names;
    final detail = goal == null
        ? participants
        : '$participants · ${goal.title}';
    final preview = message == null
        ? (group.description.isNotEmpty
              ? group.description
              : t('Nenhuma mensagem ainda', 'No messages yet', '暂无消息'))
        : message.isRecalled
        ? t('Mensagem apagada', 'Message deleted', '消息已撤回')
        : '${message.isMine ? t('Você', 'You', '你') : message.authorDisplayName}: ${message.content.replaceAll('\n', ' ')}';
    final date = message?.createdAt.toLocal();
    final time = date == null
        ? ''
        : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    final accent = group.unreadCount > 0
        ? const Color(0xFFFF6900)
        : _CommunityHomeSurfaceState._muted;
    return InkWell(
      key: ValueKey('community-conversation-${group.id}'),
      onTap: () => widget.onGroup(group),
      onLongPress: widget.onMenu,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CommunityAvatar(
              name: group.name,
              avatarUrl: group.avatarUrl,
              size: 52,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: font(15).copyWith(height: 20 / 15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(time, style: font(13, color: accent)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: font(
                            13,
                            color: _CommunityHomeSurfaceState._muted,
                          ),
                        ),
                      ),
                      if (group.unreadCount > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 10),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                          ),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF6900),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${group.unreadCount}',
                            textAlign: TextAlign.center,
                            style: font(11),
                          ),
                        ),
                      if (group.messageMuted && group.unreadCount == 0)
                        const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.notifications_off_outlined,
                            size: 14,
                            color: _CommunityHomeSurfaceState._muted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: font(11, color: const Color(0xFF797E82)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _challengesContent() {
    final participating = widget.challenges
        .where((c) => !c.isCompleted)
        .toList();
    final completed = widget.challenges.where((c) => c.isCompleted).toList();
    return [
      _challengeHeading(
        Icons.check_circle_outline,
        t('Participando', 'Participating', '参与中'),
        '${participating.length} ${t('desafios', 'challenges', '个挑战')}',
      ),
      if (participating.isEmpty)
        _challengeEmpty(
          t(
            'Você ainda não participa de nenhum desafio.',
            'You have not joined a challenge yet.',
            '你还没有参与挑战',
          ),
        ),
      ...participating.map(
        (c) => _challengeCoverCard(c, _ChallengeSection.participating),
      ),
      const SizedBox(height: 46),
      _challengeHeading(
        Icons.calendar_today_outlined,
        t('Abertos', 'Open', '开放挑战'),
        widget.recommendations.isEmpty
            ? ''
            : t('para começar', 'ready to join', '可参与'),
      ),
      if (widget.recommendations.isEmpty)
        _challengeEmpty(
          t(
            'Novos desafios aparecem aqui.',
            'New challenges appear here.',
            '新挑战将显示在这里',
          ),
        ),
      ...widget.recommendations.map(
        (c) => _challengeCoverCard(c, _ChallengeSection.open),
      ),
      const SizedBox(height: 46),
      _challengeHeading(
        Icons.emoji_events_outlined,
        t('Concluídos', 'Completed', '已完成'),
        '${completed.length} ${t('desafios', 'challenges', '个挑战')}',
      ),
      if (completed.isEmpty)
        _challengeEmpty(
          t(
            'Os desafios que você terminar aparecem aqui.',
            'Finished challenges appear here.',
            '完成的挑战将显示在这里',
          ),
        ),
      ...completed.map(
        (c) => _challengeCoverCard(c, _ChallengeSection.completed),
      ),
    ];
  }

  Widget _challengeHeading(IconData icon, String title, String detail) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 20, 14),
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
                ).copyWith(height: 25 / 20),
              ),
            ),
            const SizedBox(width: 8),
            Text(detail, style: font(13, color: const Color(0xB8F4F5F7))),
          ],
        ),
      );
  Widget _challengeEmpty(String message) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
    child: Text(
      message,
      style: font(14, color: _CommunityHomeSurfaceState._muted),
    ),
  );

  String _challengeAsset(CuratedChallenge challenge) {
    final key = '${challenge.domain} ${challenge.slug} ${challenge.title}'
        .toLowerCase();
    if (key.contains('sleep') || key.contains('sono')) {
      return 'assets/images/community/sleep.webp';
    }
    if (key.contains('alco') ||
        key.contains('recovery') ||
        key.contains('recuper')) {
      return 'assets/images/community/water.webp';
    }
    if (key.contains('resp') ||
        key.contains('stress') ||
        key.contains('mente')) {
      return 'assets/images/resp-colinas.webp';
    }
    return 'assets/images/community/road.webp';
  }

  Widget _challengeCoverCard(
    CuratedChallenge challenge,
    _ChallengeSection section,
  ) {
    final done = section == _ChallengeSection.completed;
    final open = section == _ChallengeSection.open;
    final cover = challenge.coverUrl == null
        ? null
        : Uri.tryParse(challenge.coverUrl!);
    final networkCover =
        cover != null &&
        (cover.scheme == 'https' || cover.scheme == 'http') &&
        cover.host.isNotEmpty;
    final unit = challenge.isSleep
        ? t('noites', 'nights', '晚')
        : t('dias', 'days', '天');
    final date =
        challenge.completedAt ??
        challenge.availableUntil ??
        (challenge.startedAt?.add(Duration(days: challenge.durationDays)));
    final kicker = done
        ? '${t('ENCERRADO', 'ENDED', '已结束')}${date == null ? '' : ' · ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}'}'
        : '${challenge.expertName.isEmpty ? t('DESAFIO', 'CHALLENGE', '挑战') : challenge.expertName.toUpperCase()} · ${challenge.durationDays} ${unit.toUpperCase()}';
    final progress = open
        ? (challenge.participantCount == null
              ? '${challenge.durationDays} $unit'
              : '${challenge.participantCount} ${t('pessoas', 'people', '人参与')}')
        : done
        ? '${challenge.completedDayCount} ${t('de', 'of', '/')} ${challenge.durationDays} $unit'
        : '${challenge.isSleep ? t('Noite', 'Night', '第') : t('Dia', 'Day', '第')} ${challenge.currentDayNumber} ${t('de', 'of', '/')} ${challenge.durationDays}';
    final label = open
        ? t('Participar', 'Join', '参与')
        : done
        ? t('Resultado', 'Result', '结果')
        : t('Ver', 'View', '查看');
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image(
                image: networkCover
                    ? NetworkImage(challenge.coverUrl!)
                    : AssetImage(_challengeAsset(challenge)) as ImageProvider,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Image.asset(_challengeAsset(challenge), fit: BoxFit.cover),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x9A111519),
                      Color(0x73111519),
                      Color(0xDB111519),
                    ],
                  ),
                  border: const Border(
                    top: BorderSide(color: Color(0x1AFFFFFF)),
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 188),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kicker,
                      style: font(
                        11,
                        color: const Color(0xB8F4F5F7),
                      ).copyWith(letterSpacing: 1.54),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      challenge.title,
                      style: font(17).copyWith(height: 22 / 17),
                    ),
                    const SizedBox(height: 6),
                    if (challenge.summary.isNotEmpty)
                      Text(
                        challenge.summary,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: font(
                          13,
                          color: const Color(0xB8F4F5F7),
                        ).copyWith(height: 18 / 13),
                      ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            progress,
                            style: font(13, color: const Color(0xB8F4F5F7)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          key: ValueKey(
                            'community-challenge-action-${challenge.id}',
                          ),
                          onPressed: _joining.contains(challenge.id)
                              ? null
                              : () => open
                                    ? _joinChallenge(challenge)
                                    : widget.onChallenge(challenge),
                          style: FilledButton.styleFrom(
                            backgroundColor: _CommunityHomeSurfaceState._text,
                            foregroundColor: const Color(0xFF111519),
                            minimumSize: const Size(124, 48),
                            textStyle: font(13, weight: FontWeight.w500),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                          ),
                          child: Text(
                            _joining.contains(challenge.id) ? '…' : label,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ChallengeSection { participating, open, completed }
