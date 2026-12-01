import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../data/checkin_card.dart';
import '../data/checkin_metrics_source.dart';
import '../data/remote_community_repository.dart';
import '../domain/community_models.dart';
import 'checkin_sheet.dart';
import 'community_avatar.dart';
import 'community_checkin_copy.dart';
import 'community_style.dart';

/// 群聊页面，视觉逐屏对齐对方的 `GrupoChat.jsx`：固定群资料头、
/// 目标玻璃条、日期分组气泡和双层玻璃输入框。
/// 后端只提供文本消息；健康卡片用可读文本编码进 `content`，
/// 由本页解析渲染，不伪造图片、音频消息。
class GroupChatPage extends StatefulWidget {
  const GroupChatPage({
    required this.groupId,
    required this.groupName,
    this.groupAvatarUrl,
    this.repository,
    this.metricsSource,
    super.key,
  });

  final String groupId;
  final String groupName;
  final String? groupAvatarUrl;
  final RemoteCommunityRepository? repository;

  /// 可注入以便测试；默认读取真实每日健康汇总。
  final CheckinMetricsSource? metricsSource;

  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage> {
  late final RemoteCommunityRepository _repo =
      widget.repository ?? RemoteCommunityRepository(ApiClient.configured());
  late final CheckinMetricsSource _metricsSource =
      widget.metricsSource ?? RemoteCheckinMetricsSource(ApiClient.configured());
  final TextEditingController _draft = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FocusNode _draftFocus = FocusNode();

  bool _loading = true;
  bool _sending = false;
  bool _awayFromBottom = false;
  String? _error;
  List<CommunityMessage> _messages = const [];
  List<CommunityMember> _members = const [];
  List<CommunityGoal> _goals = const [];
  String? _groupAvatarUrl;
  String _groupDescription = '';
  String _groupRole = 'member';
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _groupAvatarUrl = widget.groupAvatarUrl;
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void dispose() {
    _draft.dispose();
    _draftFocus.dispose();
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final away = _scroll.position.maxScrollExtent - _scroll.offset > 260;
    if (away != _awayFromBottom && mounted) {
      setState(() => _awayFromBottom = away);
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        _repo.listMessages(widget.groupId),
        _repo.groupMembers(widget.groupId),
        _repo.groupGoals(widget.groupId).catchError((_) => <CommunityGoal>[]),
        _repo.groupDetail(widget.groupId),
      ]);
      final messages = results[0] as List<CommunityMessage>
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      if (!mounted) return;
      setState(() {
        _messages = messages;
        _members = results[1] as List<CommunityMember>;
        _goals = results[2] as List<CommunityGoal>;
        final group = results[3] as CommunityGroup;
        _groupAvatarUrl = group.avatarUrl ?? _groupAvatarUrl;
        _groupDescription = group.description;
        _groupRole = group.role;
        _loading = false;
      });
      if (messages.isNotEmpty) {
        unawaited(
          _repo.markMessagesRead(
            widget.groupId,
            lastMessageId: messages.last.id,
          ),
        );
      }
      _jumpToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _jumpToBottom({bool smooth = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final bottom = _scroll.position.maxScrollExtent;
      if (smooth) {
        _scroll.animateTo(
          bottom,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scroll.jumpTo(bottom);
      }
    });
  }

  Future<void> _send() async {
    final text = _draft.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _draft.clear();
    try {
      await _sendContent(text, restoreOnError: text);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// 文本与卡片共用一条发送链路，卡片正文也是合法的 `content`。
  Future<void> _sendContent(String text, {String? restoreOnError}) async {
    try {
      final message = await _repo.sendMessage(widget.groupId, text);
      if (!mounted) return;
      setState(() => _messages = [..._messages, message]);
      _jumpToBottom(smooth: true);
    } catch (error) {
      if (!mounted) return;
      if (restoreOnError != null) _draft.text = restoreOnError;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  /// 原型「Check-in de hoje」：按指标勾选后把运动/身体状况卡片发进群聊。
  Future<void> _openCheckin() async {
    final content = await CheckinSheet.show(context, source: _metricsSource);
    if (content == null || !mounted) return;
    await _sendContent(content);
  }

  bool get _canEditGroup => _groupRole == 'owner' || _groupRole == 'admin';

  Future<void> _openGroupDetails() async {
    // Any action mutates state (upload/reload) the sheet cannot rebuild
    // with, so the sheet closes first and the page renders the result.
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x59080A0E), // app.css --folha-veu
      builder: (sheetContext) => _GroupDetailsSheet(
        groupId: widget.groupId,
        groupName: widget.groupName,
        description: _groupDescription,
        avatarUrl: _groupAvatarUrl,
        memberCount: _members.length,
        members: _members,
        goals: _goals,
        canEditAvatar: _canEditGroup,
        uploadingAvatar: _uploadingAvatar,
        onChangeAvatar: () {
          Navigator.of(sheetContext).pop();
          _changeGroupAvatar();
        },
        onInvite: () {
          Navigator.of(sheetContext).pop();
          _inviteMember();
        },
        onViewRanking: () {
          Navigator.of(sheetContext).pop();
          _openRanking();
        },
      ),
    );
  }

  Future<void> _changeGroupAvatar() async {
    if (_uploadingAvatar || !_canEditGroup) return;
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 82,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw const ApiException('A foto deve ter no máximo 5 MB.');
      }
      if (!mounted) return;
      setState(() => _uploadingAvatar = true);
      final avatarUrl = await _repo.uploadGroupAvatar(
        widget.groupId,
        bytes: bytes,
        filename: image.name,
      );
      if (!mounted) return;
      setState(() => _groupAvatarUrl = avatarUrl);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _inviteMember() async {
    final controller = TextEditingController();
    final email = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _InviteMemberSheet(controller: controller),
    );
    controller.dispose();
    if (email == null || email.isEmpty) return;
    try {
      await _repo.inviteMember(widget.groupId, email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.communityInviteSuccess)),
      );
      await _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _openRanking() async {
    if (_goals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este grupo ainda não tem ranking.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x59080A0E), // app.css --folha-veu
      builder: (sheetContext) => _GroupRankingSheet(
        groupId: widget.groupId,
        groupName: widget.groupName,
        goals: _goals,
        repository: _repo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 源码里状态栏（时间/电量）与标题栏是同一条背景渐变，没有分界线。
    // Android 默认状态栏是一块不透明纯色，必须设成透明并让内容绘制到
    // 状态栏后面，渐变才能从屏幕最顶端连续开始。
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: CommunityStyle.chatBase,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            children: [
              const _ChatBackdrop(),
              // 源码 `.cmm-chat` 是整页滚动，`.sn-cab` 是 sticky 浮层、
              // `.cmm-comp` 是 position:absolute 浮层。列表必须铺满整屏
              // （靠 padding 给上下浮层留位），消息才会从半透明玻璃后面滑过。
              Positioned.fill(child: _conversation()),
              // 状态栏（时间/电量）与标题栏**本来就是同一块玻璃**：
              // BackdropFilter 提层到整个顶部浮层，模糊从屏幕第 0 像素
              // 连续贯穿到目标条；底色也只用一个 painter、一条连续 alpha
              // 曲线，不再分「状态栏挡板」和「标题栏玻璃」两种材质。
              // 滚动时消息从时间/电量和群名后面一起被糊过去，两部分
              // 质感完全相同，天生一体，也不会有任何接缝或亮度台阶。
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: CustomPaint(
                      painter: _TopGlassPainter(
                        screenHeight: MediaQuery.sizeOf(context).height,
                        gradient: CommunityStyle.chatBaseGradient,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          IgnorePointer(
                            child: SizedBox(
                              height: MediaQuery.paddingOf(context).top,
                            ),
                          ),
                          _headerBar(),
                          if (_goals.isNotEmpty) _goalStrip(_goals.first),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Align(alignment: Alignment.bottomCenter, child: _composer()),
              if (_awayFromBottom && !_loading)
                Positioned(right: 18, bottom: 148, child: _scrollButton()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerBar() {
    // 模糊与底色都由外层那块统一玻璃提供，这里只放内容；若再单独叠一层
    // 玻璃，标题栏和时间/电量那一栏就会变成两种不同的材质。
    return Container(
      height: 58,
      padding: const EdgeInsets.only(right: 10),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              size: 22,
              color: CommunityStyle.textBright,
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: _openGroupDetails,
              borderRadius: BorderRadius.circular(18),
              child: Row(
                children: [
                  CommunityAvatar(
                    name: widget.groupName,
                    avatarUrl: _groupAvatarUrl,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.groupName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CommunityStyle.textBright,
                            fontFamily: 'Urbanist',
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            height: 21 / 17,
                          ),
                        ),
                        Text(
                          context.l10n.communityMemberCount(_members.length),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CommunityStyle.text50,
                            fontFamily: 'Urbanist',
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalStrip(CommunityGoal goal) {
    final progress = goal.teamProgressPercent.clamp(0.0, 100.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openRanking,
          borderRadius: BorderRadius.circular(16),
          // `.cmm-fixo` = var(--vidro) rgba(20,24,30,.34) 的玻璃卡片。
          // 模糊已由外层那块统一玻璃提供，这里不再嵌套 BackdropFilter：
          // 否则会重复模糊，卡片和顶部玻璃会显得是两种材质。
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: CommunityStyle.chatGlass,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CommunityStyle.chatGlassEdge),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.track_changes_rounded,
                  color: CommunityStyle.text72,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CommunityStyle.textBright,
                          fontFamily: 'Urbanist',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${progress.toStringAsFixed(0)}% ${goal.unit}',
                        style: const TextStyle(
                          color: CommunityStyle.text50,
                          fontFamily: 'Urbanist',
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${goal.participatingCount}',
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontSize: 17,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: CommunityStyle.text50,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 浮层占位：状态栏高度 + 标题栏 58 + 目标条（52 高 + 12 外边距）。
  double get _contentTopInset =>
      MediaQuery.paddingOf(context).top + (_goals.isNotEmpty ? 122 : 66);

  /// 输入框实测约 136px（外 22+14、内 11+10、文本行 24、间隔 12、按钮 38），
  /// 再加安全区与 24px 呼吸位 —— 最后一条消息不再被输入框压住。
  double get _contentBottomInset =>
      176 + MediaQuery.paddingOf(context).bottom;

  Widget _conversation() {
    if (_loading) return const Center(child: AppLoadingIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }
    if (_messages.isEmpty) {
      return RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          controller: _scroll,
          padding: EdgeInsets.fromLTRB(
            16,
            _contentTopInset + 16,
            16,
            _contentBottomInset,
          ),
          children: [
            const _DatePill(label: 'TODAY'),
            const SizedBox(height: 28),
            Text(
              context.l10n.communityEmptyChat,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: CommunityStyle.text50,
                fontFamily: 'Urbanist',
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(
          12,
          _contentTopInset + 2,
          12,
          _contentBottomInset,
        ),
        itemCount: _messages.length,
        itemBuilder: (context, index) {
          final message = _messages[index];
          final previous = index == 0 ? null : _messages[index - 1];
          final next = index + 1 == _messages.length
              ? null
              : _messages[index + 1];
          final showDay =
              previous == null ||
              !_sameDay(previous.createdAt, message.createdAt);
          final startsCluster =
              previous == null ||
              previous.isMine != message.isMine ||
              previous.authorUserId != message.authorUserId ||
              !_sameDay(previous.createdAt, message.createdAt);
          final endsCluster =
              next == null ||
              next.isMine != message.isMine ||
              next.authorUserId != message.authorUserId ||
              !_sameDay(next.createdAt, message.createdAt);
          return Column(
            children: [
              if (showDay) _DatePill(label: _dayLabel(message.createdAt)),
              _MessageRow(
                message: message,
                startsCluster: startsCluster,
                endsCluster: endsCluster,
                onLongPress: () => _messageActions(message),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final difference = today.difference(day).inDays;
    if (difference == 0) return context.l10n.communityDayToday.toUpperCase();
    if (difference == 1) {
      return context.l10n.communityDayYesterday.toUpperCase();
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  /// 长按自己的消息可撤回 / 删除，接上后端 `recall` 与 `DELETE` 两个端点。
  Future<void> _messageActions(CommunityMessage message) async {
    if (!message.isMine || message.isRecalled) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: CommunityStyle.sheet,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.canRecall)
              ListTile(
                leading: const Icon(
                  Icons.undo_rounded,
                  color: CommunityStyle.text72,
                ),
                title: const Text(
                  'Retirar mensagem',
                  style: TextStyle(color: CommunityStyle.textBright),
                ),
                onTap: () => Navigator.of(sheetContext).pop('recall'),
              ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: CommunityStyle.text72,
              ),
              title: const Text(
                'Apagar',
                style: TextStyle(color: CommunityStyle.textBright),
              ),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    try {
      if (action == 'recall') {
        await _repo.recallMessage(widget.groupId, message.id);
      } else {
        await _repo.deleteMessage(widget.groupId, message.id);
      }
      if (mounted) await _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _composer() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12,
        22,
        12,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      // `.cmm-comp`：linear-gradient(rgba(15,19,24,0),
      // rgba(15,19,24,.94) 38%)。滚动到最底的消息在这层里淡出，
      // 而不是被一条突兀的硬边切掉。
      decoration: const BoxDecoration(gradient: CommunityStyle.composerFade),
      // 线上生效的是 `.cmm-comp .cmt-cx`（不是旧的 `.in`）：
      // rgba(40,44,52,.55) + blur(24px) saturate(1.5) + 1px 白边。
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 11, 10, 10),
            decoration: BoxDecoration(
              color: CommunityStyle.chatField,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: CommunityStyle.chatFieldEdge),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D000000),
                  blurRadius: 30,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _draft,
                  focusNode: _draftFocus,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: context.l10n.communitySendHint,
                    hintStyle: const TextStyle(
                      color: CommunityStyle.text50,
                      fontFamily: 'Urbanist',
                      fontSize: 16,
                    ),
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ComposerAction(
                      tooltip: 'Check-in card',
                      icon: Icons.add_rounded,
                      onPressed: _openCheckin,
                    ),
                    const Spacer(),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _draft,
                      builder: (context, value, _) {
                        final hasText = value.text.trim().isNotEmpty;
                        return _ComposerAction(
                          tooltip: hasText ? 'Send message' : 'Voice message',
                          icon: hasText
                              ? Icons.arrow_upward_rounded
                              : Icons.mic_none_rounded,
                          filled: true,
                          onPressed: hasText ? _send : _draftFocus.requestFocus,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scrollButton() {
    return Material(
      color: Colors.transparent,
      child: InkResponse(
        onTap: () => _jumpToBottom(smooth: true),
        radius: 28,
        child: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: CommunityStyle.glass,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x52000000), blurRadius: 14)],
          ),
          child: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 24,
            color: CommunityStyle.textBright,
          ),
        ),
      ),
    );
  }
}

/// 状态栏段（时间/电量那一行）的填充层。
///
/// 关键：shader 按**整屏**高度创建，而不是按这段 widget 自己的高度。
/// 这样它在同一 y 处的颜色与 `_ChatBackdrop` 的渐变逐像素相同——既把
/// 铺满整屏、滚动到状态栏后面的消息完全挡住，又不会补出任何色带或
/// 分界线。它不吃手势（外层 IgnorePointer），不影响列表滚动。
/// 顶部**统一玻璃**的底色：状态栏、标题栏、目标条共用同一层。
///
/// 颜色取自整屏背景渐变 shader（按整屏高度创建），任意 y 处都与背景逐像素
/// 相同；再叠一条连续 alpha 曲线，让这块玻璃从屏幕第 0 像素到浮层底部
/// 都是同一种材质。因为底色与背景同色，静止时不改变亮度，滚动时只会把
/// 玻璃后面掠过的消息亮色按 (1-alpha) 衰减——时间/电量和群名后面看到
/// 的是同一层模糊，不会一块实色、一块玻璃。
class _TopGlassPainter extends CustomPainter {
  const _TopGlassPainter({required this.screenHeight, required this.gradient});

  final double screenHeight;
  final LinearGradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    canvas.drawRect(
      rect,
      Paint()
        ..shader = gradient.createShader(
          Rect.fromLTWH(0, 0, size.width, screenHeight),
        ),
    );
    // 上段（状态栏 + 标题栏）保持完全相同的透明度，两块质感天生一体；
    // 只在浮层最下方渐隐到 0，避免在目标条下缘补出一条硬边。
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.62, 1],
          colors: [Color(0x99FFFFFF), Color(0x99FFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TopGlassPainter old) =>
      old.screenHeight != screenHeight || old.gradient != gradient;
}

class _ChatBackdrop extends StatelessWidget {
  const _ChatBackdrop();

  @override
  Widget build(BuildContext context) {
    // 线上实测：从屏幕最顶端（含状态栏）到内容区是一条平滑的上深下亮
    // 灰渐变，没有任何色块或分界；线稿固定不随消息滚动。
    return const Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: CommunityStyle.chatBaseGradient),
        child: CustomPaint(painter: _ChatDoodlePainter()),
      ),
    );
  }
}

/// 线上聊天页背景上的运动线稿：哑铃、星光、心、球、鞋印、水壶、
/// 闪电、秒表……约 8% 白、1 px 描边、交错平铺并各自轻微旋转。
class _ChatDoodlePainter extends CustomPainter {
  const _ChatDoodlePainter();

  static const double _step = 96;

  static final List<void Function(Canvas, Paint)> _glyphs = [
    _dumbbell,
    _sparkle,
    _heart,
    _ball,
    _shoe,
    _bottle,
    _bolt,
    _stopwatch,
    _racket,
  ];

  static void _dumbbell(Canvas c, Paint p) {
    c.drawLine(const Offset(-13, 0), const Offset(13, 0), p);
    for (final s in [-1.0, 1.0]) {
      c.drawLine(Offset(s * 9, -6), Offset(s * 9, 6), p);
      c.drawLine(Offset(s * 13, -4), Offset(s * 13, 4), p);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(s * 11, 0), width: 4, height: 12),
          const Radius.circular(1.5),
        ),
        p,
      );
    }
  }

  static void _sparkle(Canvas c, Paint p) {
    final path = Path()
      ..moveTo(0, -13)
      ..quadraticBezierTo(1.8, -1.8, 13, 0)
      ..quadraticBezierTo(1.8, 1.8, 0, 13)
      ..quadraticBezierTo(-1.8, 1.8, -13, 0)
      ..quadraticBezierTo(-1.8, -1.8, 0, -13)
      ..close();
    c.drawPath(path, p);
    c.drawLine(const Offset(-8, -8), const Offset(-5, -5), p);
    c.drawLine(const Offset(8, 8), const Offset(5, 5), p);
  }

  static void _heart(Canvas c, Paint p) {
    final path = Path()
      ..moveTo(0, 11)
      ..cubicTo(-18, 1, -12, -12, -4, -8)
      ..cubicTo(-1, -6.5, 0, -4, 0, -4)
      ..cubicTo(0, -4, 1, -6.5, 4, -8)
      ..cubicTo(12, -12, 18, 1, 0, 11)
      ..close();
    c.drawPath(path, p);
  }

  static void _ball(Canvas c, Paint p) {
    c.drawCircle(Offset.zero, 12, p);
    c.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: 12),
      -1.1,
      2.2,
      false,
      p,
    );
    c.drawLine(const Offset(0, -12), const Offset(0, 12), p);
    c.drawLine(const Offset(-12, 0), const Offset(12, 0), p);
  }

  static void _shoe(Canvas c, Paint p) {
    final path = Path()
      ..moveTo(-8, -10)
      ..lineTo(1, -10)
      ..quadraticBezierTo(3, -2, 10, 1)
      ..quadraticBezierTo(13, 4, 12, 8)
      ..lineTo(-8, 8)
      ..quadraticBezierTo(-11, 4, -8, -10)
      ..close();
    c.drawPath(path, p);
    c.drawLine(const Offset(-8, 3), const Offset(6, 3), p);
    c.drawLine(const Offset(-4, -5), const Offset(1, -2), p);
  }

  static void _bottle(Canvas c, Paint p) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 2), width: 13, height: 20),
        const Radius.circular(4),
      ),
      p,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -10), width: 7, height: 5),
        const Radius.circular(1.5),
      ),
      p,
    );
    c.drawLine(const Offset(-6, 1), const Offset(6, 1), p);
  }

  static void _bolt(Canvas c, Paint p) {
    final path = Path()
      ..moveTo(3, -13)
      ..lineTo(-7, 1)
      ..lineTo(-1, 1)
      ..lineTo(-4, 13)
      ..lineTo(8, -2)
      ..lineTo(2, -2)
      ..close();
    c.drawPath(path, p);
  }

  static void _stopwatch(Canvas c, Paint p) {
    c.drawCircle(const Offset(0, 2), 11, p);
    c.drawLine(const Offset(0, 2), const Offset(0, -5), p);
    c.drawLine(const Offset(0, 2), const Offset(6, 5), p);
    c.drawLine(const Offset(-4, -10), const Offset(4, -10), p);
    c.drawLine(const Offset(0, -9), const Offset(0, -12), p);
  }

  static void _racket(Canvas c, Paint p) {
    c.drawOval(
      Rect.fromCenter(center: const Offset(0, -4), width: 19, height: 23),
      p,
    );
    c.drawLine(const Offset(-4, 8), const Offset(-4, 14), p);
    c.drawLine(const Offset(4, 8), const Offset(4, 14), p);
    c.drawLine(const Offset(-4, 14), const Offset(4, 14), p);
    c.drawLine(const Offset(-7, -4), const Offset(7, -4), p);
    c.drawLine(const Offset(0, -15), const Offset(0, 7), p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CommunityStyle.chatDoodle
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    var row = 0;
    for (var y = 46.0; y < size.height + _step; y += _step) {
      var col = 0;
      for (
        var x = 30.0 + (row.isOdd ? _step / 2 : 0);
        x < size.width + _step;
        x += _step
      ) {
        final index = (row * 5 + col * 3) % _glyphs.length;
        final tilt = ((row * 7 + col * 11) % 9 - 4) * 0.05;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(tilt);
        canvas.scale(0.82);
        _glyphs[index](canvas, paint);
        canvas.restore();
        col++;
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant _ChatDoodlePainter oldDelegate) => false;
}

class _GroupDetailsSheet extends StatelessWidget {
  const _GroupDetailsSheet({
    required this.groupId,
    required this.groupName,
    required this.description,
    required this.avatarUrl,
    required this.memberCount,
    required this.members,
    required this.goals,
    required this.canEditAvatar,
    required this.uploadingAvatar,
    required this.onChangeAvatar,
    required this.onInvite,
    required this.onViewRanking,
  });

  final String groupId;
  final String groupName;
  final String description;
  final String? avatarUrl;
  final int memberCount;
  final List<CommunityMember> members;
  final List<CommunityGoal> goals;
  final bool canEditAvatar;
  final bool uploadingAvatar;
  final VoidCallback onChangeAvatar;
  final VoidCallback onInvite;
  final VoidCallback onViewRanking;

  @override
  Widget build(BuildContext context) {
    return _ChatSheetFrame(
      folha: true,
      title: 'Dados do time',
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CommunityAvatar(
                  name: groupName,
                  avatarUrl: avatarUrl,
                  size: 110,
                ),
                if (canEditAvatar)
                  Material(
                    color: CommunityStyle.textBright,
                    shape: const CircleBorder(),
                    child: InkResponse(
                      onTap: uploadingAvatar ? null : onChangeAvatar,
                      radius: 22,
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: uploadingAvatar
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.photo_camera_outlined,
                                size: 19,
                                color: Color(0xFF14181D),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              groupName,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CommunityStyle.textBright,
                fontFamily: 'Urbanist',
                fontWeight: FontWeight.w600,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Time · $memberCount ${memberCount == 1 ? 'pessoa' : 'pessoas'}',
              style: const TextStyle(
                color: CommunityStyle.text50,
                fontFamily: 'Urbanist',
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            if (description.trim().isNotEmpty)
              _InfoSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      description,
                      style: const TextStyle(
                        color: CommunityStyle.textBright,
                        fontFamily: 'Urbanist',
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Dados do grupo',
                      style: TextStyle(
                        color: CommunityStyle.text50,
                        fontFamily: 'Urbanist',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            _SheetSectionTitle(
              icon: Icons.photo_outlined,
              title: 'Mídia e fotos dos check-ins',
              trailing: const Text('0  ›'),
            ),
            const SizedBox(height: 11),
            const _EmptyMediaStrip(),
            const SizedBox(height: 20),
            _SheetSectionTitle(
              icon: Icons.emoji_events_outlined,
              title: 'Desafio do time',
            ),
            if (goals.isNotEmpty)
              _SheetAction(
                icon: Icons.flag_outlined,
                label: goals.first.title,
                subtitle:
                    '${goals.first.participatingCount} participantes · ${goals.first.teamProgressPercent.toStringAsFixed(0)}% concluído',
                onTap: onViewRanking,
              )
            else
              const _EmptyDetailRow(
                icon: Icons.flag_outlined,
                label: 'Criar desafio do time',
                subtitle: 'Defina o que, quanto e por quanto tempo',
              ),
            const Divider(height: 1, color: CommunityStyle.stroke),
            const SizedBox(height: 16),
            _SheetSectionTitle(
              icon: Icons.group_outlined,
              title: '$memberCount ${memberCount == 1 ? 'pessoa' : 'pessoas'}',
            ),
            const SizedBox(height: 6),
            ...members.map((member) => _MemberDetailRow(member: member)),
            const SizedBox(height: 14),
            _SheetAction(
              icon: Icons.leaderboard_rounded,
              label: 'Ver ranking',
              onTap: onViewRanking,
            ),
            if (canEditAvatar) ...[
              const Divider(height: 1, color: CommunityStyle.stroke),
              _SheetAction(
                icon: Icons.person_add_alt_1_rounded,
                label: 'Convidar pessoas',
                onTap: onInvite,
              ),
              const Divider(height: 1, color: CommunityStyle.stroke),
              _SheetAction(
                icon: Icons.photo_outlined,
                label: 'Alterar foto do grupo',
                onTap: onChangeAvatar,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GroupRankingSheet extends StatefulWidget {
  const _GroupRankingSheet({
    required this.groupId,
    required this.groupName,
    required this.goals,
    required this.repository,
  });

  final String groupId;
  final String groupName;
  final List<CommunityGoal> goals;
  final RemoteCommunityRepository repository;

  @override
  State<_GroupRankingSheet> createState() => _GroupRankingSheetState();
}

class _GroupRankingSheetState extends State<_GroupRankingSheet> {
  int _selectedGoal = 0;
  bool _loading = true;
  String? _error;
  List<CommunityRankingEntry> _entries = const [];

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
      final entries = await widget.repository.goalRanking(
        widget.groupId,
        widget.goals[_selectedGoal].id,
      );
      if (mounted) setState(() => _entries = entries);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _rankingBody(CommunityGoal goal, {required bool scrollable}) {
    if (_loading) return const Center(child: AppLoadingIndicator());
    if (_error != null) {
      return Center(
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CommunityStyle.text72),
        ),
      );
    }
    if (_entries.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text(
            'Ainda não há participantes neste ranking.',
            style: TextStyle(color: CommunityStyle.text72),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: !scrollable,
      physics: scrollable ? null : const NeverScrollableScrollPhysics(),
      itemCount: _entries.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, color: CommunityStyle.stroke),
      itemBuilder: (_, index) {
        final entry = _entries[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '${entry.rank}',
                  style: const TextStyle(
                    color: CommunityStyle.text50,
                    fontFamily: 'Urbanist',
                  ),
                ),
              ),
              CommunityAvatar(name: entry.displayName, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: entry.isMe
                        ? CommunityStyle.accentText
                        : CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontWeight: entry.isMe ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Text(
                '${entry.currentValue.toStringAsFixed(1)} ${goal.unit}',
                style: const TextStyle(
                  color: CommunityStyle.text72,
                  fontFamily: 'Urbanist',
                  fontSize: 13,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _averageRow(CommunityGoal goal) {
    final average =
        _entries.fold<double>(0, (sum, e) => sum + e.currentValue) /
        _entries.length;
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: CommunityStyle.stroke)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          const Icon(
            Icons.group_outlined,
            size: 16,
            color: CommunityStyle.text50,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Média',
              style: TextStyle(
                color: CommunityStyle.text72,
                fontFamily: 'Urbanist',
                fontSize: 14,
              ),
            ),
          ),
          Text(
            '${average.toStringAsFixed(1)} ${goal.unit}',
            style: const TextStyle(
              color: CommunityStyle.textBright,
              fontFamily: 'Urbanist',
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goals[_selectedGoal];
    // In the source the ranking is a full "folha" headed by the group name,
    // with a short explanation, a column header, the rows and a real average
    // row at the bottom — not a short card sized to its content.
    return _ChatSheetFrame(
      folha: true,
      title: widget.groupName,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ranking do desafio ${goal.title}. '
            '${_entries.length} ${_entries.length == 1 ? 'participante' : 'participantes'}.',
            style: const TextStyle(
              color: CommunityStyle.text72,
              fontFamily: 'Urbanist',
              fontSize: 15,
              height: 1.45,
            ),
          ),
          if (widget.goals.length > 1) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.goals.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) => ChoiceChip(
                  label: Text(widget.goals[index].title),
                  selected: index == _selectedGoal,
                  onSelected: (_) {
                    if (index == _selectedGoal) return;
                    setState(() => _selectedGoal = index);
                    _load();
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          const _RankingColumns(),
          const SizedBox(height: 4),
          Expanded(child: _rankingBody(goal, scrollable: true)),
          if (!_loading && _error == null && _entries.isNotEmpty)
            _averageRow(goal),
        ],
      ),
    );
  }
}

class _InviteMemberSheet extends StatelessWidget {
  const _InviteMemberSheet({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _ChatSheetFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Convidar pessoas',
            style: TextStyle(
              color: CommunityStyle.textBright,
              fontFamily: 'Urbanist',
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
            style: const TextStyle(color: CommunityStyle.textBright),
            decoration: const InputDecoration(
              hintText: 'E-mail da pessoa',
              hintStyle: TextStyle(color: CommunityStyle.text50),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(controller.text.trim()),
              child: const Text('Enviar convite'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatSheetFrame extends StatelessWidget {
  const _ChatSheetFrame({required this.child, this.title, this.folha = false});

  final Widget child;
  final String? title;
  final bool folha;

  @override
  Widget build(BuildContext context) {
    return folha ? _folha(context) : _compact(context);
  }

  /// The 22-11 source's standard bottom sheet ("folha"), used by the group
  /// details and ranking cards: app.css `--folha-*` tokens — starts ~84px
  /// below the safe top (≈90% of the screen), edge-to-edge, 28px top corners,
  /// `#222c38 → #1a2029 (190px) → #121418 (420px)` gradient, a 38×5 handle
  /// 8px from the top, a 14px blurred veil and a centred 17/500 title with a
  /// close button on the left.
  Widget _folha(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight * 0.9;
            return Container(
              height: height,
              width: double.infinity,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x80000000),
                    blurRadius: 40,
                    offset: Offset(0, -10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: DecoratedBox(
                  // --folha-fundo 是实色渐变；模糊只在 véu 上。
                  decoration: const BoxDecoration(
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
                      if (title != null) _folhaHeader(context, title!),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            18,
                            4,
                            18,
                            18 + MediaQuery.paddingOf(context).bottom,
                          ),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _folhaHeader(BuildContext context, String text) {
    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            text,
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
              onPressed: () => Navigator.of(context).pop(),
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

  /// Small floating cards (the ⋯ menu and the invite prompt) keep the compact
  /// card treatment; they are not folhas in the source.
  Widget _compact(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.5,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2028),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: CommunityStyle.strokeStrong),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: CommunityStyle.text50,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    child,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoSurface extends StatelessWidget {
  const _InfoSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CommunityStyle.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

class _SheetSectionTitle extends StatelessWidget {
  const _SheetSectionTitle({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: CommunityStyle.text72, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: CommunityStyle.textBright,
              fontFamily: 'Urbanist',
              fontSize: 18,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        if (trailing != null)
          DefaultTextStyle.merge(
            style: const TextStyle(
              color: CommunityStyle.text50,
              fontFamily: 'Urbanist',
              fontSize: 13,
            ),
            child: trailing!,
          ),
      ],
    );
  }
}

class _EmptyMediaStrip extends StatelessWidget {
  const _EmptyMediaStrip();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: Row(
        children: List.generate(
          4,
          (index) => Expanded(
            child: Container(
              margin: EdgeInsets.only(right: index == 3 ? 0 : 8),
              decoration: BoxDecoration(
                color: const Color(0x10FFFFFF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: CommunityStyle.stroke),
              ),
              child: const Icon(
                Icons.image_outlined,
                size: 19,
                color: CommunityStyle.text50,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyDetailRow extends StatelessWidget {
  const _EmptyDetailRow({
    required this.icon,
    required this.label,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      child: Row(
        children: [
          Icon(icon, size: 21, color: CommunityStyle.text72),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: CommunityStyle.text50,
                    fontFamily: 'Urbanist',
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: CommunityStyle.text50),
        ],
      ),
    );
  }
}

class _MemberDetailRow extends StatelessWidget {
  const _MemberDetailRow({required this.member});

  final CommunityMember member;

  @override
  Widget build(BuildContext context) {
    final role = member.isMe
        ? 'Você'
        : member.role == 'owner' || member.role == 'admin'
        ? 'Admin'
        : 'Membro';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          CommunityAvatar(
            name: member.displayName,
            avatarUrl: member.avatarUrl,
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              member.isMe ? 'Você' : member.displayName,
              style: const TextStyle(
                color: CommunityStyle.textBright,
                fontFamily: 'Urbanist',
                fontSize: 15,
              ),
            ),
          ),
          if (role == 'Admin')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: CommunityStyle.chip,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Admin',
                style: TextStyle(
                  color: CommunityStyle.text72,
                  fontFamily: 'Urbanist',
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RankingColumns extends StatelessWidget {
  const _RankingColumns();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 38, right: 2),
      child: Row(
        children: [
          Expanded(child: SizedBox()),
          Text(
            'PROGRESSO',
            style: TextStyle(
              color: CommunityStyle.text50,
              fontFamily: 'Urbanist',
              fontSize: 10,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, color: CommunityStyle.text72, size: 21),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: CommunityStyle.textBright,
                      fontFamily: 'Urbanist',
                      fontSize: 16,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CommunityStyle.text50,
                        fontFamily: 'Urbanist',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: CommunityStyle.text50,
            ),
          ],
        ),
      ),
    );
  }
}

class _DatePill extends StatelessWidget {
  const _DatePill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: CommunityStyle.chip,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: CommunityStyle.text50,
              fontFamily: 'Urbanist',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.54,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.message,
    required this.startsCluster,
    required this.endsCluster,
    this.onLongPress,
  });

  final CommunityMessage message;
  final bool startsCluster;
  final bool endsCluster;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final card = message.isRecalled
        ? null
        : CommunityCheckinCard.tryParse(message.content);
    final time =
        '${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}';
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(!mine && endsCluster ? 6 : 18),
      bottomRight: Radius.circular(mine && endsCluster ? 6 : 18),
    );
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.76,
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 10, 7),
      decoration: BoxDecoration(
        color: mine ? const Color(0x26FFFFFF) : CommunityStyle.bubbleOther,
        borderRadius: radius,
        border: mine ? Border.all(color: const Color(0x12FFFFFF)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine && startsCluster)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                message.authorDisplayName,
                style: TextStyle(
                  color: CommunityStyle.avatarColor(message.authorUserId),
                  fontFamily: 'Urbanist',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (message.replyToContent.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              decoration: BoxDecoration(
                color: const Color(0x0FFFFFFF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${message.replyToAuthor} · ${message.replyToContent}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CommunityStyle.text50,
                  fontFamily: 'Urbanist',
                  fontSize: 12,
                ),
              ),
            ),
          if (message.isRecalled)
            Text(
              context.l10n.communityMessageRecalled,
              style: const TextStyle(
                color: CommunityStyle.text50,
                fontFamily: 'Urbanist',
                fontSize: 15,
                height: 1.32,
              ),
            )
          else if (card != null)
            _CheckinCard(card: card)
          else
            Text(
              message.content,
              style: const TextStyle(
                color: CommunityStyle.textBright,
                fontFamily: 'Urbanist',
                fontSize: 15,
                height: 1.32,
              ),
            ),
          Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                time,
                style: const TextStyle(
                  color: CommunityStyle.text50,
                  fontFamily: 'Urbanist',
                  fontSize: 10.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: startsCluster ? 12 : 4),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            SizedBox(
              width: 28,
              child: endsCluster
                  ? _ChatAvatar(
                      name: message.authorDisplayName,
                      identity: message.authorUserId,
                      size: 28,
                    )
                  : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: onLongPress,
              child: bubble,
            ),
          ),
        ],
      ),
    );
  }
}

/// 卡片消息：标题 + 按指标逐项列出的真实读数 + 可选一句话。
class _CheckinCard extends StatelessWidget {
  const _CheckinCard({required this.card});

  final CommunityCheckinCard card;

  @override
  Widget build(BuildContext context) {
    final copy = CommunityCheckinCopy.of(context);
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'pt';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(
              Icons.favorite_border_rounded,
              size: 15,
              color: CommunityStyle.textBright,
            ),
            const SizedBox(width: 6),
            Text(
              copy.t('cardTitle'),
              key: const ValueKey('checkin-card-title'),
              style: const TextStyle(
                color: CommunityStyle.textBright,
                fontFamily: 'Urbanist',
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final metric in card.metrics)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  metric.key.icon,
                  size: 16,
                  color: CommunityStyle.text50,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    metric.key.label(locale),
                    style: const TextStyle(
                      color: CommunityStyle.text72,
                      fontFamily: 'Urbanist',
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  metric.value ?? '—',
                  style: const TextStyle(
                    color: CommunityStyle.textBright,
                    fontFamily: 'Urbanist',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        if (card.note.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            '“${card.note}”',
            style: const TextStyle(
              color: CommunityStyle.text72,
              fontFamily: 'Urbanist',
              fontSize: 13,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}

class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({required this.name, required this.size, this.identity});
  final String name;
  final String? identity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name.characters.first.toUpperCase() : '?';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CommunityStyle.avatarColor(identity ?? name),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: const Color(0xFF1C2026),
          fontFamily: 'Urbanist',
          fontSize: size * 0.38,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ComposerAction extends StatelessWidget {
  const _ComposerAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? CommunityStyle.textBright : const Color(0x0AFFFFFF),
        shape: const CircleBorder(),
        child: InkResponse(
          onTap: onPressed,
          radius: 22,
          child: SizedBox(
            width: filled ? 38 : 34,
            height: filled ? 38 : 34,
            child: Icon(
              icon,
              size: 18,
              color: filled ? const Color(0xFF14181D) : CommunityStyle.text72,
            ),
          ),
        ),
      ),
    );
  }
}
