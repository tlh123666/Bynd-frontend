import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../design_system/design_system.dart';
import '../../../core/storage/account_cache.dart';
import '../data/remote_community_repository.dart';
import '../domain/community_story.dart';
import 'community_avatar.dart';
import 'story_visual.dart';

/// Timeline, hold-to-pause, tap navigation and chart timings match comunidade.js.
class CommunityStoryViewer extends StatefulWidget {
  const CommunityStoryViewer({
    super.key,
    required this.stories,
    required this.initialStory,
    required this.repository,
    this.viewerSnapshot = const {},
    this.onViewed,
  });
  final ValueChanged<String>? onViewed;
  final List<CommunityStory> stories;
  final CommunityStory initialStory;
  final RemoteCommunityRepository repository;
  final Map<String, dynamic> viewerSnapshot;
  @override
  State<CommunityStoryViewer> createState() => _CommunityStoryViewerState();
}

class _CommunityStoryViewerState extends State<CommunityStoryViewer>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && !_closing) _next();
    });
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final List<CommunityStory> _items;
  final _cache = AccountCache('community.story-seen.v1');
  final Map<String, bool> _likes = {};
  final Set<String> _viewed = {};
  int _index = 0, _direction = 1;
  bool _closing = false, _modal = false, _foreground = true, _busyLike = false;
  Timer? _seenTimer;
  CommunityStory get _story => _items[_index];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _items = [];
    final authors = <String, List<CommunityStory>>{};
    for (final story in widget.stories.where(
      (s) => !s.isMine && !s.isExpired,
    )) {
      (authors[story.authorKey] ??= []).add(story);
    }
    final groups = authors.values.toList()
      ..sort((a, b) {
        final x = a.every((s) => s.viewed), y = b.every((s) => s.viewed);
        if (x != y) return x ? 1 : -1;
        return b.first.createdAt.compareTo(a.first.createdAt);
      });
    for (final group in groups) {
      group.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      for (final story in group) {
        _items.add(story);
        final comparison = _comparison(story, widget.viewerSnapshot);
        if (comparison != null) _items.add(comparison);
      }
    }
    _index = _items.indexWhere(
      (s) => s.authorKey == widget.initialStory.authorKey && !s.viewed,
    );
    if (_index < 0) {
      _index = _items.indexWhere(
        (s) => s.authorKey == widget.initialStory.authorKey,
      );
    }
    if (_index < 0) _index = 0;
    if (_items.isNotEmpty) _start();
  }

  CommunityStory? _comparison(CommunityStory story, Map<String, dynamic> own) {
    if (story.isGroup ||
        story.isMine ||
        story.hideNumbers ||
        !['sleep', 'steps'].contains(story.kind)) {
      return null;
    }
    final key = story.kind == 'sleep' ? 'sleepMinutes' : 'steps';
    final author = (story.payload['week'] as List? ?? [])
        .whereType<Map>()
        .toList();
    final viewer = {
      for (final row in (own['week'] as List? ?? []).whereType<Map>())
        '${row['date']}': row[key],
    };
    final pairs = author
        .where((r) => r[key] is num && viewer['${r['date']}'] is num)
        .toList();
    if (pairs.length < 2) return null;
    final a = pairs.map((r) => (r[key] as num).toDouble()).toList(),
        b = pairs
            .map((r) => (viewer['${r['date']}'] as num).toDouble())
            .toList();
    final delta =
        a.reduce((x, y) => x + y) / a.length -
        b.reduce((x, y) => x + y) / b.length;
    return CommunityStory(
      id: story.id,
      authorUserId: story.authorUserId,
      authorName: story.authorName,
      avatarUrl: story.avatarUrl,
      groupId: story.groupId,
      groupName: story.groupName,
      kind: 'comparison',
      template: 'comparison',
      caption: story.caption,
      payload: {
        'authorSeries': a,
        'viewerSeries': b,
        'delta': delta,
        'metric': story.kind,
        'dates': pairs.map((r) => r['date']).toList(),
      },
      createdAt: story.createdAt,
      expiresAt: story.expiresAt,
      viewed: story.viewed,
      likedByMe: story.likedByMe,
      likeCount: story.likeCount,
    );
  }

  void _start() {
    _seenTimer?.cancel();
    _clock.duration = Duration(
      seconds: _story.isGroup || _story.kind == 'comparison' ? 9 : 8,
    );
    _clock.forward(from: 0);
    _reveal.forward(from: 0);
    final story = _story;
    _seenTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted || _story.seenKey != story.seenKey || !_foreground) return;
      if (_viewed.add(story.seenKey)) widget.onViewed?.call(story.seenKey);
      unawaited(_cache.merge({story.seenKey: true}));
      unawaited(widget.repository.viewStory(story.id).catchError((_) {}));
    });
  }

  void _pause() {
    _clock.stop();
    _reveal.stop();
  }

  void _resume() {
    if (!_modal && _foreground && !_closing) {
      _clock.forward();
      _reveal.forward();
    }
  }

  void _next() {
    if (_index + 1 >= _items.length) {
      _close();
      return;
    }
    setState(() {
      _index++;
      _direction = 1;
    });
    _start();
  }

  void _previous() {
    if (_index == 0) {
      _start();
      return;
    }
    setState(() {
      _index--;
      _direction = -1;
    });
    _start();
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    _pause();
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(_viewed.toList());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _resume();
    } else {
      _pause();
    }
  }

  @override
  void dispose() {
    _seenTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    _reveal.dispose();
    super.dispose();
  }

  Future<void> _like() async {
    if (_busyLike) return;
    final story = _story;
    final before = _likes[story.id] ?? story.likedByMe;
    setState(() => _busyLike = true);
    try {
      final result = await widget.repository.likeStory(story.id, !before);
      if (mounted) {
        setState(() => _likes[story.id] = result['likedByMe'] == true);
      }
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    } finally {
      if (mounted) setState(() => _busyLike = false);
    }
  }

  Future<void> _reply({String initial = ''}) async {
    if (_modal) return;
    _pause();
    _modal = true;
    final story = _story;
    await AppFrostedModalSheet.show<void>(
      context,
      waitForExit: true,
      constrainContentHeight: true,
      builder: (_) => _StoryReplyForm(
        story: story,
        initial: initial,
        repository: widget.repository,
      ),
    );
    _modal = false;
    if (mounted) _resume();
  }

  Future<void> _reactions() async {
    _pause();
    _modal = true;
    final story = _story;
    final reaction = await AppFrostedModalSheet.show<String>(
      context,
      waitForExit: true,
      builder: (c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          children: [
            for (final emoji in ['❤️', '👏', '🔥', '💪'])
              TextButton(
                onPressed: () => Navigator.pop(c, emoji),
                child: Text(emoji, style: const TextStyle(fontSize: 30)),
              ),
          ],
        ),
      ),
    );
    if (reaction != null) {
      try {
        await widget.repository.replyStory(story.id, reaction);
        if (mounted) {
          AppNotice.success(context, 'Enviado no grupo ${story.groupName}');
        }
      } catch (error) {
        if (mounted) AppNotice.error(context, error.toString());
      }
    }
    _modal = false;
    if (mounted) _resume();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFF111317),
        body: Center(child: Text('Nenhum story disponível.')),
      );
    }
    final story = _story;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final authors = _items
        .where((s) => s.authorKey == story.authorKey)
        .toList();
    final position = authors.indexOf(story);
    final liked = _likes[story.id] ?? story.likedByMe;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF111317),
        body: Listener(
          onPointerDown: (_) => _pause(),
          onPointerUp: (_) => _resume(),
          onPointerCancel: (_) => _resume(),
          child: GestureDetector(
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) > 150) {
                _close();
              } else {
                _resume();
              }
            },
            onHorizontalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < -120) {
                _next();
              } else if ((details.primaryVelocity ?? 0) > 120) {
                _previous();
              } else {
                _resume();
              }
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onTapUp: (d) {
                      if (d.localPosition.dx <
                          MediaQuery.sizeOf(context).width * .35) {
                        _previous();
                      } else {
                        _next();
                      }
                    },
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 450),
                      transitionBuilder: (child, animation) => SlideTransition(
                        position:
                            Tween(
                              begin: Offset(_direction * .12, 0),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: AnimatedBuilder(
                        key: ValueKey('${story.seenKey}:${story.kind}'),
                        animation: _reveal,
                        builder: (_, _) => StoryVisual(
                          story: story,
                          progress: _reveal.value,
                          onChallenge: () =>
                              _reply(initial: 'Revanche · 7 dias'),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: top + 21,
                  left: 16,
                  right: 16,
                  child: AnimatedBuilder(
                    animation: _clock,
                    builder: (_, _) => Row(
                      children: [
                        for (var i = 0; i < authors.length; i++)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: i + 1 == authors.length ? 0 : 4,
                              ),
                              child: LinearProgressIndicator(
                                value: i < position
                                    ? 1
                                    : i == position
                                    ? _clock.value
                                    : 0,
                                minHeight: 2,
                                backgroundColor: const Color(0x44FFFFFF),
                                color: storyWhite,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: top + 33,
                  left: 16,
                  right: 10,
                  child: Row(
                    children: [
                      if (story.isGroup)
                        const SizedBox(
                          width: 26,
                          child: Icon(
                            Icons.auto_awesome_outlined,
                            size: 18,
                            color: storyWhite,
                          ),
                        )
                      else
                        CommunityAvatar(
                          name: story.authorName,
                          avatarUrl: story.avatarUrl,
                          size: 32,
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              story.authorName,
                              style: storyFont(14, weight: FontWeight.w500),
                            ),
                            Text(
                              story.isGroup
                                  ? 'Placar do grupo'
                                  : '${story.groupName} · ${_ago(story.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: storyFont(13, color: storyMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('story-close'),
                        tooltip: 'Fechar',
                        onPressed: _close,
                        icon: const Icon(
                          Icons.close,
                          size: 22,
                          color: storyWhite,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 30 + bottom,
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('story-reply'),
                          onPressed: () => _reply(),
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            foregroundColor: storyMuted,
                            side: const BorderSide(color: Color(0x55FFFFFF)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            story.isGroup
                                ? 'Responder no grupo'
                                : 'Responder a ${story.authorName.split(' ').first}',
                            style: storyFont(14, color: storyMuted),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onLongPress: _reactions,
                        child: IconButton(
                          key: const Key('story-like'),
                          tooltip: liked ? 'Tirar a força' : 'Dar força',
                          onPressed: _busyLike ? null : _like,
                          icon: AnimatedScale(
                            scale: liked ? 1.12 : 1,
                            duration: const Duration(milliseconds: 220),
                            child: Icon(
                              liked ? Icons.favorite : Icons.favorite_border,
                              size: 24,
                              color: liked ? storyOrange : storyWhite,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _ago(DateTime value) {
    final elapsed = DateTime.now().difference(value);
    if (elapsed.inMinutes < 1) return 'agora';
    if (elapsed.inHours < 1) return 'há ${elapsed.inMinutes} min';
    return 'há ${elapsed.inHours} h';
  }
}

class _StoryReplyForm extends StatefulWidget {
  const _StoryReplyForm({
    required this.story,
    required this.initial,
    required this.repository,
  });
  final CommunityStory story;
  final String initial;
  final RemoteCommunityRepository repository;
  @override
  State<_StoryReplyForm> createState() => _StoryReplyFormState();
}

class _StoryReplyFormState extends State<_StoryReplyForm> {
  late final _text = TextEditingController(text: widget.initial);
  bool _sending = false;
  String? _error;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final content = _text.text.trim();
    if (content.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.repository.replyStory(widget.story.id, content);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Responder ao story', style: storyFont(18)),
          const SizedBox(height: 6),
          Text(
            'Será enviado no grupo ${widget.story.groupName}.',
            style: storyFont(13, color: storyMuted),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('story-reply-input'),
            controller: _text,
            autofocus: true,
            minLines: 1,
            maxLines: 4,
            maxLength: 1600,
            readOnly: _sending,
            style: storyFont(16),
            decoration: const InputDecoration(
              hintText: 'Sua resposta',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null)
            AppNotice(kind: AppNoticeKind.error, message: _error!),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _sending ? null : _send,
              child: _sending
                  ? const AppLoadingIndicator(size: 18, showLabel: false)
                  : const Text('Enviar no grupo'),
            ),
          ),
        ],
      ),
    ),
  );
}
