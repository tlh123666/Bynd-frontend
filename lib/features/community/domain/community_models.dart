/// 社区模块的领域模型，字段与后端 `internal/module/community/dto` 一一对应。
///
/// 后端的 DTO 是唯一事实来源；这里只做「JSON → 强类型」，
/// 不加业务判断，业务判断放在 repository 与页面里。
library;

List<String> _stringList(Object? value) =>
    (value as List<Object?>?)?.cast<String>() ?? const [];

String? _optString(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

/// 群组摘要，对应 `GroupData`。
class CommunityGroup {
  const CommunityGroup({
    required this.id,
    required this.name,
    this.description = '',
    this.avatarUrl,
    required this.visibility,
    required this.membershipState,
    required this.role,
    required this.memberCount,
    required this.unreadCount,
    required this.messageMuted,
    this.members = const [],
    this.lastMessage,
    this.messagePreviewAvailable = false,
  });

  factory CommunityGroup.fromJson(Map<String, dynamic> json) => CommunityGroup(
    lastMessage: json['lastMessage'] is Map
        ? CommunityMessage.fromJson(
            (json['lastMessage'] as Map).cast<String, dynamic>(),
          )
        : null,
    messagePreviewAvailable: json['messagePreviewAvailable'] == true,
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    description: json['description'] as String? ?? '',
    avatarUrl: _optString(json['avatarUrl']),
    visibility: json['visibility'] as String? ?? 'private',
    membershipState: json['membershipState'] as String? ?? '',
    role: json['role'] as String? ?? 'member',
    memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
    unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
    messageMuted: json['messageMuted'] as bool? ?? false,
    members: (json['members'] as List<Object?>? ?? const [])
        .map((e) => CommunityMember.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String name;
  final String description;
  final String? avatarUrl;
  final String visibility;
  final String membershipState;
  final String role;
  final int memberCount;
  final int unreadCount;
  final bool messageMuted;

  /// 列表接口直接携带的成员头像栈（前 5 个活跃成员）。
  final List<CommunityMember> members;
  final CommunityMessage? lastMessage;
  final bool messagePreviewAvailable;
}

/// 群成员，对应 `GroupMemberData`。
class CommunityMember {
  const CommunityMember({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.role,
    required this.isMe,
  });

  factory CommunityMember.fromJson(Map<String, dynamic> json) =>
      CommunityMember(
        userId: json['userId'] as String,
        displayName: json['displayName'] as String? ?? '',
        avatarUrl: _optString(json['avatarUrl']),
        role: json['role'] as String? ?? 'member',
        isMe: json['isMe'] as bool? ?? false,
      );

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final String role;
  final bool isMe;
}

/// 群消息，对应 `GroupMessageData`。
class CommunityMessage {
  const CommunityMessage({
    required this.id,
    required this.groupId,
    required this.authorUserId,
    required this.authorDisplayName,
    this.authorAvatarUrl,
    required this.content,
    required this.createdAt,
    required this.isMine,
    required this.isRecalled,
    required this.canRecall,
    required this.mentionsMe,
    this.photoUrl,
    this.audioUrl,
    this.audioDurationMs = 0,
    this.replyToId,
    this.likeCount = 0,
    this.likedByMe = false,
    this.replyToContent = '',
    this.replyToAuthor = '',
    this.mentionedUserIds = const [],
    this.mentionsEveryone = false,
  });

  factory CommunityMessage.fromJson(Map<String, dynamic> json) {
    final replyTo = json['replyTo'];
    return CommunityMessage(
      id: json['id'] as String,
      groupId: json['groupId'] as String? ?? '',
      authorUserId: json['authorUserId'] as String? ?? '',
      authorDisplayName: json['authorDisplayName'] as String? ?? '',
      authorAvatarUrl: _optString(json['authorAvatarUrl']),
      content: json['content'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isMine: json['isMine'] as bool? ?? false,
      isRecalled: json['isRecalled'] as bool? ?? false,
      canRecall: json['canRecall'] as bool? ?? false,
      mentionsMe: json['mentionsMe'] as bool? ?? false,
      photoUrl: json['photoUrl'] as String?,
      audioUrl: json['audioUrl'] as String?,
      audioDurationMs: (json['audioDurationMs'] as num?)?.toInt() ?? 0,
      replyToId: replyTo is Map ? replyTo['id'] as String? : null,
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      likedByMe: json['likedByMe'] == true,
      replyToContent: replyTo is Map
          ? (replyTo['isRecalled'] == true
                ? 'Mensagem apagada'
                : (replyTo['content'] as String? ?? '').isEmpty
                ? 'Mensagem indisponível'
                : replyTo['content'] as String)
          : '',
      replyToAuthor: replyTo is Map
          ? replyTo['authorDisplayName'] as String? ?? ''
          : '',
      mentionedUserIds: _stringList(json['mentionedUserIds']),
      mentionsEveryone: json['mentionsEveryone'] as bool? ?? false,
    );
  }

  final String id;
  final String groupId;
  final String authorUserId;
  final String authorDisplayName;
  final String? authorAvatarUrl;
  final String content;
  final DateTime createdAt;
  final bool isMine;
  final bool isRecalled;
  final bool canRecall;
  final bool mentionsMe;

  /// `GroupMessageData.replyTo`（引用消息）与 @ 字段，旧版响应可缺省。
  final String? photoUrl;
  final String? audioUrl;
  final int audioDurationMs;
  final String? replyToId;
  final int likeCount;
  final bool likedByMe;
  final String replyToContent;
  final String replyToAuthor;
  final List<String> mentionedUserIds;
  final bool mentionsEveryone;
}

/// 收到的入群邀请，对应 `GroupInvitationData`。
class CommunityInvitation {
  const CommunityInvitation({
    this.groupAvatarUrl,
    this.memberCount,
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.inviterName,
    required this.createdAt,
  });

  factory CommunityInvitation.fromJson(Map<String, dynamic> json) =>
      CommunityInvitation(
        groupAvatarUrl: _optString(json['groupAvatarUrl']),
        memberCount: (json['memberCount'] as num?)?.toInt(),
        id: json['id'] as String,
        groupId: json['groupId'] as String? ?? '',
        groupName: json['groupName'] as String? ?? '',
        inviterName: json['inviterName'] as String? ?? '',
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  final String? groupAvatarUrl;
  final int? memberCount;
  final String id;
  final String groupId;
  final String groupName;
  final String inviterName;
  final DateTime createdAt;
}

/// 精选挑战的单日任务，对应 `CuratedChallengeDayData`。
class ChallengeDay {
  const ChallengeDay({
    required this.dayNumber,
    required this.title,
    required this.action,
    required this.completed,
    this.trackingMode = '',
    this.checkedIn = false,
    this.metric = '',
    this.target,
    this.value = 0,
  });

  factory ChallengeDay.fromJson(Map<String, dynamic> json) => ChallengeDay(
    dayNumber: (json['dayNumber'] as num?)?.toInt() ?? 0,
    title: json['title'] as String? ?? '',
    action: json['action'] as String? ?? '',
    completed: json['completed'] as bool? ?? false,
    trackingMode: json['trackingMode'] as String? ?? '',
    checkedIn: json['checkedIn'] == true,
    metric: json['workoutMetric'] as String? ?? '',
    target: (json['targetValue'] as num?)?.toDouble(),
    value: (json['verifiedValue'] as num?)?.toDouble() ?? 0,
  );

  final int dayNumber;
  final String title;
  final String action;
  final bool completed;
  final String trackingMode;
  final bool checkedIn;
  final String metric;
  final double? target;
  final double value;
  bool get automatic => trackingMode == 'workout' || trackingMode == 'health';
}

/// 精选挑战，对应 `CuratedChallengeData`。
class CuratedChallenge {
  const CuratedChallenge({
    required this.id,
    required this.title,
    required this.summary,
    required this.description,
    required this.domain,
    required this.durationDays,
    required this.status,
    required this.enrollmentStatus,
    required this.premiumRequired,
    required this.days,
    this.coverUrl,
    this.expertName = '',
    this.availableUntil,
    this.slug = '',
    this.startedAt,
    this.accessState = '',
    this.completedDayCount = 0,
    this.participantCount,
    this.completedAt,
    this.progressSummaryAvailable = false,
    this.summaryToday,
    this.serverDayNumber,
  });

  factory CuratedChallenge.fromJson(
    Map<String, dynamic> json,
  ) => CuratedChallenge(
    participantCount: (json['participantCount'] as num?)?.toInt(),
    completedAt: DateTime.tryParse(json['completedAt'] as String? ?? ''),
    progressSummaryAvailable: json['progressSummaryAvailable'] == true,
    summaryToday: json['today'] is Map
        ? ChallengeDay.fromJson((json['today'] as Map).cast<String, dynamic>())
        : null,
    serverDayNumber: (json['currentDayNumber'] as num?)?.toInt(),
    coverUrl: _optString(json['coverUrl']),
    expertName: json['expert'] is Map
        ? (json['expert'] as Map)['name'] as String? ?? ''
        : '',
    availableUntil: DateTime.tryParse(json['availableUntil'] as String? ?? ''),
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    description: json['description'] as String? ?? '',
    domain: json['domain'] as String? ?? '',
    durationDays: (json['durationDays'] as num?)?.toInt() ?? 0,
    status: json['status'] as String? ?? '',
    enrollmentStatus: json['enrollmentStatus'] as String? ?? '',
    premiumRequired: json['premiumRequired'] as bool? ?? false,
    slug: json['slug'] as String? ?? '',
    startedAt: DateTime.tryParse(json['startedAt'] as String? ?? ''),
    accessState: json['accessState'] as String? ?? '',
    completedDayCount: (json['completedDayCount'] as num?)?.toInt() ?? 0,
    days:
        (json['days'] as List<Object?>?)
            ?.map((e) => ChallengeDay.fromJson(e as Map<String, dynamic>))
            .toList() ??
        const [],
  );

  final String? coverUrl;
  final String expertName;
  final DateTime? availableUntil;
  final String id;
  final String title;
  final String summary;
  final String description;
  final String domain;
  final int durationDays;
  final String status;
  final String enrollmentStatus;
  final bool premiumRequired;
  final List<ChallengeDay> days;
  final String slug, accessState;
  final DateTime? startedAt;
  final int completedDayCount;
  final int? participantCount, serverDayNumber;
  final DateTime? completedAt;
  final bool progressSummaryAvailable;
  final ChallengeDay? summaryToday;

  bool get isSleep => ['sleep', 'sleep_recovery'].contains(domain);

  int get currentDayNumber {
    if (serverDayNumber != null) return serverDayNumber!;
    if (startedAt == null) return today?.dayNumber ?? 1;
    final now = DateTime.now().toUtc();
    final start = startedAt!.toUtc();
    return (now.difference(start).inDays + 1).clamp(
      1,
      durationDays > 0 ? durationDays : 1,
    );
  }

  bool get enrolled =>
      enrollmentStatus.isNotEmpty &&
      !['none', 'left', 'cancelled'].contains(enrollmentStatus);

  bool get isCompleted =>
      enrolled &&
      (enrollmentStatus == 'completed' ||
          status == 'completed' ||
          (durationDays > 0 && completedDayCount >= durationDays) ||
          (durationDays > 0 &&
              days.length >= durationDays &&
              days.every((d) => d.completed)) ||
          (startedAt != null &&
              durationDays > 0 &&
              !DateTime.now().isBefore(
                startedAt!.add(Duration(days: durationDays)),
              )));

  /// 今天要做的那一天：第一个未完成日；全部完成则取最后一天。
  ChallengeDay? get today {
    if (progressSummaryAvailable) return summaryToday;
    if (startedAt != null && days.isNotEmpty) {
      final dayNumber =
          (DateTime.now().toUtc().difference(startedAt!.toUtc()).inDays + 1);
      if (dayNumber < 1 || dayNumber > durationDays) return null;
      return days.where((d) => d.dayNumber == dayNumber).firstOrNull;
    }
    for (final day in days) {
      if (!day.completed) return day;
    }
    return days.isEmpty ? null : days.last;
  }
}

/// 群 Atlas 洞察，对应 `GroupAtlasInsightData`。
class CommunityAtlasInsight {
  const CommunityAtlasInsight({
    required this.insightId,
    required this.type,
    required this.title,
    required this.summary,
    required this.actionableSteps,
  });

  factory CommunityAtlasInsight.fromJson(Map<String, dynamic> json) =>
      CommunityAtlasInsight(
        insightId: json['insightId'] as String,
        type: json['type'] as String? ?? '',
        title: json['title'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
        actionableSteps: _stringList(json['actionableSteps']),
      );

  final String insightId;
  final String type;
  final String title;
  final String summary;
  final List<String> actionableSteps;
}

/// 群内排名条目，对应 `GroupGoalRankingEntryData`。
class CommunityRankingEntry {
  const CommunityRankingEntry({
    this.avatarUrl,
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.currentValue,
    required this.progressPercent,
    required this.isMe,
  });

  factory CommunityRankingEntry.fromJson(Map<String, dynamic> json) =>
      CommunityRankingEntry(
        avatarUrl: _optString(json['avatarUrl']),
        rank: (json['rank'] as num?)?.toInt() ?? 0,
        userId: json['userId'] as String? ?? '',
        displayName: json['displayName'] as String? ?? '',
        currentValue: (json['currentValue'] as num?)?.toDouble() ?? 0,
        progressPercent: (json['progressPercent'] as num?)?.toDouble() ?? 0,
        isMe: json['isMe'] as bool? ?? false,
      );

  final String? avatarUrl;
  final int rank;
  final String userId;
  final String displayName;
  final double currentValue;
  final double progressPercent;
  final bool isMe;
}

/// 群目标，对应 `GroupGoalData`。排名与「谁完成了今天」都挂在目标上。
class CommunityGoal {
  const CommunityGoal({
    this.startsAt,
    this.endsAt,
    this.aggregation = '',
    required this.id,
    required this.groupId,
    required this.title,
    required this.category,
    required this.metric,
    required this.targetValue,
    required this.unit,
    required this.status,
    required this.myCurrentValue,
    required this.myProgressPercent,
    required this.teamProgressPercent,
    required this.participatingCount,
    required this.canManage,
  });

  factory CommunityGoal.fromJson(Map<String, dynamic> json) => CommunityGoal(
    aggregation: json['aggregation'] as String? ?? '',
    startsAt: DateTime.tryParse(json['startsAt'] as String? ?? ''),
    endsAt: DateTime.tryParse(json['endsAt'] as String? ?? ''),
    id: json['id'] as String,
    groupId: json['groupId'] as String? ?? '',
    title: json['title'] as String? ?? '',
    category: json['category'] as String? ?? '',
    metric: json['metric'] as String? ?? '',
    targetValue: (json['targetValue'] as num?)?.toDouble() ?? 0,
    unit: (json['scoreUnit'] as String?)?.isNotEmpty == true
        ? json['scoreUnit'] as String
        : json['unit'] as String? ?? '',
    status: json['status'] as String? ?? '',
    myCurrentValue: (json['myCurrentValue'] as num?)?.toDouble() ?? 0,
    myProgressPercent: (json['myProgressPercent'] as num?)?.toDouble() ?? 0,
    teamProgressPercent: (json['teamProgressPercent'] as num?)?.toDouble() ?? 0,
    participatingCount: (json['participatingCount'] as num?)?.toInt() ?? 0,
    canManage: json['canManage'] as bool? ?? false,
  );

  bool get hasEnded =>
      status == 'ended' || (endsAt?.isBefore(DateTime.now()) ?? false);

  // Older activities may still be marked active after the deadline.
  static List<CommunityGoal> standings(Iterable<CommunityGoal> goals) {
    final now = DateTime.now();
    final result = goals
        .where(
          (g) =>
              ['', 'active', 'ended'].contains(g.status) &&
              !(g.startsAt?.isAfter(now) ?? false),
        )
        .toList();
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    result.sort((a, b) {
      if (a.hasEnded != b.hasEnded) return a.hasEnded ? 1 : -1;
      DateTime order(CommunityGoal g) =>
          (g.hasEnded ? g.endsAt : null) ?? g.startsAt ?? epoch;
      return order(b).compareTo(order(a));
    });
    return result;
  }

  final DateTime? startsAt, endsAt;
  final String aggregation;
  final String id;
  final String groupId;
  final String title;
  final String category;
  final String metric;
  final double targetValue;
  final String unit;
  final String status;
  final double myCurrentValue;
  final double myProgressPercent;
  final double teamProgressPercent;
  final int participatingCount;
  final bool canManage;
}
