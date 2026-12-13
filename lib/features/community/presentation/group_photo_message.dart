import 'package:flutter/material.dart';
import 'community_style.dart';

class GroupPhotoMessage extends StatelessWidget {
  const GroupPhotoMessage({
    super.key,
    required this.url,
    required this.caption,
    this.mine = false,
  });
  final String url, caption;
  final bool mine;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          key: const Key('group-message-photo'),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (c) => Scaffold(
                backgroundColor: Colors.black,
                appBar: AppBar(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
                body: Center(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0x33232930),
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: CommunityStyle.text50,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              caption,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 15,
                color: mine
                    ? const Color(0xFF1D242A)
                    : CommunityStyle.textBright,
              ),
            ),
          ),
      ],
    ),
  );
}
