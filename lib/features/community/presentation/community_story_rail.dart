import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/community_story.dart';
import 'community_avatar.dart';

class CommunityStoryRail extends StatelessWidget {
  const CommunityStoryRail({
    super.key,
    required this.stories,
    required this.onCreate,
    required this.onStory,
    this.selfName = 'BYND',
    this.selfAvatar,
  });
  final List<CommunityStory> stories;
  final VoidCallback onCreate;
  final ValueChanged<CommunityStory> onStory;
  final String selfName;
  final String? selfAvatar;
  @override
  Widget build(BuildContext context) {
    final authors = <String, List<CommunityStory>>{};
    for (final story in stories) {
      if (!story.isMine && !story.isExpired) {
        (authors[story.authorKey] ??= []).add(story);
      }
    }
    final groups = authors.values.toList()
      ..sort((a, b) {
        final x = a.every((s) => s.viewed), y = b.every((s) => s.viewed);
        if (x != y) return x ? 1 : -1;
        return b.first.createdAt.compareTo(a.first.createdAt);
      });
    final own = stories.where((s) => s.isMine).toList();
    return SizedBox(
      height: 108,
      child: ListView.separated(
        key: const Key('community-stories'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
        itemCount: groups.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final story = i == 0 ? null : groups[i - 1].first;
          final items = i == 0 ? own : groups[i - 1];
          final isGroup = story?.isGroup == true;
          return Semantics(
            button: true,
            label: i == 0 ? 'Seu story' : story!.authorName,
            child: InkWell(
              key: ValueKey(
                i == 0 ? 'create-story' : 'story-author-${story!.authorKey}',
              ),
              onTap: i == 0 ? onCreate : () => onStory(story!),
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 74,
                child: Column(
                  children: [
                    SizedBox(
                      width: 70,
                      height: 70,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: StoryRingPainter(
                                seen: items.map((s) => s.viewed).toList(),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: CommunityAvatar(
                                name: story?.authorName ?? selfName,
                                avatarUrl: story?.avatarUrl ?? selfAvatar,
                                size: 58,
                              ),
                            ),
                          ),
                          if (i == 0 || isGroup)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFFFF6900),
                                  border: Border.all(
                                    color: const Color(0xFF182026),
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  i == 0
                                      ? Icons.add
                                      : Icons.emoji_events_outlined,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      i == 0 ? 'Seu story' : story!.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Urbanist',
                        fontSize: 13,
                        color: items.isNotEmpty && items.every((s) => s.viewed)
                            ? const Color(0x80F4F5F7)
                            : const Color(0xB8F4F5F7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class StoryRingPainter extends CustomPainter {
  const StoryRingPainter({required this.seen});
  final List<bool> seen;
  @override
  void paint(Canvas canvas, Size size) {
    if (seen.isEmpty) return;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: 33 * size.width / 70,
    );
    final gap = seen.length > 1 ? .07 : 0.0;
    final segment = 2 * math.pi / seen.length;
    for (var i = 0; i < seen.length; i++) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + i * segment + gap / 2,
        segment - gap,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = seen[i] ? const Color(0x33FFFFFF) : const Color(0xFFFF6900),
      );
    }
  }

  @override
  bool shouldRepaint(StoryRingPainter old) =>
      old.seen.toString() != seen.toString();
}
