import 'dart:convert';
import 'group_metric_consent.dart';
import '../domain/community_story.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../domain/community_models.dart';

/// 社区模块唯一的数据通道：所有调用都走 `ApiClient.request`，
/// 路径来自 `ApiEndpoints` 里同事铺好的常量，不在这里拼字符串。
class RemoteCommunityRepository {
  RemoteCommunityRepository(this.client, {this.expectedAccessToken});

  final ApiClient client;
  final String? expectedAccessToken;

  Future<Map<String, dynamic>> _call(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final data = await client.request(
      method,
      path,
      body: body,
      expectedAccessToken: expectedAccessToken,
    );
    if (method != 'GET' && !path.endsWith('/messages/read')) {
      if (path.contains('/messages') && !path.endsWith('/block')) {
        _version++;
        _recent.removeWhere((key, _) => key.endsWith('/messages'));
      } else {
        clearChatCache();
      }
    }
    return data;
  }

  // Session-only: never persist private messages or signed media URLs on disk.
  final _recent = <String, ({DateTime until, Map<String, dynamic> data})>{};
  String? _session;
  int _version = 0;
  final _read = <String, String>{};
  void clearChatCache() {
    _version++;
    _recent.clear();
    _read.clear();
  }

  Future<String?> _scope() async {
    final token = await client.tokenProvider();
    if (token != _session) {
      clearChatCache();
      _session = token;
    }
    return token;
  }

  Future<Map<String, dynamic>> _snapshot(
    String path,
    Duration ttl,
    bool reuse,
  ) async {
    final token = await _scope();
    final version = _version;
    final now = DateTime.now();
    _recent.removeWhere((_, v) => !v.until.isAfter(now));
    final cached = _recent[path];
    if (reuse &&
        cached != null &&
        token != null &&
        token.isNotEmpty &&
        (expectedAccessToken == null || expectedAccessToken == token)) {
      return cached.data;
    }
    final data = await _call('GET', path);
    if (token != null &&
        token.isNotEmpty &&
        version == _version &&
        token == _session) {
      _recent.remove(path);
      while (_recent.length >= 30) {
        _recent.remove(_recent.keys.first);
      }
      _recent[path] = (until: now.add(ttl), data: data);
    }
    return data;
  }

  Future<Map<String, dynamic>> activityRequest(
    String method,
    String groupId, {
    String suffix = '',
    Map<String, dynamic>? body,
  }) => _call(
    method,
    '${ApiEndpoints.communityGroupGoals(groupId)}$suffix',
    body: body,
  );

  // ---- 汇总 ----

  /// 社区 Hub：后端按能力门控返回可用分区。
  Future<Map<String, dynamic>> hub() => _call('GET', ApiEndpoints.community);

  // ---- 群组 ----

  Future<List<CommunityGroup>> listGroups() async {
    final data = await _call('GET', ApiEndpoints.communityGroups);
    return (data['items'] as List<Object?>? ?? const [])
        .map((e) => CommunityGroup.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CommunityGroup> createGroup({
    required String name,
    String description = '',
    String visibility = 'private',
  }) async {
    final data = await _call(
      'POST',
      ApiEndpoints.communityGroups,
      body: {
        'name': name,
        'description': description,
        'visibility': visibility,
      },
    );
    return CommunityGroup.fromJson(data);
  }

  Future<CommunityGroup> groupDetail(String groupId) async {
    final data = await _call('GET', ApiEndpoints.communityGroup(groupId));
    return CommunityGroup.fromJson({
      ...((data['group'] as Map?)?.cast<String, dynamic>() ?? data),
      if (data.containsKey('members')) 'members': data['members'],
    });
  }

  /// PATCH /groups/:id — `UpdateGroupRequest`，只提交要改的字段。
  Future<CommunityGroup> updateGroup(
    String groupId, {
    String? name,
    String? description,
  }) async {
    final data = await _call(
      'PATCH',
      ApiEndpoints.communityGroup(groupId),
      body: {'name': ?name, 'description': ?description},
    );
    return CommunityGroup.fromJson(
      (data['group'] as Map?)?.cast<String, dynamic>() ?? data,
    );
  }

  Future<void> updateGroupVisibility(
    String groupId, {
    required String visibility,
  }) => _call(
    'PATCH',
    ApiEndpoints.communityGroupVisibility(groupId),
    body: {'visibility': visibility},
  );

  Future<void> dissolveGroup(String groupId) =>
      _call('DELETE', ApiEndpoints.communityGroup(groupId));

  /// 修改自己在群里的备注（`UpdateMembershipRequest.remark`）。
  Future<void> updateMembership(String groupId, {required String remark}) =>
      _call(
        'PATCH',
        ApiEndpoints.communityGroupMembership(groupId),
        body: {'remark': remark},
      );

  Future<void> updateMemberRole(
    String groupId,
    String userId, {
    required String role,
  }) => _call(
    'PATCH',
    ApiEndpoints.communityGroupMemberRole(groupId, userId),
    body: {'role': role},
  );

  Future<void> removeMember(String groupId, String userId) =>
      _call('DELETE', ApiEndpoints.communityGroupMember(groupId, userId));

  Future<List<CommunityMember>> groupMembers(String groupId) async {
    final data = await _call('GET', ApiEndpoints.communityGroup(groupId));
    return (data['members'] as List<Object?>? ?? const [])
        .map((e) => CommunityMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> uploadGroupAvatar(
    String groupId, {
    required List<int> bytes,
    required String filename,
  }) async {
    final data = await client.uploadFile(
      ApiEndpoints.communityGroupAvatar(groupId),
      bytes: bytes,
      filename: filename,
    );
    final avatarUrl = data['avatarUrl'] as String?;
    if (avatarUrl == null || avatarUrl.isEmpty) {
      throw const ApiException('A foto do grupo não pôde ser salva.');
    }
    return avatarUrl;
  }

  Future<void> joinGroup(String groupId, {bool consent = true}) => _call(
    'POST',
    ApiEndpoints.communityGroupJoin(groupId),
    body: {'consent': consent},
  );

  Future<void> leaveGroup(String groupId) =>
      _call('DELETE', ApiEndpoints.communityGroupMembership(groupId));

  /// 群消息静音开关（原型的「Avisos」）。
  Future<void> updateNotificationSettings(
    String groupId, {
    required bool muted,
  }) => _call(
    'PATCH',
    ApiEndpoints.communityGroupNotificationSettings(groupId),
    body: {'muted': muted},
  );

  Future<void> inviteMember(String groupId, String email) => _call(
    'POST',
    ApiEndpoints.communityGroupInvitations(groupId),
    body: {'email': email},
  );

  Future<({String code, DateTime expiresAt})> groupInviteCode(
    String groupId, {
    bool rotate = false,
  }) async {
    final data = await _call(
      'PUT',
      ApiEndpoints.communityGroupInviteCode(groupId),
      body: {'rotate': rotate},
    );
    return (
      code: data['code'] as String,
      expiresAt: DateTime.parse(data['expiresAt'] as String),
    );
  }

  Future<void> revokeGroupInviteCode(String groupId) =>
      _call('DELETE', ApiEndpoints.communityGroupInviteCode(groupId));

  Uri groupInviteLink(String code) => client.baseUrl.replace(
    path:
        '${client.baseUrl.path.replaceFirst(RegExp(r'/$'), '')}/community/invite',
    fragment: code,
  );

  Future<String> previewGroupInviteCode(String code) async =>
      (await _call(
            'POST',
            ApiEndpoints.communityInviteCodePreview,
            body: {'code': code},
          ))['name']
          as String;

  Future<CommunityGroup> joinGroupByCode(String code) async =>
      CommunityGroup.fromJson(
        await _call(
          'POST',
          ApiEndpoints.communityInviteCodeJoin,
          body: {'code': code, 'consent': true},
        ),
      );

  /// 邀请前按邮箱预览被邀请人（`PreviewGroupInviteQuery.email`）。
  Future<Map<String, dynamic>> previewGroupInvite(
    String groupId, {
    required String email,
  }) => client.request(
    'GET',
    ApiEndpoints.communityGroupInvitationPreview(groupId),
    queryParameters: {'email': email},
  );

  // ---- 邀请 ----

  Future<List<CommunityInvitation>> listInvitations() async {
    final data = await _call('GET', ApiEndpoints.communityInvitations);
    return (data['items'] as List<Object?>? ?? const [])
        .map((e) => CommunityInvitation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> respondInvitation(String invitationId, {required bool accept}) =>
      _call(
        'POST',
        ApiEndpoints.communityInvitationResponse(invitationId),
        body: {'accept': accept},
      );

  Future<List<CommunityStory>> listStories() async {
    final data = await _call('GET', ApiEndpoints.communityStories);
    return (data['items'] as List? ?? [])
        .whereType<Map>()
        .map((j) => CommunityStory.fromJson(Map<String, dynamic>.from(j)))
        .where((s) => !s.isExpired)
        .toList();
  }

  Future<Map<String, dynamic>> storyContext() =>
      _call('GET', ApiEndpoints.communityStoryContext);
  Future<void> viewStory(String id) =>
      _call('POST', '${ApiEndpoints.communityStory(id)}/view', body: const {});
  Future<Map<String, dynamic>> likeStory(String id, bool liked) => _call(
    'PUT',
    '${ApiEndpoints.communityStory(id)}/like',
    body: {'liked': liked},
  );
  Future<void> replyStory(String id, String content) => _call(
    'POST',
    '${ApiEndpoints.communityStory(id)}/reply',
    body: {'content': content},
  );
  Future<CommunityStory> publishStory(
    Map<String, dynamic> metadata, {
    List<int>? photoBytes,
  }) async {
    final data = photoBytes == null
        ? await _call('POST', ApiEndpoints.communityStories, body: metadata)
        : await client.uploadFile(
            '${ApiEndpoints.communityStories}?${Uri(queryParameters: {'metadata': jsonEncode(metadata)}).query}',
            bytes: photoBytes,
            filename: 'story.jpg',
            expectedAccessToken: expectedAccessToken,
          );
    return CommunityStory.fromJson(data);
  }

  // ---- 消息 ----

  Future<List<CommunityMessage>> listMessages(
    String groupId, {
    bool reuse = false,
  }) async {
    final data = await _snapshot(
      ApiEndpoints.communityGroupMessages(groupId),
      const Duration(seconds: 5),
      reuse,
    );
    return (data['items'] as List<Object?>? ?? const [])
        .map((e) => CommunityMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CommunityMessage> sendMessage(
    String groupId,
    String content, {
    String? replyToMessageId,
    List<String> mentionedUserIds = const [],
    bool mentionAll = false,
  }) async {
    final data = await _call(
      'POST',
      ApiEndpoints.communityGroupMessages(groupId),
      body: {
        'content': content,
        'replyToMessageId': ?replyToMessageId,
        if (mentionedUserIds.isNotEmpty) 'mentionedUserIds': mentionedUserIds,
        if (mentionAll) 'mentionAll': true,
      },
    );
    return CommunityMessage.fromJson(data);
  }

  Future<CommunityMessage> sendPhotoMessage(
    String groupId,
    List<int> bytes, {
    required String clientRequestId,
    String caption = '',
    String? replyToMessageId,
  }) async {
    final query = Uri(
      queryParameters: {
        'clientRequestId': clientRequestId,
        'caption': caption,
        'replyToMessageId': ?replyToMessageId,
      },
    ).query;
    final data = await client.uploadFile(
      '${ApiEndpoints.communityGroupMessages(groupId)}/photo?$query',
      bytes: bytes,
      filename: 'checkin.png',
      expectedAccessToken: expectedAccessToken,
    );
    _version++;
    _recent.remove(ApiEndpoints.communityGroupMessages(groupId));
    return CommunityMessage.fromJson(data);
  }

  Future<CommunityMessage> sendAudioMessage(
    String groupId,
    List<int> bytes,
    int durationMs, {
    String? replyToMessageId,
    String? clientRequestId,
  }) async {
    final query = Uri(
      queryParameters: {
        'durationMs': '$durationMs',
        'clientRequestId': ?clientRequestId,
        'replyToMessageId': ?replyToMessageId,
      },
    ).query;
    final data = await client.uploadFile(
      '${ApiEndpoints.communityGroupMessages(groupId)}/audio?$query',
      bytes: bytes,
      filename: 'voice.m4a',
      expectedAccessToken: expectedAccessToken,
    );
    _version++;
    _recent.remove(ApiEndpoints.communityGroupMessages(groupId));
    return CommunityMessage.fromJson(data);
  }

  Future<void> rateRanking(String groupId, String goalId, bool helpful) async {
    await _call(
      'PUT',
      '${ApiEndpoints.communityGroupGoalRanking(groupId, goalId)}/feedback',
      body: {'helpful': helpful},
    );
  }

  Future<void> reportMessage(
    String groupId,
    String messageId,
    String reason,
  ) async {
    await _call(
      'POST',
      '${ApiEndpoints.communityGroupMessage(groupId, messageId)}/report',
      body: {'reason': reason},
    );
  }

  Future<void> blockAuthor(String groupId, String messageId) async {
    await _call(
      'PUT',
      '${ApiEndpoints.communityGroupMessage(groupId, messageId)}/block',
    );
  }

  Future<List<Map<String, dynamic>>> blockedPeople() async {
    final data = await _call('GET', '${ApiEndpoints.community}/blocks');
    return (data['items'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> unblockPerson(String id) async {
    await _call('DELETE', '${ApiEndpoints.community}/blocks/$id');
  }

  Future<Map<String, dynamic>> setMessageLike(
    String groupId,
    String messageId,
    bool liked,
  ) => _call(
    'PUT',
    '${ApiEndpoints.communityGroupMessage(groupId, messageId)}/like',
    body: {'liked': liked},
  );

  /// 后端 `MarkGroupMessagesReadRequest.lastMessageId` 是必填 UUID，
  /// 空 body 会直接 400；只在真的有消息时调用。
  Future<void> markMessagesRead(
    String groupId, {
    required String lastMessageId,
  }) async {
    final token = await _scope();
    if (token != null &&
        _read[groupId] == lastMessageId &&
        (expectedAccessToken == null || expectedAccessToken == token)) {
      return;
    }
    await _call(
      'POST',
      ApiEndpoints.communityGroupMessagesRead(groupId),
      body: {'lastMessageId': lastMessageId},
    );
    if (token == _session) _read[groupId] = lastMessageId;
  }

  Future<void> deleteMessage(String groupId, String messageId) =>
      _call('DELETE', ApiEndpoints.communityGroupMessage(groupId, messageId));

  Future<void> recallMessage(String groupId, String messageId) => _call(
    'POST',
    ApiEndpoints.communityGroupMessageRecall(groupId, messageId),
    body: const {},
  );

  /// 待处理的群消息通知（`ListPendingGroupMessageNotifications`）。
  Future<Map<String, dynamic>> messageNotifications() =>
      _call('GET', ApiEndpoints.communityMessageNotifications);

  // ---- 精选挑战 ----

  Future<List<CuratedChallenge>> listChallenges() async {
    final data = await _call('GET', ApiEndpoints.communityChallenges);
    return (data['items'] as List<Object?>? ?? const [])
        .map((e) => CuratedChallenge.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CuratedChallenge> challengeDetail(String challengeId) async {
    final data = await _call(
      'GET',
      ApiEndpoints.communityChallenge(challengeId),
    );
    return CuratedChallenge.fromJson(data);
  }

  Future<void> joinChallenge(String challengeId) => _call(
    'POST',
    ApiEndpoints.communityChallengeJoin(challengeId),
    body: const {},
  );

  Future<void> leaveChallenge(String challengeId) =>
      _call('DELETE', ApiEndpoints.communityChallengeMembership(challengeId));

  /// 打卡：把某一天标记为完成（原型里的「Marcar」）。
  Future<void> markChallengeDay(
    String challengeId,
    int dayNumber, {
    required bool completed,
    String note = '',
  }) => _call(
    'PUT',
    ApiEndpoints.communityChallengeDayProgress(challengeId, dayNumber),
    body: {'completed': completed, 'note': note},
  );

  // ---- 群 Atlas 与排名 ----
  //
  // December 7 home reference uses the existing goal standings endpoint.

  Future<({bool premium, String? answer})> askAtlas(
    String groupId, {
    required String locale,
    String? question,
    String? replyTo,
  }) async {
    final result = await client.request(
      'POST',
      '${ApiEndpoints.communityGroupAtlas(groupId)}/reply',
      expectedAccessToken: expectedAccessToken,
      responseTimeout: const Duration(seconds: 35),
      body: {
        'locale': locale,
        'checkOnly': question == null,
        'question': ?question,
        'replyTo': ?replyTo,
      },
    );
    return (
      premium: result['premium'] as bool,
      answer: result['answer'] as String?,
    );
  }

  Future<CommunityMessage?> publicAtlasReply(
    String groupId,
    String messageId,
    String locale,
  ) async {
    final result = await client.request(
      'POST',
      '${ApiEndpoints.communityGroupAtlas(groupId)}/reply',
      expectedAccessToken: expectedAccessToken,
      responseTimeout: const Duration(seconds: 35),
      body: {'messageId': messageId, 'locale': locale},
    );
    if (result['premium'] != true) return null;
    final message = CommunityMessage.fromJson(
      result['message'] as Map<String, dynamic>,
    );
    _version++;
    _recent.removeWhere((key, _) => key.endsWith('/messages'));
    return message;
  }

  Future<List<CommunityAtlasInsight>> groupAtlas(String groupId) async {
    final data = await _call('GET', ApiEndpoints.communityGroupAtlas(groupId));
    return (data['items'] as List<Object?>? ?? const [])
        .map((e) => CommunityAtlasInsight.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 群目标排名：需要先知道 goalId，见 [firstGoalId]。
  Future<List<CommunityRankingEntry>> goalRanking(
    String groupId,
    String goalId, {
    bool reuse = false,
  }) async {
    final data = await _snapshot(
      ApiEndpoints.communityGroupGoalRanking(groupId, goalId),
      const Duration(seconds: 30),
      reuse,
    );
    return (data['items'] as List<Object?>? ?? const [])
        .map((e) => CommunityRankingEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 群目标列表（排名的 goalId 从这里来）。
  Future<List<CommunityGoal>> groupGoals(
    String groupId, {
    bool reuse = false,
  }) async {
    final data = await _snapshot(
      ApiEndpoints.communityGroupGoals(groupId),
      const Duration(seconds: 60),
      reuse,
    );
    return (data['items'] as List<Object?>? ?? const [])
        .map((e) => CommunityGoal.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _goalBody({
    required String title,
    required String category,
    required String metric,
    required double targetValue,
    required String unit,
    required String startsAt,
    String description = '',
    String trackingMode = 'manual',
    String activityCode = '',
    String endsAt = '',
  }) => {
    'title': title,
    'description': description,
    'category': category,
    'metric': metric,
    'trackingMode': trackingMode,
    'activityCode': activityCode,
    'targetValue': targetValue,
    'unit': unit,
    'startsAt': startsAt,
    'endsAt': endsAt,
  };

  /// POST /groups/:id/goals — `UpsertGroupGoalRequest`。
  Future<CommunityGoal> createGroupGoal(
    String groupId, {
    required String title,
    required String category,
    required String metric,
    required double targetValue,
    required String unit,
    required String startsAt,
    String description = '',
    String trackingMode = 'manual',
    String activityCode = '',
    String endsAt = '',
  }) async {
    final data = await _call(
      'POST',
      ApiEndpoints.communityGroupGoals(groupId),
      body: _goalBody(
        title: title,
        category: category,
        metric: metric,
        targetValue: targetValue,
        unit: unit,
        startsAt: startsAt,
        description: description,
        trackingMode: trackingMode,
        activityCode: activityCode,
        endsAt: endsAt,
      ),
    );
    return CommunityGoal.fromJson(data);
  }

  Future<CommunityGoal> updateGroupGoal(
    String groupId,
    String goalId, {
    required String title,
    required String category,
    required String metric,
    required double targetValue,
    required String unit,
    required String startsAt,
    String description = '',
    String trackingMode = 'manual',
    String activityCode = '',
    String endsAt = '',
  }) async {
    final data = await _call(
      'PATCH',
      ApiEndpoints.communityGroupGoal(groupId, goalId),
      body: _goalBody(
        title: title,
        category: category,
        metric: metric,
        targetValue: targetValue,
        unit: unit,
        startsAt: startsAt,
        description: description,
        trackingMode: trackingMode,
        activityCode: activityCode,
        endsAt: endsAt,
      ),
    );
    return CommunityGoal.fromJson(data);
  }

  Future<void> endGroupGoal(String groupId, String goalId) => _call(
    'POST',
    ApiEndpoints.communityGroupGoalEnd(groupId, goalId),
    body: const {},
  );

  Future<CommunityGoal> updateGoalParticipation(
    String groupId,
    String goalId, {
    required String state,
  }) async {
    final data = await _call(
      'PUT',
      ApiEndpoints.communityGroupGoalParticipation(groupId, goalId),
      body: {'state': state},
    );
    return CommunityGoal.fromJson(data);
  }

  Future<CommunityGoal> updateGoalProgress(
    String groupId,
    String goalId, {
    required double currentValue,
    String note = '',
  }) async {
    final data = await _call(
      'PUT',
      ApiEndpoints.communityGroupGoalProgress(groupId, goalId),
      body: {'currentValue': currentValue, 'note': note},
    );
    return CommunityGoal.fromJson(data);
  }

  /// 用真实运动记录回填精选挑战打卡（`sync-workouts`）。
  Future<CuratedChallenge> syncChallengeWorkouts(String challengeId) async =>
      CuratedChallenge.fromJson(
        await _call(
          'POST',
          ApiEndpoints.communityChallengeSyncWorkouts(challengeId),
          body: const {},
        ),
      );
}

class RemoteGroupMetricConsentStore implements GroupMetricConsentStore {
  const RemoteGroupMetricConsentStore(this.repository);
  final RemoteCommunityRepository repository;
  @override
  bool get isDeviceOnly => false;
  @override
  Future<GroupMetricConsent> load(String groupId) async {
    final result = await repository._call(
      'GET',
      '${ApiEndpoints.communityGroup(groupId)}/metric-consents',
    );
    return GroupMetricConsent.fromKeys(
      (result['metrics'] as List).cast<String>(),
    );
  }

  @override
  Future<void> save(String groupId, GroupMetricConsent consent) async {
    await repository._call(
      'PUT',
      '${ApiEndpoints.communityGroup(groupId)}/metric-consents',
      body: {'metrics': consent.keys},
    );
  }
}
