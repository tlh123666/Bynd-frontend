import 'package:flutter/material.dart';

/// 社区模块的视觉常量，逐项取自对方原型 `src/tokens.css` 与
/// `src/styles/comunidade.css`，不是 Flutter 侧自创的二手翻译。
///
/// 与全局设计系统同源的值（bg/surface/text 三层）直接用 `AppColors`；
/// 这里只收全局令牌里没有、原型社区独有的颜色与形状。
abstract final class CommunityStyle {
  // ---- tokens.css ----
  static const Color accent = Color(0xFFEC7030); // --accent
  static const Color accentSoft = Color(0xFF3A2A22); // --accent-soft
  static const Color accentText = Color(0xFFF0955C); // --accent-text
  static const Color blue = Color(0xFF8EA6D6); // --blue
  static const Color green = Color(0xFF8FCDB9); // --green
  static const Color gold = Color(0xFFF2C27F); // mural Atlas 的强调色
  static const Color skyBright = Color(0xFF9CC4FF); // 聊天 Atlas 渐变里的天蓝
  static const Color surface2 = Color(0xFF22272E); // --surface-2
  static const Color bubbleMine = Color(0xFF2B3442); // .gc-msg.eu .gc-bal（旧页）
  // `.cmm-bal` = rgba(255,255,255,.065)：线上聊天气泡几乎融进背景，
  // 不是 #1c1f24 那种明显的深灰实心块。
  static const Color bubbleOther = Color(0x11F4F5F7);
  static const Color stroke = Color(0x14FFFFFF); // rgba(255,255,255,.08)
  static const Color strokeStrong = Color(0x24FFFFFF); // rgba(255,255,255,.14)
  static const Color onImage = Color(0xB3FFFFFF); // 封面上的次级白

  // ---- 11-22 新版原型（Luiz 11-20/21「lista clara」）追加 token ----
  // .cmm 的主文字 / 72% / 50% 白，分隔线 rgba(255,255,255,.08)，玻璃
  // rgba(20,24,30,.34)，弹层底 #1c1f24，今日 selo 三色。
  static const Color textBright = Color(0xFFF4F5F7); // --b
  static const Color text72 = Color(0xB9F4F5F7); // rgba(244,245,247,.72)
  static const Color text50 = Color(0x80F4F5F7); // rgba(244,245,247,.5)
  static const Color glass = Color(0x5714181E); // rgba(20,24,30,.34)
  static const Color card = Color(
    0x0BFFFFFF,
  ); // --cartao rgba(255,255,255,.043)
  static const Color chip = Color(0x0FFFFFFF); // --chip rgba(255,255,255,.06)
  static const Color sheet = Color(0xFF1C1F24);
  static const Color seloVerde = Color(0xFF8FD6AB); // .selo.verde
  static const Color seloAmarelo = Color(0xFFE9B872); // .selo.ama
  static const Color seloApaga = Color(0x80F4F5F7); // .selo.apaga

  // ---- app.css 02/11「FUNDO NEUTRO OFICIAL」+ folha 标准 ----
  // `.sn`/`.cm` 兜底色 #121418；`.screen` / `.sn::before` 上那层渐变是
  // 固定、铺满一屏、完全不透明的：#222c38 0% → #1a2029 22% → #121418 50%，
  // 之后一直 #121418。内容不足一屏时下半部仍是这个色，不会有黑色空白。
  static const Color neutralBase = Color(0xFF121418);
  static const LinearGradient neutralBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.22, 0.50, 1],
    colors: [
      Color(0xFF222C38),
      Color(0xFF1A2029),
      Color(0xFF121418),
      Color(0xFF121418),
    ],
  );

  // `--folha-fundo`：folha 本身不透明，模糊只作用在 véu（遮罩）上。
  static const LinearGradient folhaBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.25, 0.55, 1],
    colors: [
      Color(0xFF222C38),
      Color(0xFF1A2029),
      Color(0xFF121418),
      Color(0xFF121418),
    ],
  );

  // ---- 聊天页 `GrupoChat.jsx`（page.sn.ax…cmm2.cmm-chat）----
  // 以线上原型截图逐行取色为准（不是 CSS 推测）：屏幕从最顶部（含
  // 状态栏）到内容区是一条**平滑、上深下亮**的灰渐变：
  //   (20,21,23) → (26,28,30) → (34,37,40) → (42,45,50)
  // 没有分界线、没有跳变，中段绝不能掉回近黑。之前按 --fundo-brasa
  // 做「顶部亮光 + 底部 #111519」方向是反的，整页才会发黑。
  static const Color chatBase = Color(0xFF2A2D32);
  // 顶部必须**快速**升到接近平台色：状态栏填充层复用这条渐变（整屏
  // shader），标题栏的 blur 又会跨过状态栏边界向上采样。若前段上升太慢
  // （旧版 0.10/0.22 才到 #222528），blur 会把下方更亮的像素带上来，
  // 在 y = padding.top 处补出一道 +4 色阶的亮带；同时整页会偏暗。
  // 现在 0.045 屏高就到 (31,34,38)、0.12 到 (40,43,48)，实测曲线与
  // 源码 (20,21,23) → (26,28,30) → (34,37,40) → (42,45,50) 对齐。
  static const LinearGradient chatBaseGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.045, 0.12, 0.38, 1],
    colors: [
      Color(0xFF141518),
      Color(0xFF1F2226),
      Color(0xFF282B30),
      Color(0xFF2A2D32),
      Color(0xFF2A2D32),
    ],
  );
  static const Color chatDoodle = Color(0x0AF4F5F7); // 约 4% 白的线稿

  // 顶部状态栏 + 标题栏 + 目标条共用**一块连续玻璃**：模糊与底色都在
  // `group_chat_page.dart` 的外层 BackdropFilter / `_TopGlassPainter` 里。
  // 这里不再单独给标题栏定义底色，否则时间/电量那栏和标题栏会变成
  // 两种材质，看起来像拼起来的而不是天生一起的。

  // `.cmm2 { --vidro: rgba(20,24,30,.34) }`，用于目标条 `.cmm-fixo`；
  // 模糊由顶层统一玻璃提供，卡片只保留这层略深的玻璃色与 1px 边。
  static const Color chatGlass = Color(0x5714181E);
  static const Color chatGlassEdge = Color(0x1AFFFFFF); // inset 0 1px 0 / .1

  // 输入框卡片 `.cmt-cx`：比源码 .55 更透（要求增加透明度），靠
  // blur(24px) + 1px 白边界定形状，消息能从后面被看到。
  static const Color chatField = Color(0x59282C34); // ~.35
  static const Color chatFieldEdge = Color(0x1FFFFFFF);

  // `.cmm-comp` 底部渐隐。背景提亮后这层深色不能再压太实，否则底部
  // 又会出现一条暗带；末端 ~.42，滚动内容仍能从玻璃卡片后面掠过。
  static const LinearGradient composerFade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.38, 1],
    colors: [Color(0x000F1318), Color(0x330F1318), Color(0x570F1318)],
  );

  // ---- 形状 ----
  static const double coverWidth = 300; // .cmb-capa
  static const double coverHeight = 184;
  static const double coverRadius = 24;
  static const double cardRadius = 18; // --radius-lg
  static const double surfaceCardRadius = 24; // .cm-c（打卡墙/Para hoje 卡）
  static const double bubbleRadius = 18;

  /// .av 的头像色板（comunidade/dados.js pessoa.cor，按成员稳定取色）。
  static const List<Color> avatarPalette = [
    Color(0xFF9CC4FF), // eu
    Color(0xFFFFB0C8), // ma
    Color(0xFF81D7B2), // ra
    Color(0xFFFFE27A), // ca
    Color(0xFFFFAA5E), // bi
    Color(0xFF7FD4E0), // di
    Color(0xFFB59CF0), // ju
  ];

  /// .av：字色深灰（#1c2026）、字重 600、字号 = size * .37。
  static Color avatarColor(String id) {
    if (id.isEmpty) return avatarPalette.first;
    var hash = 0;
    for (final code in id.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return avatarPalette[hash % avatarPalette.length];
  }

  /// .cmb-capa::after 的自上而下压暗层。
  static const LinearGradient coverScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.35, 1],
    colors: [Color(0x40140C0C), Color(0x26140C0C), Color(0xD1140C0C)],
  );

  /// .gc-atlas 的蓝调渐变底。
  static const LinearGradient atlasBubble = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x1A9CC4FF), Color(0x08FFFFFF)],
  );

  /// .cmb-capa 无图时的替代底（真实图片要等群封面上传，见缺口 G-2）。
  static const LinearGradient coverFallback = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF232C38), Color(0xFF1B1F25)],
  );
}
