import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/auth/auth_session.dart';

import '../../../design_system/design_system.dart';
import 'community_style.dart';

/// 社区成员头像：缺少可访问地址或图片加载失败时显示姓名首字母。
class CommunityAvatar extends StatelessWidget {
  const CommunityAvatar({
    required this.name,
    this.avatarUrl,
    this.size = 30,
    super.key,
  });

  final String name;
  final String? avatarUrl;
  final double size;

  // Signed URLs rotate even when the underlying object is unchanged. Reuse
  // only an already decoded/pending Flutter image, never retry an old URL.
  static final _avatars = <String, ({String url, DateTime until})>{};
  static final _session = AuthSession.instance..addListener(_avatars.clear);

  static String _cachedUrl(Uri uri, String url) {
    if (kIsWeb || !_session.isAuthenticated || !uri.hasQuery) return url;
    final params = Map.of(uri.queryParameters)
      ..removeWhere((key, _) {
        final name = key.toLowerCase();
        return name.startsWith('x-amz-') ||
            name.startsWith('x-oss-') ||
            const {
              'signature',
              'expires',
              'ossaccesskeyid',
              'awsaccesskeyid',
            }.contains(name);
      });
    final key = uri.replace(queryParameters: params).toString();
    final old = _avatars.remove(key);
    final now = DateTime.now();
    if (old != null &&
        now.isBefore(old.until) &&
        PaintingBinding.instance.imageCache.containsKey(
          NetworkImage(old.url),
        )) {
      _avatars[key] = old;
      return old.url;
    }
    if (_avatars.length >= 200) _avatars.remove(_avatars.keys.first);
    _avatars[key] = (url: url, until: now.add(const Duration(minutes: 10)));
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name.characters.first.toUpperCase() : '?';
    final fallback = Text(
      initial,
      style: AppTypography.caption.copyWith(
        color: const Color(0xFF1C2026),
        fontSize: size * .37,
        fontWeight: FontWeight.w600,
      ),
    );
    final rawUrl = avatarUrl?.trim();
    final uri = rawUrl == null ? null : Uri.tryParse(rawUrl);
    // 对象存储的 key 不是图片地址，需由服务端转换为可访问的签名 URL。
    final isNetworkUrl =
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
    final content = isNetworkUrl
        ? Image.network(
            _cachedUrl(uri, rawUrl!),
            width: size,
            height: size,
            fit: BoxFit.cover,
            // Web 使用原生 img 显示跨域签名头像；无需以 XHR 读取图片字节。
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (_, _, _) => fallback,
            loadingBuilder: (_, child, progress) =>
                progress == null ? child : fallback,
          )
        : fallback;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CommunityStyle.avatarColor(name),
      ),
      child: content,
    );
  }
}
