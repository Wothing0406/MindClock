import '../../domain/models/community_models.dart';
import '../../domain/models/commitment_group_models.dart';
import '../../domain/services/community_repository.dart';
import '../../domain/services/diagnostic_question_bank.dart';

class DebugFixtureCommunityRepository implements CommunityRepository {
  DebugFixtureCommunityRepository() {
    _peers = <PublicStudentProfile>[
      const PublicStudentProfile(
        userId: 'peer_minh_anh',
        alias: 'Minh Anh 11A1',
        avatarId: 'avatar_book',
        gradeLevel: 'Lớp 11',
        selectedSubjects: <String>['math', 'physics', 'english'],
        goalLabel: 'Ôn thi THPT khối A1',
        studyLevel: 'exam_prep',
        studyLevelLabelVi: 'Đang ôn thi',
        friendStatus: 'friends',
        matchScore: 95,
        matchReasonVi: 'Cùng Lớp 11 · Chung môn Toán, Vật lí',
      ),
      const PublicStudentProfile(
        userId: 'peer_quang_huy',
        alias: 'Quang Huy 11B',
        avatarId: 'avatar_clock',
        gradeLevel: 'Lớp 11',
        selectedSubjects: <String>['math', 'chemistry'],
        goalLabel: 'Chinh phục 9+ Toán',
        studyLevel: 'challenge',
        studyLevelLabelVi: 'Thử thách cao',
        friendStatus: 'none',
        matchScore: 80,
        matchReasonVi: 'Cùng Lớp 11 · Chung môn Toán',
      ),
      const PublicStudentProfile(
        userId: 'peer_gia_bao',
        alias: 'Gia Bảo 12C',
        avatarId: 'avatar_scholar',
        gradeLevel: 'Lớp 12',
        selectedSubjects: <String>['literature', 'english'],
        goalLabel: 'Luyện đề khối D',
        studyLevel: 'basic',
        studyLevelLabelVi: 'Cơ bản',
        friendStatus: 'incoming_pending',
        pendingRequestId: 'req_bao_1',
        matchScore: 60,
        matchReasonVi: 'Chung môn Tiếng Anh',
      ),
    ];

    _rooms = <StudyRoomDetail>[
      const StudyRoomDetail(
        summary: PublicStudyRoomSummary(
          roomId: 'room_toan_11',
          roomCode: 'MIND11',
          title: 'Cày đề Đạo hàm & Hàm số 11',
          subjectCode: 'math',
          gradeLevel: 'Lớp 11',
          targetLevel: 'exam_prep',
          targetLevelLabelVi: 'Đang ôn thi',
          visibility: 'public',
          maxMembers: 6,
          memberCount: 2,
          aiCompanionEnabled: true,
          ownerAlias: 'Minh Anh 11A1',
          ownerAvatarId: 'avatar_book',
          matchScore: 95,
          matchReasonVi: 'Cùng Lớp 11 · Đúng môn Toán · Nhịp Đang ôn thi',
        ),
        members: <StudyRoomMemberTile>[
          StudyRoomMemberTile(
            userId: 'peer_minh_anh',
            alias: 'Minh Anh 11A1',
            avatarId: 'avatar_book',
            gradeLevel: 'Lớp 11',
            role: 'host',
            micEnabled: false,
            camEnabled: true,
            statusNote: 'Đang giải bài 3 SGK',
          ),
          StudyRoomMemberTile(
            userId: 'peer_quang_huy',
            alias: 'Quang Huy 11B',
            avatarId: 'avatar_clock',
            gradeLevel: 'Lớp 11',
            role: 'member',
            micEnabled: false,
            camEnabled: false,
            statusNote: 'Đang tập trung 45p',
          ),
        ],
      ),
      const StudyRoomDetail(
        summary: PublicStudyRoomSummary(
          roomId: 'room_vat_ly_11',
          roomCode: 'PHY11A',
          title: 'Ôn Dao động cơ nâng cao',
          subjectCode: 'physics',
          gradeLevel: 'Lớp 11',
          targetLevel: 'challenge',
          targetLevelLabelVi: 'Thử thách cao',
          visibility: 'public',
          maxMembers: 4,
          memberCount: 1,
          aiCompanionEnabled: true,
          ownerAlias: 'Quang Huy 11B',
          ownerAvatarId: 'avatar_clock',
          matchScore: 75,
          matchReasonVi: 'Cùng Lớp 11 · Đúng môn Vật lí',
        ),
        members: <StudyRoomMemberTile>[
          StudyRoomMemberTile(
            userId: 'peer_quang_huy',
            alias: 'Quang Huy 11B',
            avatarId: 'avatar_clock',
            gradeLevel: 'Lớp 11',
            role: 'host',
            micEnabled: false,
            camEnabled: false,
            statusNote: 'Luyện đề chương 1',
          ),
        ],
      ),
    ];
  }

  late List<PublicStudentProfile> _peers;
  late List<StudyRoomDetail> _rooms;
  final Set<String> _blockedIds = <String>{};
  CommitmentGroupDetail? _commitmentGroup;

  @override
  bool get isDebugFixture => true;

  @override
  Future<PublicStudentProfile> fetchPublicProfile(String userId) async {
    return _peers.firstWhere(
      (PublicStudentProfile p) => p.userId == userId,
      orElse: () => _peers.first,
    );
  }

  @override
  Future<List<PublicStudentProfile>> searchUsers({
    String query = '',
    String? gradeLevel,
    String? subjectCode,
  }) async {
    final String q = query.trim().toLowerCase();
    return _peers.where((PublicStudentProfile p) {
      if (_blockedIds.contains(p.userId)) return false;
      if (q.isNotEmpty && !p.alias.toLowerCase().contains(q)) return false;
      if (gradeLevel != null &&
          gradeLevel.trim().isNotEmpty &&
          p.gradeLevel != gradeLevel.trim()) {
        return false;
      }
      if (subjectCode != null &&
          subjectCode.trim().isNotEmpty &&
          !p.selectedSubjects.contains(subjectCode.trim())) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Future<void> sendFriendRequest(
    String receiverUserId, {
    String messageVi = '',
  }) async {
    _peers = _peers.map((PublicStudentProfile p) {
      if (p.userId == receiverUserId && p.friendStatus == 'none') {
        return p.copyWith(
          friendStatus: 'outgoing_pending',
          pendingRequestId: 'req_$receiverUserId',
        );
      }
      return p;
    }).toList(growable: false);
  }

  @override
  Future<({List<FriendRequestItem> incoming, List<FriendRequestItem> outgoing})>
      fetchFriendRequests() async {
    final List<FriendRequestItem> incoming = _peers
        .where((PublicStudentProfile p) => p.friendStatus == 'incoming_pending')
        .map(
          (PublicStudentProfile p) => FriendRequestItem(
            requestId: p.pendingRequestId ?? 'req_${p.userId}',
            status: 'pending',
            messageVi: 'Xin kết bạn ôn thi cùng bạn!',
            peer: p,
          ),
        )
        .toList(growable: false);
    final List<FriendRequestItem> outgoing = _peers
        .where((PublicStudentProfile p) => p.friendStatus == 'outgoing_pending')
        .map(
          (PublicStudentProfile p) => FriendRequestItem(
            requestId: p.pendingRequestId ?? 'req_${p.userId}',
            status: 'pending',
            messageVi: 'Cùng học tập trung trên MindClock nhé!',
            peer: p,
          ),
        )
        .toList(growable: false);
    return (incoming: incoming, outgoing: outgoing);
  }

  @override
  Future<void> respondFriendRequest(String requestId, String decision) async {
    _peers = _peers.map((PublicStudentProfile p) {
      final String pid = p.pendingRequestId ?? 'req_${p.userId}';
      if (pid == requestId) {
        return p.copyWith(
          friendStatus: decision == 'accept' ? 'friends' : 'none',
        );
      }
      return p;
    }).toList(growable: false);
  }

  @override
  Future<List<PublicStudentProfile>> fetchFriends() async {
    return _peers
        .where(
          (PublicStudentProfile p) =>
              !_blockedIds.contains(p.userId) && p.friendStatus == 'friends',
        )
        .toList(growable: false);
  }

  @override
  Future<void> blockUser(String blockedUserId, {String reason = ''}) async {
    _blockedIds.add(blockedUserId);
  }

  @override
  Future<List<PublicStudyRoomSummary>> listPublicRooms({
    String? gradeLevel,
    String? subjectCode,
  }) async {
    return _rooms
        .map((StudyRoomDetail r) => r.summary)
        .where((PublicStudyRoomSummary s) {
      if (s.visibility != 'public') return false;
      if (gradeLevel != null &&
          gradeLevel.trim().isNotEmpty &&
          s.gradeLevel != gradeLevel.trim()) {
        return false;
      }
      if (subjectCode != null &&
          subjectCode.trim().isNotEmpty &&
          s.subjectCode != subjectCode.trim()) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Future<StudyRoomDetail> createRoom({
    required String title,
    required String subjectCode,
    required String gradeLevel,
    String targetLevel = 'basic',
    String visibility = 'public',
    int maxMembers = 4,
    bool aiCompanionEnabled = true,
  }) async {
    final String id = 'room_${DateTime.now().microsecondsSinceEpoch}';
    final StudyRoomDetail created = StudyRoomDetail(
      summary: PublicStudyRoomSummary(
        roomId: id,
        roomCode: 'MC${(100 + _rooms.length).toString()}',
        title: title,
        subjectCode: subjectCode,
        gradeLevel: gradeLevel,
        targetLevel: targetLevel,
        targetLevelLabelVi:
            targetLevel == 'exam_prep' ? 'Đang ôn thi' : 'Cơ bản',
        visibility: visibility,
        maxMembers: maxMembers,
        memberCount: 1,
        aiCompanionEnabled: aiCompanionEnabled,
        ownerAlias: 'Bạn (Chủ phòng)',
        ownerAvatarId: 'avatar_sunrise',
      ),
      members: const <StudyRoomMemberTile>[
        StudyRoomMemberTile(
          userId: 'self_user',
          alias: 'Bạn (Chủ phòng)',
          avatarId: 'avatar_sunrise',
          role: 'host',
          micEnabled: false,
          camEnabled: false,
          statusNote: 'Đang tập trung',
          isSelf: true,
        ),
      ],
    );
    _rooms = <StudyRoomDetail>[created, ..._rooms];
    return created;
  }

  @override
  Future<StudyRoomDetail> joinRoom(
    String roomId, {
    String? roomCode,
    bool micEnabled = false,
    bool camEnabled = false,
    String statusNote = 'Đang tập trung',
  }) async {
    final int idx = _rooms.indexWhere(
      (StudyRoomDetail r) =>
          r.summary.roomId == roomId ||
          (roomCode != null &&
              r.summary.roomCode == roomCode.trim().toUpperCase()),
    );
    final StudyRoomDetail target = idx >= 0 ? _rooms[idx] : _rooms.first;
    final bool hasSelf =
        target.members.any((StudyRoomMemberTile m) => m.isSelf);
    final List<StudyRoomMemberTile> nextMembers = hasSelf
        ? target.members
        : <StudyRoomMemberTile>[
            ...target.members,
            StudyRoomMemberTile(
              userId: 'self_user',
              alias: 'Bạn',
              avatarId: 'avatar_sunrise',
              gradeLevel: target.summary.gradeLevel,
              role: 'member',
              micEnabled: micEnabled,
              camEnabled: camEnabled,
              statusNote: statusNote,
              isSelf: true,
            ),
          ];
    final StudyRoomDetail updated = target.copyWith(
      members: nextMembers,
      summary: PublicStudyRoomSummary(
        roomId: target.summary.roomId,
        roomCode: target.summary.roomCode,
        title: target.summary.title,
        subjectCode: target.summary.subjectCode,
        gradeLevel: target.summary.gradeLevel,
        targetLevel: target.summary.targetLevel,
        targetLevelLabelVi: target.summary.targetLevelLabelVi,
        visibility: target.summary.visibility,
        maxMembers: target.summary.maxMembers,
        memberCount: nextMembers.length,
        aiCompanionEnabled: target.summary.aiCompanionEnabled,
        ownerAlias: target.summary.ownerAlias,
        ownerAvatarId: target.summary.ownerAvatarId,
        matchScore: target.summary.matchScore,
        matchReasonVi: target.summary.matchReasonVi,
      ),
    );
    if (idx >= 0) {
      _rooms = List<StudyRoomDetail>.from(_rooms)..[idx] = updated;
    }
    return updated;
  }

  @override
  Future<StudyRoomDetail> updateRoomMedia(
    String roomId, {
    bool? micEnabled,
    bool? camEnabled,
    bool? aiCompanionEnabled,
    String? statusNote,
  }) async {
    final int idx =
        _rooms.indexWhere((StudyRoomDetail r) => r.summary.roomId == roomId);
    if (idx < 0) return _rooms.first;
    final StudyRoomDetail target = _rooms[idx];
    final List<StudyRoomMemberTile> nextMembers = target.members
        .map((StudyRoomMemberTile m) => m.isSelf
            ? m.copyWith(
                micEnabled: micEnabled,
                camEnabled: camEnabled,
                statusNote: statusNote,
              )
            : m)
        .toList(growable: false);
    final StudyRoomDetail updated = target.copyWith(
      members: nextMembers,
      summary: PublicStudyRoomSummary(
        roomId: target.summary.roomId,
        roomCode: target.summary.roomCode,
        title: target.summary.title,
        subjectCode: target.summary.subjectCode,
        gradeLevel: target.summary.gradeLevel,
        targetLevel: target.summary.targetLevel,
        targetLevelLabelVi: target.summary.targetLevelLabelVi,
        visibility: target.summary.visibility,
        maxMembers: target.summary.maxMembers,
        memberCount: nextMembers.length,
        aiCompanionEnabled:
            aiCompanionEnabled ?? target.summary.aiCompanionEnabled,
        ownerAlias: target.summary.ownerAlias,
        ownerAvatarId: target.summary.ownerAvatarId,
      ),
    );
    _rooms = List<StudyRoomDetail>.from(_rooms)..[idx] = updated;
    return updated;
  }

  @override
  Future<void> leaveRoom(String roomId, {bool transferHost = false}) async {
    final int idx =
        _rooms.indexWhere((StudyRoomDetail r) => r.summary.roomId == roomId);
    if (idx < 0) return;
    final StudyRoomDetail target = _rooms[idx];
    final List<StudyRoomMemberTile> nextMembers = target.members
        .where((StudyRoomMemberTile m) => !m.isSelf)
        .toList(growable: false);
    _rooms = List<StudyRoomDetail>.from(_rooms)
      ..[idx] = target.copyWith(members: nextMembers);
  }

  @override
  Future<StudyRoomDetail> heartbeatRoom(
    String roomId, {
    String? statusNote,
  }) =>
      fetchRoom(roomId);

  @override
  Future<void> closeRoom(String roomId) async {
    _rooms = _rooms
        .where((StudyRoomDetail room) => room.summary.roomId != roomId)
        .toList(growable: false);
  }

  @override
  Future<StudyRoomInviteLink> createRoomInvite(
    String roomId, {
    int ttlMinutes = 30,
    int maxUses = 8,
  }) async {
    const String token = 'dbg_opaque_token_001';
    const String link =
        'https://mindclock.app/study-rooms/join?invite=$token';
    return StudyRoomInviteLink(
      inviteId: 'inv_$roomId',
      roomId: roomId,
      inviteToken: token,
      inviteLink: link,
      qrPayload: link,
      maxUses: maxUses,
    );
  }

  @override
  Future<void> revokeRoomInvite(String roomId, String inviteId) async {}

  @override
  Future<StudyRoomDetail> redeemRoomInvite(
    String inviteToken, {
    String statusNote = 'Đang tập trung',
  }) =>
      joinRoom(_rooms.first.summary.roomId, statusNote: statusNote);

  @override
  Future<StudyRoomDetail> removeRoomMember(
    String roomId,
    String memberUserId,
  ) async {
    final int idx =
        _rooms.indexWhere((StudyRoomDetail r) => r.summary.roomId == roomId);
    final StudyRoomDetail target = _rooms[idx];
    final StudyRoomDetail updated = target.copyWith(
      members: target.members
          .where((StudyRoomMemberTile member) => member.userId != memberUserId)
          .toList(growable: false),
    );
    _rooms = List<StudyRoomDetail>.from(_rooms)..[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteRoom(String roomId) async {
    _rooms = _rooms
        .where((StudyRoomDetail room) => room.summary.roomId != roomId)
        .toList(growable: false);
  }

  @override
  Future<StudyRoomDetail> fetchRoom(String roomId) async =>
      _rooms.firstWhere((room) => room.summary.roomId == roomId);

  @override
  Future<StudyRoomDetail> updateRoomSettings(
    String roomId, {
    String? title,
    int? maxMembers,
    String? visibility,
    bool? aiCompanionEnabled,
  }) async {
    final index = _rooms.indexWhere((room) => room.summary.roomId == roomId);
    final room = _rooms[index];
    final next = room.copyWith(
        summary: room.summary.copyWith(
            title: title,
            maxMembers: maxMembers,
            visibility: visibility,
            aiCompanionEnabled: aiCompanionEnabled));
    _rooms = List.of(_rooms)..[index] = next;
    return next;
  }

  @override
  Future<StudyAiMatchResult> aiMatchGroups({
    String? subjectCode,
    String? gradeLevel,
    String? targetLevel,
  }) async {
    final List<PublicStudyRoomSummary> rooms = _rooms
        .map((StudyRoomDetail d) => d.summary)
        .where((PublicStudyRoomSummary s) => s.visibility == 'public')
        .toList(growable: false);
    final List<PublicStudentProfile> peers = _peers
        .where((PublicStudentProfile p) => !_blockedIds.contains(p.userId))
        .toList(growable: false);
    return StudyAiMatchResult(
      recommendedRooms: rooms,
      recommendedPeers: peers,
    );
  }

  @override
  Future<CommitmentGroupHub> fetchCommitmentGroupHub() async =>
      CommitmentGroupHub(
          groups: _commitmentGroup == null
              ? const <CommitmentGroupDetail>[]
              : <CommitmentGroupDetail>[_commitmentGroup!],
          incomingInvites: const <CommitmentGroupInviteItem>[],
          membershipLimit: 3);

  @override
  Future<CommitmentGroupDetail> createCommitmentGroup({
    required String name,
    String petName = 'Mầm',
  }) async {
    _commitmentGroup = CommitmentGroupDetail(
      groupId: 'fixture_commitment',
      groupCode: 'MAM123',
      name: name,
      ownerId: 'self_user',
      isOwner: true,
      isPrimary: true,
      maxMembers: 4,
      members: const <CommitmentGroupMemberItem>[
        CommitmentGroupMemberItem(
          userId: 'self_user',
          alias: 'Bạn',
          avatarId: 'avatar_sunrise',
          role: 'owner',
          isSelf: true,
        ),
      ],
      pendingRequests: const <CommitmentJoinRequestItem>[],
      pet: CommitmentPetSummary(
        keyName: 'mam',
        name: petName,
        stage: 1,
        stageLabelVi: 'Mầm non',
        totalCareDays: 0,
        currentStreakDays: 0,
        todayCareCount: 0,
        totalXp: 0,
        nextStageXp: 60,
        progressionVersion: 'pet-progression-v0.1',
      ),
    );
    return _commitmentGroup!;
  }

  @override
  Future<void> inviteCommitmentFriend(
      String groupId, String recipientUserId) async {}

  @override
  Future<void> respondCommitmentInvite(
      String inviteId, String decision) async {}

  @override
  Future<void> requestCommitmentJoin(String groupCode) async {}

  @override
  Future<CommitmentGroupDetail> respondCommitmentJoinRequest(
          String groupId, String requestId, String decision) async =>
      _commitmentGroup!;

  @override
  Future<CommitmentGroupDetail> removeCommitmentMember(
          String groupId, String memberUserId) async =>
      _commitmentGroup!;

  @override
  Future<void> leaveCommitmentGroup(String groupId) async {
    _commitmentGroup = null;
  }

  @override
  Future<void> deleteCommitmentGroup(String groupId) async {
    _commitmentGroup = null;
  }

  @override
  Future<CommitmentGroupHub> setPrimaryCommitmentGroup(String groupId) async =>
      fetchCommitmentGroupHub();

  @override
  Future<CommitmentGroupDetail> reportCommitmentBusyToday(
    String groupId, {
    String reason = 'exam',
  }) async =>
      _commitmentGroup!;

  int fixtureCoins = 60;
  int _seq = 1;

  void seedCommitmentGroupForTest({
    String name = 'Nhóm Toán 12',
    int initialCoins = 60,
    bool includeTeammateScheduleAndBounty = false,
  }) {
    fixtureCoins = initialCoins;
    final DiagnosticQuestion sampleQ = DiagnosticQuestionBank.catalog.firstWhere(
      (DiagnosticQuestion q) =>
          q.questionFormat == 'mcq' && q.options.length >= 4,
    );
    _commitmentGroup = CommitmentGroupDetail(
      groupId: 'fixture_commitment',
      groupCode: 'MAM123',
      name: name,
      ownerId: 'self_user',
      isOwner: true,
      isPrimary: true,
      maxMembers: 4,
      members: const <CommitmentGroupMemberItem>[
        CommitmentGroupMemberItem(
          userId: 'self_user',
          alias: 'Bạn',
          avatarId: 'avatar_sunrise',
          role: 'owner',
          isSelf: true,
        ),
        CommitmentGroupMemberItem(
          userId: 'peer_minh_anh',
          alias: 'Minh Anh',
          avatarId: 'avatar_book',
          role: 'member',
          isSelf: false,
        ),
      ],
      pendingRequests: const <CommitmentJoinRequestItem>[],
      pet: const CommitmentPetSummary(
        keyName: 'mam',
        name: 'Mầm',
        stage: 1,
        stageLabelVi: 'Mầm non',
        totalCareDays: 2,
        currentStreakDays: 2,
        todayCareCount: 1,
        memberCount: 2,
        totalXp: 20,
        nextStageXp: 60,
        progressionVersion: 'pet-progression-v0.1',
      ),
      schedules: includeTeammateScheduleAndBounty
          ? const <CommitmentGroupScheduleItem>[
              CommitmentGroupScheduleItem(
                scheduleId: 'sched_peer_1',
                localTime: '20:00',
                subjectCode: 'TOAN',
                label: 'Kèo ôn Toán tối',
                stakeCoins: 20,
                potTotalCoins: 20,
                myDecision: 'pending',
                myStakedCoins: 0,
              ),
            ]
          : const <CommitmentGroupScheduleItem>[],
      bounties: includeTeammateScheduleAndBounty
          ? <CommitmentMistakeBountyItem>[
              CommitmentMistakeBountyItem(
                bountyId: 'bounty_peer_1',
                authorUserId: 'peer_minh_anh',
                authorAlias: 'Minh Anh',
                isMine: false,
                subjectCode: sampleQ.subjectCode,
                topicLabelVi: sampleQ.topicTitleVi,
                questionId: sampleQ.id,
                promptExcerpt: sampleQ.prompt,
                questionFormat: 'multiple_choice',
                options: sampleQ.options,
                rewardCoins: 15,
                status: 'open',
              ),
            ]
          : const <CommitmentMistakeBountyItem>[],
    );
  }

  CommitmentGroupDetail _copyGroupWith({
    List<CommitmentGroupScheduleItem>? schedules,
    List<CommitmentMistakeBountyItem>? bounties,
  }) {
    final CommitmentGroupDetail cur = _commitmentGroup!;
    final CommitmentGroupDetail next = CommitmentGroupDetail(
      groupId: cur.groupId,
      groupCode: cur.groupCode,
      name: cur.name,
      ownerId: cur.ownerId,
      isOwner: cur.isOwner,
      isPrimary: cur.isPrimary,
      maxMembers: cur.maxMembers,
      members: cur.members,
      pendingRequests: cur.pendingRequests,
      pet: cur.pet,
      schedules: schedules ?? cur.schedules,
      bounties: bounties ?? cur.bounties,
    );
    _commitmentGroup = next;
    return next;
  }

  @override
  Future<Map<String, dynamic>> createGroupSchedule(
    String groupId, {
    required String localTime,
    required String subjectCode,
    String label = 'Hẹn học nhóm',
    int stakeCoins = 20,
  }) async {
    final int stake = stakeCoins >= 20 ? 20 : 0;
    if (stake > 0 && fixtureCoins < stake) {
      throw StateError('Cần tối thiểu $stake Xu để góp Hũ Kèo.');
    }
    if (stake > 0) {
      fixtureCoins -= stake;
    }
    final CommitmentGroupScheduleItem item = CommitmentGroupScheduleItem(
      scheduleId: 'sched_self_${_seq++}',
      localTime: localTime,
      subjectCode: subjectCode,
      label: label,
      stakeCoins: stake,
      potTotalCoins: stake,
      myDecision: 'accepted',
      myStakedCoins: stake,
    );
    if (_commitmentGroup != null) {
      _copyGroupWith(
        schedules: <CommitmentGroupScheduleItem>[
          item,
          ..._commitmentGroup!.schedules,
        ],
      );
    }
    return <String, dynamic>{
      'scheduleId': item.scheduleId,
      'stakeCoins': stake,
      'potTotalCoins': item.potTotalCoins,
      'totalCoins': fixtureCoins,
    };
  }

  @override
  Future<Map<String, dynamic>> acceptGroupSchedule(
    String scheduleId, {
    bool joinPot = true,
  }) async {
    final CommitmentGroupDetail cur = _commitmentGroup!;
    final List<CommitmentGroupScheduleItem> nextList =
        <CommitmentGroupScheduleItem>[];
    int staked = 0;
    int potTotal = 0;
    for (final CommitmentGroupScheduleItem s in cur.schedules) {
      if (s.scheduleId != scheduleId) {
        nextList.add(s);
        continue;
      }
      int nextMyStake = s.myStakedCoins;
      int nextPot = s.potTotalCoins;
      if (joinPot && s.stakeCoins > 0 && s.myStakedCoins == 0) {
        if (fixtureCoins < s.stakeCoins) {
          throw StateError('Cần tối thiểu ${s.stakeCoins} Xu để tham gia Hũ Kèo.');
        }
        fixtureCoins -= s.stakeCoins;
        nextMyStake = s.stakeCoins;
        nextPot += s.stakeCoins;
      }
      staked = nextMyStake;
      potTotal = nextPot;
      nextList.add(
        CommitmentGroupScheduleItem(
          scheduleId: s.scheduleId,
          localTime: s.localTime,
          subjectCode: s.subjectCode,
          label: s.label,
          stakeCoins: s.stakeCoins,
          potTotalCoins: nextPot,
          myDecision: 'accepted',
          myStakedCoins: nextMyStake,
        ),
      );
    }
    _copyGroupWith(schedules: nextList);
    return <String, dynamic>{
      'scheduleId': scheduleId,
      'decision': 'accepted',
      'stakedCoins': staked,
      'potTotalCoins': potTotal,
      'totalCoins': fixtureCoins,
    };
  }

  @override
  Future<CommitmentMistakeBountyItem> createGroupBounty(
    String groupId, {
    required String questionId,
  }) async {
    final DiagnosticQuestion q = DiagnosticQuestionBank.catalog.firstWhere(
      (DiagnosticQuestion item) => item.id == questionId,
      orElse: () => DiagnosticQuestionBank.catalog.first,
    );
    final CommitmentMistakeBountyItem bounty = CommitmentMistakeBountyItem(
      bountyId: 'bounty_self_${_seq++}',
      authorUserId: 'self_user',
      authorAlias: 'Bạn',
      isMine: true,
      subjectCode: q.subjectCode,
      topicLabelVi: q.topicTitleVi,
      questionId: q.id,
      promptExcerpt: q.prompt,
      questionFormat: 'multiple_choice',
      options: q.options,
      rewardCoins: 15,
      status: 'open',
    );
    if (_commitmentGroup != null) {
      _copyGroupWith(
        bounties: <CommitmentMistakeBountyItem>[
          bounty,
          ..._commitmentGroup!.bounties,
        ],
      );
    }
    return bounty;
  }

  @override
  Future<Map<String, dynamic>> rescueGroupBounty(
    String groupId,
    String bountyId, {
    required Object answerPayload,
    required String explanationVi,
  }) async {
    final CommitmentGroupDetail cur = _commitmentGroup!;
    final CommitmentMistakeBountyItem target = cur.bounties.firstWhere(
      (CommitmentMistakeBountyItem b) => b.bountyId == bountyId,
    );
    if (target.isMine) {
      throw StateError('Không thể tự giải câu của chính mình để nhận thưởng.');
    }
    if (target.status != 'open') {
      throw StateError('Câu này đã có bạn cùng nhóm giải giúp rồi.');
    }
    final String cleanNote = explanationVi.trim();
    if (cleanNote.length < 8) {
      throw StateError('Hãy viết ít nhất 1 câu giải thích ngắn gọn (từ 8 ký tự).');
    }
    final DiagnosticQuestion q = DiagnosticQuestionBank.catalog.firstWhere(
      (DiagnosticQuestion item) => item.id == target.questionId,
      orElse: () => DiagnosticQuestionBank.catalog.first,
    );
    final int? chosenIdx = answerPayload is int
        ? answerPayload
        : int.tryParse(answerPayload.toString());
    if (chosenIdx != q.correctIndex) {
      return <String, dynamic>{
        'rescued': false,
        'isCorrect': false,
        'coinsAwarded': 0,
        'totalCoins': fixtureCoins,
      };
    }
    fixtureCoins += target.rewardCoins;
    final List<CommitmentMistakeBountyItem> nextBounties = cur.bounties
        .map(
          (CommitmentMistakeBountyItem b) => b.bountyId == bountyId
              ? CommitmentMistakeBountyItem(
                  bountyId: b.bountyId,
                  authorUserId: b.authorUserId,
                  authorAlias: b.authorAlias,
                  isMine: b.isMine,
                  subjectCode: b.subjectCode,
                  topicLabelVi: b.topicLabelVi,
                  questionId: b.questionId,
                  promptExcerpt: b.promptExcerpt,
                  questionFormat: b.questionFormat,
                  options: b.options,
                  rewardCoins: b.rewardCoins,
                  status: 'rescued',
                  rescuerAlias: 'Bạn',
                  rescuerNoteVi: cleanNote,
                )
              : b,
        )
        .toList(growable: false);
    _copyGroupWith(bounties: nextBounties);
    return <String, dynamic>{
      'rescued': true,
      'isCorrect': true,
      'coinsAwarded': target.rewardCoins,
      'totalCoins': fixtureCoins,
    };
  }
}
