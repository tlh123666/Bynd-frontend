class CommunityStory {
  const CommunityStory({
    required this.id,
    required this.authorUserId,
    required this.authorName,
    required this.groupId,
    required this.groupName,
    required this.kind,
    required this.template,
    required this.payload,
    required this.createdAt,
    required this.expiresAt,
    this.avatarUrl,
    this.mediaUrl,
    this.caption = '',
    this.isGroup = false,
    this.isMine = false,
    this.viewed = false,
    this.likedByMe = false,
    this.likeCount = 0,
    this.hideNumbers = false,
    this.removeBackground = false,
  });
  factory CommunityStory.fromJson(Map<String, dynamic> j) => CommunityStory(
    id: j['id'] as String,
    authorUserId: j['authorUserId'] as String? ?? '',
    authorName: j['authorName'] as String? ?? '',
    groupId: j['groupId'] as String? ?? '',
    groupName: j['groupName'] as String? ?? '',
    kind: j['kind'] as String? ?? 'photo',
    template: j['template'] as String? ?? 'photo',
    payload: Map<String, dynamic>.from(j['payload'] as Map? ?? {}),
    createdAt:
        DateTime.tryParse('${j['createdAt']}') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    expiresAt:
        DateTime.tryParse('${j['expiresAt']}') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    avatarUrl: j['authorAvatarUrl'] as String?,
    mediaUrl: j['mediaUrl'] as String?,
    caption: j['caption'] as String? ?? '',
    isGroup: j['isGroup'] == true,
    isMine: j['isMine'] == true,
    viewed: j['viewed'] == true,
    likedByMe: j['likedByMe'] == true,
    likeCount: (j['likeCount'] as num?)?.toInt() ?? 0,
    hideNumbers: j['hideNumbers'] == true,
    removeBackground: j['removeBackground'] == true,
  );
  final String id,
      authorUserId,
      authorName,
      groupId,
      groupName,
      kind,
      template,
      caption;
  final String? avatarUrl, mediaUrl;
  final Map<String, dynamic> payload;
  final DateTime createdAt, expiresAt;
  final bool isGroup, isMine, viewed, likedByMe, hideNumbers, removeBackground;
  final int likeCount;
  Map<String, dynamic> toJson() => {
    'id': id,
    'authorUserId': authorUserId,
    'authorName': authorName,
    'authorAvatarUrl': avatarUrl,
    'groupId': groupId,
    'groupName': groupName,
    'kind': kind,
    'template': template,
    'payload': payload,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'mediaUrl': mediaUrl,
    'caption': caption,
    'isGroup': isGroup,
    'isMine': isMine,
    'viewed': viewed,
    'likedByMe': likedByMe,
    'likeCount': likeCount,
    'hideNumbers': hideNumbers,
    'removeBackground': removeBackground,
  };
  CommunityStory markViewed() =>
      CommunityStory.fromJson({...toJson(), 'viewed': true});
  String get authorKey => isGroup ? 'group:$groupId' : 'person:$authorUserId';
  String get seenKey => '$id:${createdAt.toUtc().toIso8601String()}';
  bool get isExpired => !expiresAt.isAfter(DateTime.now());
}
