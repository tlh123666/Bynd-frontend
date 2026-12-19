import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../../core/auth/auth_session.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations_context.dart';
import '../data/checkin_card.dart';
import '../data/group_audio_capture.dart';
import 'group_audio_message.dart';
import '../../membership/presentation/pages/subscription_page.dart';
import '../data/checkin_metrics_source.dart';
import '../data/group_metric_consent.dart';
import '../data/remote_community_repository.dart';
import '../domain/community_models.dart';
import 'checkin_sheet.dart';
import 'community_avatar.dart';
import 'community_story_capture.dart';
import 'group_photo_message.dart';
import 'group_activities_page.dart';
import 'group_edit_sheet.dart';
import 'group_standings_sheet.dart';
import 'community_checkin_copy.dart';
import 'community_style.dart';
import 'community_summary_copy.dart';
import 'group_invite_sheet.dart';
import 'group_summary_sheet.dart';
import 'team_metric_consent_sheet.dart';

/// 群聊页面，视觉逐屏对齐对方的 `GrupoChat.jsx`：固定群资料头、
/// 目标玻璃条、日期分组气泡和双层玻璃输入框。
/// 文字、语音和照片消息由后端持久化；健康卡片保持可读文本兼容。
///
/// Mentions are public. The standings menu retains its private summary.
class GroupChatPage extends StatefulWidget {
  const GroupChatPage({
    required this.groupId,
    required this.groupName,
    this.groupAvatarUrl,
    this.repository,
    this.metricsSource,
    this.audioCapture,
    this.consentStore,
    super.key,
  });

  final String groupId;
  final String groupName;
  final String? groupAvatarUrl;
  final RemoteCommunityRepository? repository;

  /// 可注入以便测试；默认读取真实每日健康汇总。
  final CheckinMetricsSource? metricsSource;
  final GroupAudioCapture? audioCapture;

  /// 可注入以便测试；默认按小组同步授权。
  final GroupMetricConsentStore? consentStore;

  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage>
    with WidgetsBindingObserver {
  late final RemoteCommunityRepository _repo =
      widget.repository ??
      RemoteCommunityRepository(
        ApiClient.configured(),
        expectedAccessToken: AuthSession.instance.accessToken,
      );
  late final CheckinMetricsSource _metricsSource =
      widget.metricsSource ??
      RemoteCheckinMetricsSource(ApiClient.configured());
  final TextEditingController _draft = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FocusNode _draftFocus = FocusNode();

  GroupAudioCapture? _audioCapture;
  GroupAudioCapture get _audio =>
      _audioCapture ??= widget.audioCapture ?? DeviceGroupAudioCapture();
  bool _recording = false,
      _startingRecording = false,
      _finishingRecording = false;
  int _recordedSeconds = 0;
  Timer? _recordingTimer;
  RecordedGroupAudio? _pendingAudio;
  String? _pendingAudioRequestId;
  CommunityMessage? _replyingTo;
  final Map<String, String> _mentioned = {};
  final Map<String, Map<String, dynamic>> _likes = {};
  final Set<String> _liking = {};
  final Map<String, GlobalKey> _messageKeys = {};
  bool _mentionAll = false, _membersFailed = false;
  Timer? _pollTimer;
  bool _polling = false;
  int _messageRevision = 0;
  bool _loading = true;
  bool _sending = false;
  bool _awayFromBottom = false;
  String? _error;
  List<CommunityMessage> _messages = const [];
  List<CommunityMember> _members = const [];
  List<CommunityGoal> _goals = const [];
  bool _goalLoadFailed = false;
  bool get _hasLiveGoal => _goals.isNotEmpty && !_goals.first.hasEnded;
  List<CommunityRankingEntry> _scores = const [];
  bool _atlasLoading = false;
  bool? _rating;
  bool _ratingBusy = false;
  Future<void> _rate(bool positive) async {
    if (_goals.isEmpty || _ratingBusy) return;
    final goalId = _goals.first.id;
    setState(() => _ratingBusy = true);
    try {
      await _repo.rateRanking(widget.groupId, goalId, positive);
      if (mounted && _goals.firstOrNull?.id == goalId) {
        setState(() => _rating = positive);
      }
    } catch (_) {
      if (mounted) {
        AppNotice.error(
          context,
          text('Tente novamente', 'Please try again', '提交失败，请重试'),
        );
      }
    } finally {
      if (mounted) setState(() => _ratingBusy = false);
    }
  }

  String? _atlasAnswer;
  int _scoreRequest = 0;

  Future<void> _refreshScores({bool reuse = false}) async {
    if (_goals.isEmpty) return;
    final goal = _goals.first;
    final request = ++_scoreRequest;
    try {
      final rows = await _repo.goalRanking(
        widget.groupId,
        goal.id,
        reuse: reuse,
      );
      if (mounted &&
          request == _scoreRequest &&
          _goals.firstOrNull?.id == goal.id) {
        setState(() => _scores = rows);
      }
    } catch (error) {
      if (mounted && request == _scoreRequest) _checkMembershipError(error);
    }
  }

  bool _checkingAtlas = false;
  int _atlasVisibilityRevision = 0;
  bool _publicAtlas = false;
  static final _atlasTag = RegExp(
    r'(^|\s|[，。！？：\u3400-\u9fff])@atlas(?=\s|[.,!?:，。！？：\u3400-\u9fff]|$)',
    caseSensitive: false,
  );

  void _insertAt() {
    final value = _draft.value;
    final start = value.selection.isValid
        ? value.selection.start
        : value.text.length;
    final end = value.selection.isValid ? value.selection.end : start;
    if (_mentionMatch == null) {
      final token = start > 0 && value.text[start - 1].trim().isNotEmpty
          ? ' @'
          : '@';
      _draft.value = TextEditingValue(
        text: value.text.replaceRange(start, end, token),
        selection: TextSelection.collapsed(offset: start + token.length),
      );
    }
    _draftFocus.requestFocus();
  }

  Future<void> _premiumAtlas() async {
    setState(() {
      _sending = false;
      _atlasLoading = false;
      _publicAtlas = false;
    });
    _draftFocus.unfocus();
    final plans = await AppFrostedModalSheet.show<bool>(
      context,
      waitForExit: true,
      surfaceTint: const Color(0xF2161B21),
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: Color(0x28ff6900),
              child: AppSvgIcon(
                AppSvgAssets.atlas,
                size: 28,
                color: Color(0xffff8737),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              text('Atlas no grupo', 'Atlas in group chat', '群聊 Atlas'),
              style: const TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 24,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              text(
                'Assine o BYND Premium para perguntar ao Atlas sobre as conversas, os treinos e o sono compartilhados no grupo. A pergunta e a resposta aparecem no grupo.',
                'Unlock Atlas with BYND Premium. Ask about group messages, shared workouts and sleep. The group sees the question and reply.',
                '开通 BYND Premium 会员，即可向 Atlas 询问群聊内容、成员分享的运动和睡眠数据。提问和回答全群可见。',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Urbanist',
                height: 1.45,
                color: CommunityStyle.text72,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              key: const Key('atlas-plans'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(text('Ver planos', 'View plans', '查看会员方案')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                text('Agora não', 'Not now', '暂不开通'),
                style: const TextStyle(color: CommunityStyle.text72),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted && plans == true) {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const SubscriptionPage()));
    }
  }

  Future<void> _askAtlas({bool select = false}) async {
    if (_atlasLoading || _checkingAtlas || _sending) return;
    final previous = _draft.value;
    final visibility = _atlasVisibilityRevision;
    _checkingAtlas = true;
    if (!select) {
      setState(() {
        _atlasLoading = true;
        _publicAtlas = false;
        _atlasAnswer = null;
      });
      _jumpToBottom();
    }
    try {
      final result = await _repo.askAtlas(
        widget.groupId,
        locale: text('pt', 'en', 'zh'),
        question: select ? null : '',
      );
      if (!mounted || visibility != _atlasVisibilityRevision) return;
      if (!result.premium) {
        await _premiumAtlas();
        return;
      }
      if (select) {
        if (_draft.value == previous) _selectMention(null, atlas: true);
        return;
      }
      if (result.answer?.isNotEmpty != true) throw const FormatException();
      setState(() {
        _atlasAnswer = result.answer;
        _rating = null;
      });
    } catch (_) {
      if (mounted) {
        AppNotice.error(
          context,
          text(
            'Atlas indisponível. Tente novamente.',
            'Atlas unavailable. Try again.',
            'Atlas 暂时不可用，请重试',
          ),
        );
      }
    } finally {
      _checkingAtlas = false;
      if (mounted && !select) {
        setState(() => _atlasLoading = false);
        _jumpToBottom();
      }
    }
  }

  Future<void> _publicReply(String id, String locale, int revision) async {
    setState(() {
      _atlasLoading = true;
      _publicAtlas = true;
      _atlasAnswer = null;
    });
    _jumpToBottom();
    try {
      final reply = await _repo.publicAtlasReply(widget.groupId, id, locale);
      if (!mounted || revision != _atlasVisibilityRevision) return;
      if (reply == null) {
        await _premiumAtlas();
        return;
      }
      _addSent(reply);
    } catch (error) {
      if (mounted &&
          revision == _atlasVisibilityRevision &&
          !_checkMembershipError(error)) {
        AppNotice.error(
          context,
          text(
            'Mensagem enviada. Atlas não conseguiu responder.',
            'Message sent. Atlas could not reply.',
            '消息已发到群里，Atlas 暂时无法回复。',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _atlasLoading = false;
          _publicAtlas = false;
        });
      }
    }
  }

  String? _groupAvatarUrl;
  late String _groupName = widget.groupName;
  String _visibility = 'private';
  bool _changingGroup = false;
  String _groupDescription = '';
  String _groupRole = 'member';
  bool _muted = false;
  bool _togglingMute = false;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _groupAvatarUrl = widget.groupAvatarUrl;
    _scroll.addListener(_onScroll);
    _draft.addListener(_draftChanged);
    WidgetsBinding.instance.addObserver(this);
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _poll());
    _reload(reuse: true);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _recordingTimer?.cancel();
    unawaited(_audioCapture?.dispose().catchError((_) {}));
    WidgetsBinding.instance.removeObserver(this);
    _draft.removeListener(_draftChanged);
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

  void _applyDetails(CommunityGroup group) {
    _members = group.members;
    _membersFailed = false;
    if (group.name.trim().isNotEmpty) _groupName = group.name;
    _groupAvatarUrl = group.avatarUrl ?? _groupAvatarUrl;
    _visibility = group.visibility;
    _groupDescription = group.description;
    _groupRole = group.role;
    _mentioned.removeWhere((id, _) => !_members.any((m) => m.userId == id));
  }

  bool _lostAccess = false;
  bool _checkMembershipError(Object error) {
    if (error is! ApiException ||
        ![100008, 100011].contains(error.serverCode)) {
      return false;
    }
    _pollTimer?.cancel();
    _repo.clearChatCache();
    _messageRevision++;
    _atlasVisibilityRevision++;
    setState(() {
      _lostAccess = true;
      _scores = const [];
      _messages = const [];
      _members = const [];
      _goals = const [];
      _atlasAnswer = null;
      _replyingTo = null;
      _groupRole = 'member';
    });
    return true;
  }

  Future<void> _reload({bool reuse = false}) async {
    _messageRevision++;
    _idleChecks = 0;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        _repo.listMessages(widget.groupId, reuse: reuse),
        _repo
            .groupGoals(widget.groupId, reuse: reuse)
            .then<Object>((items) => items, onError: (Object error) => error),
        _repo.groupDetail(widget.groupId),
      ]);
      final messages = results[0] as List<CommunityMessage>
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      if (!mounted) return;
      setState(() {
        _messages = messages;
        final group = results[2] as CommunityGroup;
        _applyDetails(group);
        _goalLoadFailed = results[1] is! List<CommunityGoal>;
        final goals = _goalLoadFailed
            ? _goals
            : CommunityGoal.standings(results[1] as List<CommunityGoal>);
        if (goals.firstOrNull?.id != _goals.firstOrNull?.id) {
          _scores = const [];
          _atlasAnswer = null;
          _rating = null;
        }
        _goals = goals;
        _muted = group.messageMuted;
        _loading = false;
      });
      if (_goals.isNotEmpty) unawaited(_refreshScores(reuse: reuse));
      if (messages.isNotEmpty) {
        unawaited(
          _repo
              .markMessagesRead(widget.groupId, lastMessageId: messages.last.id)
              .catchError((_) {}),
        );
      }
      _jumpToBottom();
    } catch (error) {
      if (!mounted || _checkMembershipError(error)) return;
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

  void _draftChanged() {
    if (mounted) setState(() {});
  }

  String text(String pt, String en, String zh) =>
      switch (Localizations.localeOf(context).languageCode) {
        'en' => en,
        'zh' => zh,
        _ => pt,
      };
  RegExpMatch? get _mentionMatch {
    final caret = _draft.selection.isValid
        ? _draft.selection.baseOffset
        : _draft.text.length;
    if (caret < 0 || caret > _draft.text.length) return null;
    return RegExp(
      r'(^|\s)@([^\s@]*)$',
    ).firstMatch(_draft.text.substring(0, caret));
  }

  List<CommunityMember> get _mentionMembers {
    final match = _mentionMatch;
    if (match == null) return const [];
    final query = match.group(2)!.toLowerCase();
    return _members
        .where((m) => !m.isMe && m.displayName.toLowerCase().contains(query))
        .toList();
  }

  void _selectMention(CommunityMember? member, {bool atlas = false}) {
    final match = _mentionMatch;
    if (match == null) return;
    final caret = _draft.selection.isValid
        ? _draft.selection.baseOffset
        : _draft.text.length;
    final start = match.start + match.group(1)!.length;
    final inserted = atlas ? '@Atlas ' : '@${member?.displayName ?? 'Todos'} ';
    if (member == null) {
      if (!atlas) _mentionAll = true;
    } else {
      _mentioned[member.userId] = member.displayName;
    }
    _draft.value = TextEditingValue(
      text: _draft.text.replaceRange(start, caret, inserted),
      selection: TextSelection.collapsed(offset: start + inserted.length),
    );
    _draftFocus.requestFocus();
  }

  bool _containsMention(String content, String name) => RegExp(
    '(^|\\s)@${RegExp.escape(name)}(?=\\s|[.,!?]|\$)',
  ).hasMatch(content);
  void _reply(CommunityMessage message) {
    if (message.isRecalled) return;
    setState(() => _replyingTo = message);
    _draftFocus.requestFocus();
  }

  Future<void> _send() async {
    final content = _draft.text.trim();
    if (content.isEmpty || _sending) return;
    final atlas = _isAtlasDraft;
    if (atlas && (_atlasLoading || _checkingAtlas)) return;
    if (atlas &&
        content
                .replaceFirstMapped(_atlasTag, (m) => m.group(1)!)
                .trim()
                .runes
                .length >
            1500) {
      AppNotice.error(
        context,
        text(
          'Use até 1.500 caracteres.',
          'Use up to 1,500 characters.',
          '问题最多 1500 字。',
        ),
      );
      return;
    }
    final locale = text('pt', 'en', 'zh');
    final revision = _atlasVisibilityRevision;
    final reply = _replyingTo;
    final mentions = _mentioned.entries
        .where((m) => _containsMention(content, m.value))
        .map((m) => m.key)
        .toList();
    final all = _mentionAll && _containsMention(content, 'Todos');
    setState(() => _sending = true);
    try {
      if (atlas) {
        final access = await _repo.askAtlas(widget.groupId, locale: locale);
        if (!mounted || revision != _atlasVisibilityRevision) return;
        if (!access.premium) {
          await _premiumAtlas();
          return;
        }
      }
      final sent = await _sendContent(
        content,
        replyToId: reply?.id,
        mentions: mentions,
        mentionAll: all,
      );
      if (sent != null && mounted) {
        if (_draft.text.trim() == content) {
          _draft.clear();
          _mentioned.clear();
          _mentionAll = false;
        }
        if (_replyingTo?.id == reply?.id) setState(() => _replyingTo = null);
        if (atlas && revision == _atlasVisibilityRevision) {
          await _publicReply(sent.id, locale, revision);
        }
      }
    } catch (error) {
      if (mounted && !_checkMembershipError(error)) {
        AppNotice.error(
          context,
          text(
            'Falha ao verificar a assinatura.',
            'Could not check membership.',
            '无法验证会员资格，请重试。',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _addSent(CommunityMessage message) {
    _idleChecks = 0;
    _messageRevision++;
    setState(
      () =>
          _messages = [..._messages.where((m) => m.id != message.id), message]
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
    );
    _jumpToBottom(smooth: true);
  }

  Future<CommunityMessage?> _sendContent(
    String content, {
    String? replyToId,
    List<String> mentions = const [],
    bool mentionAll = false,
  }) async {
    try {
      final message = await _repo.sendMessage(
        widget.groupId,
        content,
        replyToMessageId: replyToId,
        mentionedUserIds: mentions,
        mentionAll: mentionAll,
      );
      if (!mounted) return null;
      _addSent(message);
      return message;
    } catch (error) {
      if (mounted) {
        AppNotice.error(
          context,
          error.toString().contains('community_text_filtered')
              ? text(
                  'Revise a mensagem. Ameaças e ofensas não são permitidas.',
                  'Please revise your message. Threats and abuse are not allowed.',
                  '消息含威胁或侮辱性内容，请修改后发送。',
                )
              : error.toString(),
        );
      }
      return null;
    }
  }

  Future<void> _like(CommunityMessage message) async {
    if (message.isRecalled || !_liking.add(message.id)) return;
    final liked =
        _likes[message.id]?['likedByMe'] as bool? ?? message.likedByMe;
    setState(() {});
    try {
      final result = await _repo.setMessageLike(
        widget.groupId,
        message.id,
        !liked,
      );
      if (mounted) {
        setState(() {
          _likes[message.id] = result;
          _messageRevision++;
        });
      }
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    } finally {
      _liking.remove(message.id);
      if (mounted) setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _pollTimer?.cancel();
    if (state != AppLifecycleState.resumed && _recording) {
      unawaited(_finishRecording(send: false));
    }
    if (state == AppLifecycleState.resumed) {
      _idleChecks = 0;
      unawaited(_poll());
      _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _poll());
    }
  }

  int _idleChecks = 0;
  Future<void> _poll() async {
    if (_lostAccess ||
        _polling ||
        _loading ||
        _sending ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    // Busy chats stay at 5s. Quiet chats check every 10s, then every 15s.
    if (_idleChecks >= 6) {
      _idleChecks++;
      final interval = _idleChecks >= 18 ? 3 : 2;
      if (_idleChecks % interval != 0) return;
    }
    _polling = true;
    final revision = _messageRevision;
    try {
      final messages = await _repo.listMessages(widget.groupId);
      if (!mounted || revision != _messageRevision) return;
      final follow = !_awayFromBottom;
      final latest = messages.isEmpty ? null : messages.last.id;
      final previous = _messages.isEmpty ? null : _messages.last.id;
      setState(() {
        _messages = messages;
        _likes.removeWhere((key, _) => !_liking.contains(key));
      });
      if (latest != previous) {
        _idleChecks = 0;
      } else if (_idleChecks < 6) {
        _idleChecks++;
      }
      if (latest != null && latest != previous) {
        unawaited(
          _repo
              .markMessagesRead(widget.groupId, lastMessageId: latest)
              .catchError((_) {}),
        );
        if (follow) _jumpToBottom();
      }
    } catch (error) {
      if (mounted && revision == _messageRevision) _checkMembershipError(error);
    } finally {
      _polling = false;
    }
  }

  Future<void> _retryMembers() async {
    try {
      final members = await _repo.groupMembers(widget.groupId);
      if (mounted) {
        setState(() {
          _members = members;
          _membersFailed = false;
        });
      }
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    }
  }

  /// 原型「Check-in de hoje」：按指标勾选后把运动/身体状况卡片发进群聊。
  Future<void> _openCheckin() async {
    final content = await CheckinSheet.show(context, source: _metricsSource);
    if (content == null || !mounted) return;
    await _sendContent(content);
  }

  bool get _canEditGroup => _groupRole == 'owner' || _groupRole == 'admin';

  /// 消息免打扰：静音后普通消息不推送，只有被 @ 时才通知。
  /// 与群详情页的 Avisos 开关共用同一个后端设置。
  Future<void> _toggleMuted() async {
    if (_togglingMute) return;
    final next = !_muted;
    setState(() {
      _muted = next;
      _togglingMute = true;
    });
    try {
      await _repo.updateNotificationSettings(widget.groupId, muted: next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _muted = !next);
      AppNotice.error(context, error.toString());
    } finally {
      if (mounted) setState(() => _togglingMute = false);
    }
  }

  bool get _owner => _groupRole == 'owner';
  bool _canManageMember(CommunityMember m) =>
      !m.isMe &&
      m.role != 'owner' &&
      (_owner || (_groupRole == 'admin' && m.role == 'member'));

  Future<void> _openGroupDetails() async {
    if (_loading || _changingGroup || _lostAccess) return;
    _draftFocus.unfocus();
    _changingGroup = true;
    try {
      final group = await _repo.groupDetail(widget.groupId);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      setState(() => _applyDetails(group));
    } catch (error) {
      if (!mounted || _checkMembershipError(error)) return;
      AppNotice.error(
        context,
        text(
          'Não foi possível carregar o grupo.',
          'Could not load group.',
          '无法加载群资料，请重试',
        ),
      );
      return;
    } finally {
      _changingGroup = false;
    }
    if (!mounted) return;
    final run = await showModalBottomSheet<Future<void> Function()>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x66080a0e),
      builder: (sheet) {
        VoidCallback closeThen(Future<void> Function() action) =>
            () => Navigator.pop(sheet, action);
        Widget panel(List<Widget> rows) => Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: CommunityStyle.card,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0)
                  const Divider(
                    indent: 36,
                    height: 1,
                    color: CommunityStyle.stroke,
                  ),
                row,
              ],
            ],
          ),
        );
        final photos = _messages.reversed
            .where((m) => !m.isRecalled && (m.photoUrl?.isNotEmpty ?? false))
            .toList();
        return _ChatSheetFrame(
          folha: true,
          title: text('Dados do grupo', 'Group details', '群资料'),
          child: ListView(
            key: const Key('group-details'),
            padding: EdgeInsets.zero,
            children: [
              Center(
                child: InkResponse(
                  key: const Key('group-avatar-edit'),
                  onTap: _canEditGroup && !_uploadingAvatar
                      ? closeThen(_changeGroupAvatar)
                      : null,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CommunityAvatar(
                        name: _groupName,
                        avatarUrl: _groupAvatarUrl,
                        size: 88,
                      ),
                      if (_canEditGroup)
                        const CircleAvatar(
                          radius: 16,
                          backgroundColor: CommunityStyle.textBright,
                          child: Icon(
                            Icons.photo_camera_outlined,
                            size: 17,
                            color: Color(0xff161b21),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _groupName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Urbanist',
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_members.length} ${text('participantes', 'members', '名成员')} · ${_visibility == 'private' ? text('Privado', 'Private', '私密群') : text('Público', 'Public', '公开群')}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: CommunityStyle.text50,
                  fontSize: 13,
                  fontFamily: 'Urbanist',
                ),
              ),
              if (_groupDescription.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 2),
                  child: Text(
                    _groupDescription,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: CommunityStyle.text72,
                      fontFamily: 'Urbanist',
                      height: 1.4,
                    ),
                  ),
                ),
              panel([
                _SheetAction(
                  icon: _muted
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_none,
                  label: _muted
                      ? context.l10n.communityChatUnmute
                      : context.l10n.communityChatMute,
                  onTap: closeThen(_toggleMuted),
                ),
                _SheetAction(
                  icon: Icons.flag_outlined,
                  label: text(
                    'Atividades do grupo',
                    'Group activities',
                    '小组活动',
                  ),
                  subtitle:
                      _goals.firstOrNull?.title ??
                      (_canEditGroup
                          ? text('Criar atividade', 'Create activity', '创建活动')
                          : null),
                  onTap: closeThen(_activities),
                ),
                if (_hasLiveGoal)
                  _SheetAction(
                    icon: Icons.auto_awesome_outlined,
                    label: text(
                      'Atlas · Placar ao vivo',
                      'Atlas · Live standings',
                      'Atlas · 实时排名',
                    ),
                    onTap: closeThen(() => _askAtlas()),
                  ),
                _SheetAction(
                  icon: Icons.insights_outlined,
                  label: CommunitySummaryCopy.of(context).t('openSummary'),
                  onTap: closeThen(_openGroupSummary),
                ),
              ]),
              if (_canEditGroup)
                panel([
                  _SheetAction(
                    icon: Icons.edit_outlined,
                    label: _owner
                        ? text('Editar grupo', 'Edit group', '编辑群资料')
                        : text('Editar descrição', 'Edit description', '编辑群简介'),
                    onTap: closeThen(_editGroup),
                  ),
                  _SheetAction(
                    icon: Icons.person_add_alt_1_rounded,
                    label: text('Convidar pessoas', 'Invite people', '邀请成员'),
                    onTap: closeThen(_inviteMember),
                  ),
                  if (_owner)
                    _SheetAction(
                      icon: Icons.lock_outline,
                      label: text(
                        'Visibilidade do grupo',
                        'Group visibility',
                        '群可见性',
                      ),
                      onTap: closeThen(_changeVisibility),
                    ),
                ]),
              if (photos.isNotEmpty)
                _SheetAction(
                  icon: Icons.photo_library_outlined,
                  label: text('Fotos recentes', 'Recent photos', '最近的群照片'),
                  subtitle: '${photos.length}',
                  onTap: closeThen(
                    () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => _ChatSheetFrame(
                        folha: true,
                        title: text(
                          'Fotos recentes',
                          'Recent photos',
                          '最近的群照片',
                        ),
                        child: ListView.builder(
                          itemCount: photos.length,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: GroupPhotoMessage(
                              url: photos[i].photoUrl!,
                              caption: photos[i].authorDisplayName,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              panel([
                _SheetAction(
                  icon: Icons.visibility_outlined,
                  label: CommunitySummaryCopy.of(context).t('consentTitle'),
                  onTap: closeThen(_openConsent),
                ),
                _SheetAction(
                  icon: Icons.block_outlined,
                  label: text('Pessoas bloqueadas', 'Blocked people', '已屏蔽用户'),
                  onTap: closeThen(_manageBlocks),
                ),
              ]),
              const SizedBox(height: 22),
              Text(
                text('Participantes', 'Members', '群成员'),
                style: const TextStyle(
                  color: CommunityStyle.text72,
                  fontSize: 14,
                  fontFamily: 'Urbanist',
                ),
              ),
              if (_membersFailed)
                TextButton(
                  onPressed: closeThen(_reload),
                  child: Text(text('Recarregar', 'Retry', '重新加载')),
                ),
              for (final m in _members)
                ListTile(
                  key: ValueKey('group-member-${m.userId}'),
                  contentPadding: EdgeInsets.zero,
                  leading: CommunityAvatar(
                    name: m.displayName,
                    avatarUrl: m.avatarUrl,
                    size: 36,
                  ),
                  title: Text(
                    m.isMe ? text('Você', 'You', '你') : m.displayName,
                    style: const TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  subtitle: m.role == 'member'
                      ? null
                      : Text(
                          m.role == 'owner'
                              ? text('Proprietário', 'Owner', '群主')
                              : text('Administrador', 'Admin', '管理员'),
                          style: const TextStyle(
                            color: CommunityStyle.text50,
                            fontFamily: 'Urbanist',
                          ),
                        ),
                  trailing: _canManageMember(m)
                      ? const Icon(
                          Icons.more_horiz,
                          color: CommunityStyle.text72,
                        )
                      : null,
                  onTap: _canManageMember(m)
                      ? closeThen(() => _manageMember(m))
                      : null,
                ),
              TextButton(
                onPressed: closeThen(_exitGroup),
                child: Text(
                  _owner
                      ? text('Dissolver grupo', 'Dissolve group', '解散群组')
                      : text('Sair do grupo', 'Leave group', '退出群组'),
                  style: const TextStyle(
                    color: Color(0xffff9488),
                    fontFamily: 'Urbanist',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || run == null) return;
    _changingGroup = true;
    try {
      await run();
    } catch (_) {
      if (mounted) {
        AppNotice.error(
          context,
          text(
            'Não foi possível concluir. Confira suas permissões.',
            'Could not complete. Check permissions.',
            '操作失败，请检查权限',
          ),
        );
        await _reload();
      }
    } finally {
      _changingGroup = false;
    }
  }

  Future<void> _activities() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupActivitiesPage(
          repository: _repo,
          groupId: widget.groupId,
          groupName: _groupName,
        ),
      ),
    );
    if (mounted) await _reload();
  }

  Future<void> _editGroup() async {
    final changed = await editGroupInfo(
      context,
      name: _groupName,
      description: _groupDescription,
      rename: _owner,
      save: (name, about) async {
        await _repo.updateGroup(
          widget.groupId,
          name: _owner && name != _groupName ? name : null,
          description: about != _groupDescription ? about : null,
        );
      },
    );
    if (changed && mounted) await _reload();
  }

  Future<void> _changeVisibility() async {
    final makePublic = _visibility == 'private';
    final ok = await confirmGroupChange(
      context,
      makePublic
          ? text('Tornar público?', 'Make group public?', '改为公开群？')
          : text('Tornar privado?', 'Make group private?', '改为私密群？'),
      makePublic
          ? text(
              'Qualquer pessoa poderá entrar.',
              'Anyone can join.',
              '任何人都可以加入。',
            )
          : text(
              'Novos membros precisarão de convite ou código.',
              'New members will need an invitation or code.',
              '新成员需要邀请或邀请码。',
            ),
      text('Confirmar', 'Confirm', '确认'),
    );
    if (!ok || !mounted) return;
    await _repo.updateGroupVisibility(
      widget.groupId,
      visibility: makePublic ? 'public' : 'private',
    );
    if (mounted) await _reload();
  }

  Future<void> _manageMember(CommunityMember m) async {
    if (!_canManageMember(m)) return;
    final admin = m.role == 'admin';
    final change = admin
        ? text('Remover como admin', 'Remove admin role', '取消管理员')
        : text('Tornar admin', 'Make admin', '设为管理员');
    final remove = text('Remover do grupo', 'Remove from group', '移出群组');
    final action = await AppFrostedModalSheet.show<String>(
      context,
      waitForExit: true,
      surfaceTint: const Color(0xf5161b21),
      builder: (c) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CommunityAvatar(
              name: m.displayName,
              avatarUrl: m.avatarUrl,
              size: 54,
            ),
            const SizedBox(height: 10),
            Text(
              m.displayName,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontFamily: 'Urbanist',
              ),
            ),
            const SizedBox(height: 16),
            if (_owner)
              _SheetAction(
                icon: Icons.admin_panel_settings_outlined,
                label: change,
                onTap: () => Navigator.pop(c, 'role'),
              ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(
                Icons.person_remove_outlined,
                color: Color(0xffff9488),
              ),
              title: Text(
                remove,
                style: const TextStyle(
                  color: Color(0xffff9488),
                  fontFamily: 'Urbanist',
                ),
              ),
              onTap: () => Navigator.pop(c, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    final kick = action == 'remove';
    final ok = await confirmGroupChange(
      context,
      kick ? remove : change,
      '${m.displayName} · $_groupName',
      text('Confirmar', 'Confirm', '确认'),
    );
    if (!ok || !mounted) return;
    if (kick) {
      await _repo.removeMember(widget.groupId, m.userId);
      if (!mounted) return;
      _mentioned.remove(m.userId);
      _atlasVisibilityRevision++;
      _atlasAnswer = null;
    } else {
      await _repo.updateMemberRole(
        widget.groupId,
        m.userId,
        role: admin ? 'member' : 'admin',
      );
    }
    if (mounted) {
      AppNotice.success(
        context,
        text('Grupo atualizado', 'Group updated', '群组已更新'),
      );
      await _reload();
    }
  }

  Future<void> _exitGroup() async {
    final dissolve = _owner;
    final ok = await confirmGroupChange(
      context,
      _groupName,
      dissolve
          ? text(
              'O grupo será encerrado para todos. Esta ação é irreversível.',
              'Everyone will lose access. This cannot be undone.',
              '解散后所有成员将失去访问权限，无法撤销。',
            )
          : text(
              'Você perderá o acesso a esta conversa.',
              'You will lose access to this chat.',
              '退出后将无法访问群聊。',
            ),
      dissolve
          ? text('Dissolver', 'Dissolve', '解散群组')
          : text('Sair', 'Leave', '退出群组'),
    );
    if (!mounted || !ok) return;
    if (dissolve) {
      await _repo.dissolveGroup(widget.groupId);
    } else {
      await _repo.leaveGroup(widget.groupId);
    }
    if (mounted) Navigator.of(context).pop();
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
      AppNotice.error(context, error.toString());
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _inviteMember() async {
    if (!_canEditGroup) return;
    await GroupInviteSheet.show(
      context,
      repository: _repo,
      groupId: widget.groupId,
      groupName: _groupName,
    );
    if (mounted) await _reload();
  }

  Future<void> _openGroupSummary() async {
    await GroupSummarySheet.show(
      context,
      groupId: widget.groupId,
      groupName: _groupName,
      repository: _repo,
      consentStore: widget.consentStore,
    );
  }

  Future<void> _openConsent() => TeamMetricConsentSheet.show(
    context,
    groupId: widget.groupId,
    store: widget.consentStore ?? RemoteGroupMetricConsentStore(_repo),
  );

  @override
  Widget build(BuildContext context) {
    if (_lostAccess) {
      return Scaffold(
        backgroundColor: CommunityStyle.chatBase,
        appBar: AppBar(),
        body: Center(
          child: Text(
            text(
              'Você não tem mais acesso a este grupo.',
              'You no longer have access to this group.',
              '你已无法访问此群组。',
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }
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
                          if (!_lostAccess) _goalStrip(_goals.firstOrNull),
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
      height: 56,
      padding: const EdgeInsets.only(left: 4, right: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: CommunityStyle.textBright,
            ),
          ),
          Expanded(
            child: InkWell(
              key: const Key('group-chat-title'),
              onTap: _openGroupDetails,
              borderRadius: BorderRadius.circular(18),
              child: Row(
                children: [
                  CommunityAvatar(
                    name: _groupName,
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
                          _groupName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CommunityStyle.textBright,
                            fontFamily: 'Urbanist',
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            height: 20 / 15,
                          ),
                        ),
                        Text(
                          _atlasLoading
                              ? text(
                                  'Atlas está digitando…',
                                  'Atlas is typing…',
                                  'Atlas 正在输入…',
                                )
                              : _members.isEmpty
                              ? context.l10n.communityMemberCount(0)
                              : _members
                                    .where((m) => !m.isMe)
                                    .followedBy(_members.where((m) => m.isMe))
                                    .map(
                                      (m) => m.isMe
                                          ? text('você', 'you', '你')
                                          : m.displayName,
                                    )
                                    .join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _atlasLoading
                                ? const Color(0xFFFF6900)
                                : CommunityStyle.text50,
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
          IconButton(
            key: const Key('group-chat-menu'),
            tooltip: text('Dados do grupo', 'Group details', '群资料'),
            onPressed: _openGroupDetails,
            icon: const Icon(
              Icons.more_horiz,
              color: CommunityStyle.text72,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openStandings() async {
    if (_lostAccess || ModalRoute.of(context)?.isCurrent != true) return;
    final goal = _goals.firstOrNull;
    _draftFocus.unfocus();
    final open = await GroupStandingsSheet.show(
      context,
      name: _groupName,
      avatar: _groupAvatarUrl,
      goal: goal,
      entries: _scores,
      repository: _repo,
      groupId: widget.groupId,
      onError: (error) {
        if (mounted) _checkMembershipError(error);
      },
      onUpdate: (goals, rows) {
        if (!mounted || _lostAccess) return;
        _scoreRequest++;
        setState(() {
          _goalLoadFailed = false;
          _goals = goals;
          _scores = rows;
        });
      },
    );
    if (mounted && open == true && !_lostAccess) {
      _jumpToBottom();
      _draftFocus.requestFocus();
    }
  }

  Widget _goalStrip(CommunityGoal? goal) {
    final me = _scores.where((r) => r.isMe).firstOrNull;
    final subtitle = goal == null
        ? (_loading
              ? '…'
              : _goalLoadFailed
              ? text('Toque para tentar novamente', 'Tap to retry', '点击重试')
              : text('Nenhuma disputa ativa', 'No active contest', '暂无进行中的比赛'))
        : _scores.isEmpty
        ? text('Sem resultados ainda', 'No results yet', '暂无成绩')
        : _scores
              .take(3)
              .map(
                (r) =>
                    "${r.isMe ? text('você', 'you', '你') : r.displayName} ${standingValue(r.currentValue, goal)}",
              )
              .join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Material(
        color: const Color(0x15ffffff),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('group-chat-ranking'),
          onTap: _loading ? null : _openStandings,
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: CommunityStyle.chatGlassEdge),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.emoji_events_outlined,
                  size: 18,
                  color: CommunityStyle.textBright,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal?.hasEnded == true
                            ? "${goal!.title} · ${text('Encerrada', 'Ended', '已结束')}"
                            : goal?.title ??
                                  text(
                                    'Ranking do grupo',
                                    'Group ranking',
                                    '群排名',
                                  ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Urbanist',
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                          height: 17 / 13,
                          color: CommunityStyle.textBright,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Urbanist',
                          fontSize: 13,
                          height: 17 / 13,
                          color: CommunityStyle.text50,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (me != null && goal != null)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${me.rank}º',
                        style: const TextStyle(
                          fontFamily: 'Urbanist',
                          fontSize: 24,
                          height: 1.1,
                          fontWeight: FontWeight.w300,
                          color: CommunityStyle.textBright,
                        ),
                      ),
                      Text(
                        "${text('de', 'of', '共')} ${_scores.length}",
                        style: const TextStyle(
                          fontFamily: 'Urbanist',
                          color: CommunityStyle.text50,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  )
                else
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: CommunityStyle.text50,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double get _contentTopInset => MediaQuery.paddingOf(context).top + 132;

  /// 输入框实测约 136px（外 22+14、内 11+10、文本行 24、间隔 12、按钮 38），
  /// 再加安全区与 24px 呼吸位 —— 最后一条消息不再被输入框压住。
  double get _contentBottomInset =>
      176 +
      MediaQuery.paddingOf(context).bottom +
      (_replyingTo != null ? 64 : 0) +
      (_mentionMatch != null ? 160 : 0);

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
    if (_messages.isEmpty && !_atlasLoading && _atlasAnswer == null) {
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
        itemCount:
            _messages.length + (_atlasLoading || _atlasAnswer != null ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _messages.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSvgIcon(
                    AppSvgAssets.atlas,
                    size: 18,
                    color: CommunityStyle.textBright,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _publicAtlas
                              ? 'Atlas'
                              : text(
                                  'Atlas · Só você',
                                  'Atlas · Only you',
                                  'Atlas · 仅你可见',
                                ),
                          style: TextStyle(
                            color: Color(0xffff6900),
                            fontFamily: 'Urbanist',
                            fontSize: 13,
                          ),
                        ),
                        if (_atlasLoading)
                          const _RankTypingDots()
                        else ...[
                          Text(
                            _atlasAnswer!,
                            style: const TextStyle(
                              fontFamily: 'Urbanist',
                              fontSize: 15,
                              height: 1.4,
                              color: CommunityStyle.text72,
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.copy_outlined, size: 15),
                                tooltip: MaterialLocalizations.of(
                                  context,
                                ).copyButtonLabel,
                                onPressed: () => Clipboard.setData(
                                  ClipboardData(text: _atlasAnswer!),
                                ),
                              ),
                              if (_hasLiveGoal)
                                for (final positive in [true, false])
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: positive
                                        ? text('Útil', 'Helpful', '有帮助')
                                        : text(
                                            'Não ajudou',
                                            'Not helpful',
                                            '没有帮助',
                                          ),
                                    icon: Icon(
                                      positive
                                          ? Icons.thumb_up_outlined
                                          : Icons.thumb_down_outlined,
                                      size: 15,
                                      color: _rating == positive
                                          ? const Color(0xffff6900)
                                          : CommunityStyle.text50,
                                    ),
                                    onPressed: _ratingBusy
                                        ? null
                                        : () => _rate(positive),
                                  ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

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
                key: _messageKeys.putIfAbsent(message.id, () => GlobalKey()),
                message: message,
                startsCluster: startsCluster,
                endsCluster: endsCluster,
                onLongPress: () => _messageActions(message),
                onReply: () => _reply(message),
                onLike: _liking.contains(message.id)
                    ? null
                    : () => _like(message),
                likeCount:
                    (_likes[message.id]?['likeCount'] as num?)?.toInt() ??
                    message.likeCount,
                likedByMe:
                    _likes[message.id]?['likedByMe'] as bool? ??
                    message.likedByMe,
                onQuote: () => _jumpToMessage(message.replyToId),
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
  Future<void> _moderate(CommunityMessage m, bool block) async {
    final options = block
        ? {'block': text('Bloquear', 'Block', '确认屏蔽')}
        : {
            'spam': text('Spam ou golpe', 'Spam or scam', '广告或诈骗'),
            'harassment': text(
              'Assédio ou bullying',
              'Harassment or bullying',
              '骚扰或霸凌',
            ),
            'hate': text('Discurso de ódio', 'Hate speech', '仇恨言论'),
            'sexual': text('Conteúdo sexual', 'Sexual content', '色情内容'),
            'violence': text(
              'Ameaça ou violência',
              'Threats or violence',
              '威胁或暴力',
            ),
            'other': text('Outro motivo', 'Other', '其他原因'),
          };
    final choice = await AppFrostedModalSheet.show<String>(
      context,
      waitForExit: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  block
                      ? text(
                          'Bloquear ${m.authorDisplayName}?',
                          'Block ${m.authorDisplayName}?',
                          '屏蔽 ${m.authorDisplayName}？',
                        )
                      : text(
                          'Por que você está denunciando?',
                          'Why are you reporting this?',
                          '请选择举报原因',
                        ),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  block
                      ? text(
                          'Você deixará de ver mensagens e stories dessa pessoa em todos os grupos. Ela ainda poderá ver suas mensagens.',
                          'Their messages and stories will be hidden in all groups. They can still see your messages.',
                          '所有群聊将隐藏此人的消息和动态，对方仍可看到你的消息。',
                        )
                      : text(
                          'A equipe BYND vai analisar a mensagem.',
                          'The BYND team will review the message.',
                          'BYND 团队会审核这条消息。',
                        ),
                ),
              ),
              for (final option in options.entries)
                ListTile(
                  title: Text(option.value),
                  trailing: Icon(
                    block ? Icons.block : Icons.chevron_right_rounded,
                    color: block
                        ? const Color(0xffff9288)
                        : CommunityStyle.text50,
                  ),
                  onTap: () => Navigator.pop(ctx, option.key),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    try {
      if (block) {
        await _repo.blockAuthor(widget.groupId, m.id);
        if (!mounted) return;
        _messageRevision++;
        setState(() {
          _atlasVisibilityRevision++;
          _atlasAnswer = null;

          _messages = _messages
              .where((row) => row.authorUserId != m.authorUserId)
              .toList();
          if (_replyingTo?.authorUserId == m.authorUserId) _replyingTo = null;
        });
        await _reload();
      } else {
        await _repo.reportMessage(widget.groupId, m.id, choice);
      }
      if (mounted) {
        AppNotice.success(
          context,
          block
              ? text('Pessoa bloqueada', 'Person blocked', '已屏蔽该用户')
              : text('Denúncia enviada', 'Report submitted', '举报已提交'),
        );
      }
    } catch (_) {
      if (mounted) {
        AppNotice.error(
          context,
          text(
            'Não foi possível concluir. Tente novamente.',
            'Could not complete this action. Try again.',
            '操作失败，请重试',
          ),
        );
      }
    }
  }

  Future<void> _manageBlocks() async {
    try {
      final people = await _repo.blockedPeople();
      if (!mounted) return;
      final id = await AppFrostedModalSheet.show<String>(
        context,
        waitForExit: true,
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    text('Pessoas bloqueadas', 'Blocked people', '已屏蔽用户'),
                    style: const TextStyle(fontSize: 19),
                  ),
                ),
                if (people.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      text('Ninguém bloqueado', 'No blocked users', '暂无已屏蔽用户'),
                    ),
                  ),
                for (final p in people)
                  ListTile(
                    title: Text(p['name'] as String),
                    trailing: TextButton(
                      onPressed: () => Navigator.pop(ctx, p['id']),
                      child: Text(text('Desbloquear', 'Unblock', '解除屏蔽')),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || id == null) return;
      await _repo.unblockPerson(id);
      if (mounted) await _reload();
    } catch (_) {
      if (mounted) {
        AppNotice.error(
          context,
          text('Tente novamente', 'Please try again', '操作失败，请重试'),
        );
      }
    }
  }

  Future<void> _messageActions(CommunityMessage message) async {
    if (message.isRecalled) return;
    _draftFocus.unfocus();
    final liked =
        _likes[message.id]?['likedByMe'] as bool? ?? message.likedByMe;
    final action = await AppFrostedModalSheet.show<String>(
      context,
      waitForExit: true,
      surfaceTint: const Color(0xF2161B21),
      builder: (ctx) {
        Widget shortcut(
          String id,
          IconData icon,
          String label, {
          bool active = false,
        }) => Expanded(
          child: Material(
            color: const Color(0x0FFFFFFF),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.pop(ctx, id),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 2,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 22,
                      color: active ? const Color(0xffff7829) : Colors.white,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Urbanist',
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        Widget option(
          String id,
          IconData icon,
          String label, {
          bool danger = false,
        }) {
          final color = danger
              ? const Color(0xffff9187)
              : CommunityStyle.textBright;
          return ListTile(
            leading: Icon(icon, size: 20, color: color),
            title: Text(
              label,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 15,
                color: color,
              ),
            ),
            onTap: () => Navigator.pop(ctx, id),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CommunityAvatar(
                    name: message.authorDisplayName,
                    avatarUrl: message.authorAvatarUrl,
                    size: 36,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.authorDisplayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Urbanist',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          message.content,
                          maxLines: 2,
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
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: CommunityStyle.text72,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  shortcut(
                    'reply',
                    Icons.reply_rounded,
                    text('Responder', 'Reply', '回复'),
                  ),
                  const SizedBox(width: 8),
                  shortcut(
                    'copy',
                    Icons.copy_outlined,
                    text('Copiar', 'Copy', '复制'),
                  ),
                  if (!message.isMine) ...[
                    const SizedBox(width: 8),
                    shortcut(
                      'like',
                      liked ? Icons.favorite : Icons.favorite_border,
                      text('Dar força', 'Like', '点赞'),
                      active: liked,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Material(
                color: const Color(0x0FFFFFFF),
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  children: [
                    if (!message.isMine && message.authorUserId.isNotEmpty) ...[
                      option(
                        'report',
                        Icons.flag_outlined,
                        text('Denunciar mensagem', 'Report message', '举报消息'),
                      ),
                    ],
                    if (!message.isMine &&
                        message.authorUserId.isNotEmpty &&
                        message.authorUserId != 'atlas') ...[
                      const Divider(
                        indent: 54,
                        height: 1,
                        color: Color(0x16FFFFFF),
                      ),
                      option(
                        'block',
                        Icons.block_rounded,
                        text('Bloquear pessoa', 'Block person', '屏蔽用户'),
                        danger: true,
                      ),
                    ],
                    if (message.canRecall)
                      option(
                        'recall',
                        Icons.undo_rounded,
                        text('Retirar mensagem', 'Recall message', '撤回消息'),
                      ),
                    if (message.isMine)
                      option(
                        'delete',
                        Icons.delete_outline_rounded,
                        text('Apagar', 'Delete', '删除'),
                        danger: true,
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    if (action == null || !mounted) return;
    if (action == 'block' || action == 'report') {
      await _moderate(message, action == 'block');
      return;
    }
    if (action == 'reply') {
      _reply(message);
      return;
    }
    if (action == 'like') {
      await _like(message);
      return;
    }
    if (action == 'copy') {
      await Clipboard.setData(ClipboardData(text: message.content));
      return;
    }
    try {
      if (action == 'recall') {
        await _repo.recallMessage(widget.groupId, message.id);
      } else {
        await _repo.deleteMessage(widget.groupId, message.id);
      }
      if (mounted) await _reload();
    } catch (error) {
      if (!mounted) return;
      AppNotice.error(context, error.toString());
    }
  }

  Future<void> _jumpToMessage(String? id) async {
    if (id == null || !_scroll.hasClients) return;
    final target = _messages.indexWhere((m) => m.id == id);
    if (target < 0) {
      AppNotice.error(
        context,
        text(
          'A mensagem não está nas mensagens carregadas.',
          'The original message is outside the loaded history.',
          '原消息不在当前已加载的记录中。',
        ),
      );
      return;
    }
    double low = 0, high = _scroll.position.maxScrollExtent;
    for (var i = 0; i < 10 && mounted; i++) {
      final targetContext = _messageKeys[id]?.currentContext;
      if (targetContext != null && targetContext.mounted) {
        await Scrollable.ensureVisible(
          targetContext,
          alignment: .35,
          duration: const Duration(milliseconds: 220),
        );
        return;
      }
      _scroll.jumpTo((low + high) / 2);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final visible = _messages
          .asMap()
          .entries
          .where((e) => _messageKeys[e.value.id]?.currentContext != null)
          .map((e) => e.key)
          .toList();
      if (visible.isEmpty) return;
      if (target < visible.first) {
        high = _scroll.offset;
      } else if (target > visible.last) {
        low = _scroll.offset;
      }
    }
  }

  Future<void> _startRecording() async {
    if (_startingRecording || _recording || _sending || _finishingRecording) {
      return;
    }
    _draftFocus.unfocus();
    setState(() => _startingRecording = true);
    try {
      await _audio.start();
      if (!mounted) {
        await _audio.cancel();
        return;
      }
      setState(() {
        _recording = true;
        _recordedSeconds = 0;
      });
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _recordedSeconds++);
        if (_recordedSeconds >= 120) unawaited(_finishRecording(send: false));
      });
    } catch (error) {
      if (mounted) {
        AppNotice.error(
          context,
          text(
            'Não foi possível gravar. Verifique a permissão do microfone.',
            'Could not record. Check microphone permission.',
            '无法录音，请检查麦克风权限。',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _startingRecording = false);
    }
  }

  Future<void> _finishRecording({bool send = true}) async {
    if (!_recording) return;
    _recordingTimer?.cancel();
    setState(() {
      _recording = false;
      _finishingRecording = true;
    });
    try {
      final audio = await _audio.stop();
      if (!mounted) return;
      if (audio == null || audio.durationMs < 500) {
        AppNotice.error(
          context,
          text(
            'Grave por pelo menos meio segundo.',
            'Record for at least half a second.',
            '请录制至少半秒。',
          ),
        );
        return;
      }
      setState(() {
        _pendingAudio = audio;
        _pendingAudioRequestId = DateTime.now().microsecondsSinceEpoch
            .toRadixString(36);
      });
      if (send) await _sendAudio();
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    } finally {
      if (mounted) setState(() => _finishingRecording = false);
    }
  }

  Future<void> _discardAudio() async {
    _recordingTimer?.cancel();
    setState(() {
      _recording = false;
      _pendingAudio = null;
    });
    try {
      await _audio.cancel();
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    }
  }

  Future<void> _sendAudio() async {
    final audio = _pendingAudio;
    if (audio == null || _sending) return;
    final reply = _replyingTo;
    setState(() => _sending = true);
    try {
      final message = await _repo.sendAudioMessage(
        widget.groupId,
        audio.bytes,
        audio.durationMs,
        replyToMessageId: reply?.id,
        clientRequestId: _pendingAudioRequestId,
      );
      if (!mounted) return;
      setState(() {
        _messages = [..._messages, message];
        _messageRevision++;
        _pendingAudio = null;
        if (_replyingTo?.id == reply?.id) _replyingTo = null;
      });
      _jumpToBottom(smooth: true);
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _voiceComposer() => Padding(
    padding: const EdgeInsets.all(10),
    child: Row(
      children: [
        if (_recording)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.circle, color: Color(0xFFEF9A98), size: 10),
          ),
        Text(
          _recording
              ? '${_recordedSeconds ~/ 60}:${(_recordedSeconds % 60).toString().padLeft(2, '0')}'
              : '${((_pendingAudio?.durationMs ?? 0) / 1000).round()}s',
          style: const TextStyle(
            fontFamily: 'Urbanist',
            fontSize: 17,
            color: CommunityStyle.textBright,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            _recording
                ? text('Gravando', 'Recording', '正在录音')
                : text('Áudio pronto', 'Audio ready', '录音已就绪'),
            style: const TextStyle(
              fontFamily: 'Urbanist',
              color: CommunityStyle.text50,
            ),
          ),
        ),
        IconButton(
          tooltip: text('Descartar áudio', 'Discard audio', '丢弃录音'),
          onPressed: _sending ? null : _discardAudio,
          icon: const Icon(Icons.delete_outline, size: 20),
        ),
        IconButton(
          tooltip: text('Enviar áudio', 'Send audio', '发送语音'),
          onPressed: _sending
              ? null
              : () => _recording ? _finishRecording() : _sendAudio(),
          icon: _sending
              ? const AppLoadingIndicator(size: 18, showLabel: false)
              : const Icon(Icons.arrow_upward_rounded, size: 20),
        ),
      ],
    ),
  );

  CommunityGroup get _photoGroup => CommunityGroup.fromJson({
    'id': widget.groupId,
    'name': _groupName,
    'avatarUrl': _groupAvatarUrl,
    'membershipState': 'joined',
  });
  Future<void> _openPhotoCamera() async {
    _draftFocus.unfocus();
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CommunityStoryCapture(
          repository: _repo,
          groups: [_photoGroup],
          messageGroupId: widget.groupId,
          replyToMessageId: _replyingTo?.id,
        ),
      ),
    );
    if (mounted && result == true) {
      setState(() => _replyingTo = null);
      await _reload();
    }
  }

  Future<void> _pickChatPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 2560,
        imageQuality: 88,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      Map<String, dynamic> snapshot = {};
      try {
        snapshot = await _repo.storyContext();
      } catch (_) {}
      if (!mounted) return;
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => CommunityStoryComposer(
            repository: _repo,
            groups: [_photoGroup],
            messageGroupId: widget.groupId,
            replyToMessageId: _replyingTo?.id,
            snapshot: snapshot,
            photoBytes: bytes,
          ),
        ),
      );
      if (mounted && result == true) {
        setState(() => _replyingTo = null);
        await _reload();
      }
    } catch (error) {
      if (mounted) AppNotice.error(context, error.toString());
    }
  }

  Future<void> _attachments() async {
    _draftFocus.unfocus();
    final action = await AppFrostedModalSheet.show<String>(
      context,
      waitForExit: true,
      builder: (c) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('group-photo-gallery'),
            leading: const Icon(Icons.photo_outlined),
            title: Text(text('Foto da galeria', 'Photo library', '相册照片')),
            onTap: () => Navigator.pop(c, 'photo'),
          ),
          ListTile(
            key: const Key('group-checkin'),
            leading: const Icon(Icons.check_circle_outline),
            title: Text(text('Cartão de check-in', 'Check-in card', '打卡数据卡片')),
            onTap: () => Navigator.pop(c, 'checkin'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'photo') {
      await _pickChatPhoto();
    } else if (action == 'checkin') {
      await _openCheckin();
    }
  }

  Widget _mentionPanel() {
    final members = _mentionMembers;
    final atlas = 'atlas'.startsWith(
      (_mentionMatch?.group(2) ?? '').toLowerCase(),
    );
    final all =
        _canEditGroup &&
        'todos'.startsWith((_mentionMatch?.group(2) ?? '').toLowerCase());
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppFrostedSurface(
        fit: StackFit.loose,
        saturation: 1.1,
        tintColor: const Color(0xF21E252B),
        blurSigma: 18,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .24,
          ),
          child: _membersFailed && !atlas
              ? TextButton(
                  onPressed: _retryMembers,
                  child: Text(
                    text('Recarregar membros', 'Reload members', '重新加载成员'),
                  ),
                )
              : members.isEmpty && !all && !atlas
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    text(
                      'Nenhum membro encontrado',
                      'No members found',
                      '未找到匹配成员',
                    ),
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    if (atlas)
                      ListTile(
                        key: const Key('mention-atlas'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: const CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(0x22FF6900),
                          child: AppSvgIcon(
                            AppSvgAssets.atlas,
                            size: 18,
                            color: Color(0xffff8737),
                          ),
                        ),
                        title: const Text(
                          'Atlas',
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 15,
                            color: Colors.white,
                          ),
                        ),
                        subtitle: Text(
                          text(
                            'Responde no grupo',
                            'Replies in the group',
                            '在群里回复',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Urbanist',
                            color: CommunityStyle.text50,
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Text(
                          'PREMIUM',
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 10,
                            letterSpacing: 1.2,
                            color: Color(0xffff9b58),
                          ),
                        ),
                        onTap: () => _askAtlas(select: true),
                      ),
                    if (_membersFailed)
                      TextButton(
                        onPressed: _retryMembers,
                        child: Text(
                          text(
                            'Recarregar membros',
                            'Reload members',
                            '重新加载成员',
                          ),
                        ),
                      ),
                    if (all)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(0x12FFFFFF),
                          child: Icon(
                            Icons.groups_outlined,
                            size: 18,
                            color: CommunityStyle.textBright,
                          ),
                        ),
                        title: const Text(
                          'Todos',
                          style: TextStyle(
                            color: CommunityStyle.textBright,
                            fontFamily: 'Urbanist',
                            fontSize: 15,
                          ),
                        ),
                        onTap: () => _selectMention(null),
                      ),
                    for (final member in members)
                      InkWell(
                        key: ValueKey('mention-${member.userId}'),
                        onTap: () => _selectMention(member),
                        child: Container(
                          height: 52,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0x0FFFFFFF)),
                            ),
                          ),
                          child: Row(
                            children: [
                              CommunityAvatar(
                                name: member.displayName,
                                avatarUrl: member.avatarUrl,
                                size: 32,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  member.displayName,
                                  style: const TextStyle(
                                    fontFamily: 'Urbanist',
                                    color: CommunityStyle.textBright,
                                    fontSize: 15,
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
      ),
    );
  }

  Widget _replyPreview() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: AppFrostedSurface(
      fit: StackFit.loose,
      saturation: 1.5,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        key: const Key('group-reply-preview'),
        padding: const EdgeInsets.only(left: 12, top: 5, bottom: 5, right: 6),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(width: 2, color: CommunityStyle.text50),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _replyingTo!.authorDisplayName,
                    style: const TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: CommunityStyle.textBright,
                    ),
                  ),
                  Text(
                    _replyingTo!.content,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 13,
                      color: CommunityStyle.text72,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: text('Não responder', 'Cancel reply', '取消回复'),
              onPressed: () => setState(() => _replyingTo = null),
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ],
        ),
      ),
    ),
  );
  bool get _isAtlasDraft =>
      _atlasTag.hasMatch(_draft.text.trim()) &&
      !_mentioned.values.any(
        (name) =>
            name.toLowerCase() == 'atlas' &&
            _containsMention(_draft.text, name),
      );

  Widget _composer() => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(
      10,
      16,
      10,
      8 + MediaQuery.paddingOf(context).bottom,
    ),
    decoration: const BoxDecoration(gradient: CommunityStyle.composerFade),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_mentionMatch != null) _mentionPanel(),
        if (_isAtlasDraft && _mentionMatch == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.groups_outlined,
                  size: 14,
                  color: Color(0xffff934f),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    text(
                      'Atlas · Pergunta e resposta visíveis no grupo',
                      'Atlas · Question and reply visible to the group',
                      'Atlas · 提问和回复全群可见',
                    ),
                    style: const TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 12,
                      color: CommunityStyle.text72,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_replyingTo != null) _replyPreview(),
        AppFrostedSurface(
          fit: StackFit.loose,
          saturation: 1.5,
          borderRadius: BorderRadius.circular(26),
          blurSigma: 14,
          tintColor: CommunityStyle.chatField,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: CommunityStyle.chatFieldGradient,
            ),
            child: _recording || _pendingAudio != null
                ? _voiceComposer()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 10, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          key: const Key('group-message-draft'),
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
                              key: const Key('group-attachments'),
                              tooltip: text('Anexar', 'Attach', '附件'),
                              icon: Icons.attach_file_rounded,
                              onPressed: _attachments,
                            ),
                            _ComposerAction(
                              key: const Key('group-photo-camera'),
                              tooltip: text('Tirar foto', 'Take photo', '拍照打卡'),
                              icon: Icons.photo_camera_outlined,
                              onPressed: _openPhotoCamera,
                            ),
                            _ComposerAction(
                              key: const Key('group-mention'),
                              tooltip: text('Mencionar', 'Mention', '提及成员'),
                              icon: Icons.alternate_email_rounded,
                              onPressed: _insertAt,
                            ),
                            const Spacer(),
                            _ComposerAction(
                              tooltip: _draft.text.trim().isNotEmpty
                                  ? text('Enviar', 'Send message', '发送消息')
                                  : text('Falar', 'Voice message', '语音消息'),
                              icon: _draft.text.trim().isNotEmpty
                                  ? Icons.arrow_upward_rounded
                                  : Icons.mic_none_rounded,
                              filled: true,
                              loading:
                                  _atlasLoading ||
                                  _sending ||
                                  _startingRecording ||
                                  _finishingRecording,
                              onPressed: _draft.text.trim().isNotEmpty
                                  ? _send
                                  : _startRecording,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    ),
  );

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
class _RankTypingDots extends StatefulWidget {
  const _RankTypingDots();
  @override
  State<_RankTypingDots> createState() => _RankTypingDotsState();
}

class _RankTypingDotsState extends State<_RankTypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  )..repeat();
  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(
      color: CommunityStyle.bubbleOther,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          AnimatedBuilder(
            animation: pulse,
            builder: (_, child) => Opacity(
              opacity: MediaQuery.disableAnimationsOf(context)
                  ? 1
                  : .35 +
                        .65 * (1 - ((pulse.value - i * .18) % 1 * 2 - 1).abs()),
              child: child,
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2),
              child: Icon(Icons.circle, size: 7, color: Color(0xffff6900)),
            ),
          ),
      ],
    ),
  );
}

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
  /// details and summary cards: app.css `--folha-*` tokens — starts ~84px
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
    super.key,
    this.onLongPress,
    this.onReply,
    this.onLike,
    this.onQuote,
    this.likeCount = 0,
    this.likedByMe = false,
  });

  final CommunityMessage message;
  final bool startsCluster;
  final bool endsCluster;
  final VoidCallback? onLongPress;
  final VoidCallback? onReply, onLike, onQuote;
  final int likeCount;
  final bool likedByMe;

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
        maxWidth:
            MediaQuery.sizeOf(context).width *
            (card != null || message.photoUrl != null ? .78 : .67),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: mine && card == null && message.audioUrl == null
            ? const Color(0xFFEDF0F3)
            : mine
            ? const Color(0x26FFFFFF)
            : CommunityStyle.bubbleOther,
        borderRadius: radius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine && startsCluster)
            Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: Text(
                message.authorDisplayName,
                style: TextStyle(
                  color: message.authorUserId == 'atlas'
                      ? const Color(0xffff6900)
                      : CommunityStyle.avatarColor(message.authorUserId),
                  fontFamily: 'Urbanist',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          if (message.replyToContent.isNotEmpty)
            GestureDetector(
              onTap: onQuote,
              child: Container(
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
          else if (message.audioUrl != null)
            GroupAudioMessage(
              url: message.audioUrl!,
              durationMs: message.audioDurationMs,
            )
          else if (message.photoUrl != null)
            GroupPhotoMessage(
              url: message.photoUrl!,
              caption: message.content.replaceFirst(
                RegExp(r'^\[Foto\]\s*'),
                '',
              ),
              mine: mine,
            )
          else if (card != null)
            _CheckinCard(card: card)
          else
            Text(
              message.content,
              style: TextStyle(
                color: mine
                    ? const Color(0xFF1D242A)
                    : CommunityStyle.textBright,
                fontFamily: 'Urbanist',
                fontSize: 15,
                height: 1.32,
              ),
            ),
          if (!message.isRecalled &&
              (card != null || message.photoUrl != null || likeCount > 0))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: ValueKey('message-like-${message.id}'),
                onPressed: onLike,
                style: TextButton.styleFrom(
                  foregroundColor: likedByMe
                      ? const Color(0xFFEF9A98)
                      : CommunityStyle.text72,
                  minimumSize: const Size(44, 32),
                  backgroundColor: CommunityStyle.glass,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: Icon(
                  likedByMe
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 17,
                ),
                label: Text(
                  likeCount > 0 ? '$likeCount' : 'Dar força',
                  style: const TextStyle(fontFamily: 'Urbanist', fontSize: 12),
                ),
              ),
            ),
          Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                time,
                style: TextStyle(
                  color: mine && card == null && message.audioUrl == null
                      ? const Color(0x801D242A)
                      : CommunityStyle.text50,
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
                  ? message.authorUserId == 'atlas'
                        ? const AppSvgIcon(
                            AppSvgAssets.atlas,
                            size: 20,
                            color: CommunityStyle.textBright,
                          )
                        : CommunityAvatar(
                            name: message.authorDisplayName,
                            avatarUrl: message.authorAvatarUrl,
                            size: 28,
                          )
                  : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Dismissible(
              key: ValueKey('reply-swipe-${message.id}'),
              direction: message.isRecalled
                  ? DismissDirection.none
                  : DismissDirection.startToEnd,
              confirmDismiss: (_) async {
                onReply?.call();
                return false;
              },
              background: const Align(
                alignment: Alignment.centerLeft,
                child: Icon(Icons.reply_rounded, color: CommunityStyle.text72),
              ),
              child: GestureDetector(
                onTap: onLongPress,
                onLongPress: onLongPress,
                child: bubble,
              ),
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
                Icon(metric.key.icon, size: 16, color: CommunityStyle.text50),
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

class _ComposerAction extends StatelessWidget {
  const _ComposerAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.filled = false,
    this.loading = false,
    super.key,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled, loading;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? CommunityStyle.textBright : Colors.transparent,
        shape: const CircleBorder(),
        child: InkResponse(
          onTap: loading ? null : onPressed,
          radius: 22,
          child: SizedBox(
            width: filled ? 38 : 38,
            height: 38,
            child: loading
                ? const Center(
                    child: AppLoadingIndicator(size: 18, showLabel: false),
                  )
                : Icon(
                    icon,
                    size: 21,
                    color: filled
                        ? const Color(0xFF14181D)
                        : CommunityStyle.text72,
                  ),
          ),
        ),
      ),
    );
  }
}
