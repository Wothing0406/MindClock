import '../models/community_models.dart';
import '../models/commitment_group_models.dart';

abstract interface class CommunityRepository {
  bool get isDebugFixture;

  Future<PublicStudentProfile> fetchPublicProfile(String userId);

  Future<List<PublicStudentProfile>> searchUsers({
    String query = '',
    String? gradeLevel,
    String? subjectCode,
  });

  Future<void> sendFriendRequest(
    String receiverUserId, {
    String messageVi = '',
  });

  Future<({List<FriendRequestItem> incoming, List<FriendRequestItem> outgoing})>
      fetchFriendRequests();

  Future<void> respondFriendRequest(String requestId, String decision);

  Future<List<PublicStudentProfile>> fetchFriends();

  Future<void> blockUser(String blockedUserId, {String reason = ''});

  Future<List<PublicStudyRoomSummary>> listPublicRooms({
    String? gradeLevel,
    String? subjectCode,
  });

  Future<StudyRoomDetail> createRoom({
    required String title,
    required String subjectCode,
    required String gradeLevel,
    String targetLevel = 'basic',
    String visibility = 'public',
    int maxMembers = 4,
    bool aiCompanionEnabled = true,
  });

  Future<StudyRoomDetail> joinRoom(
    String roomId, {
    String? roomCode,
    bool micEnabled = false,
    bool camEnabled = false,
    String statusNote = 'Đang tập trung',
  });

  Future<StudyRoomDetail> updateRoomMedia(
    String roomId, {
    bool? micEnabled,
    bool? camEnabled,
    bool? aiCompanionEnabled,
    String? statusNote,
  });

  Future<void> leaveRoom(String roomId, {bool transferHost = false});

  Future<StudyRoomDetail> heartbeatRoom(
    String roomId, {
    String? statusNote,
  });

  Future<void> closeRoom(String roomId);

  Future<StudyRoomInviteLink> createRoomInvite(
    String roomId, {
    int ttlMinutes = 30,
    int maxUses = 8,
  });

  Future<void> revokeRoomInvite(String roomId, String inviteId);

  Future<StudyRoomDetail> redeemRoomInvite(
    String inviteToken, {
    String statusNote = 'Đang tập trung',
  });

  Future<StudyRoomDetail> removeRoomMember(
    String roomId,
    String memberUserId,
  );

  Future<void> deleteRoom(String roomId);

  Future<StudyRoomDetail> fetchRoom(String roomId);

  Future<StudyRoomDetail> updateRoomSettings(
    String roomId, {
    String? title,
    int? maxMembers,
    String? visibility,
    bool? aiCompanionEnabled,
  });

  Future<StudyAiMatchResult> aiMatchGroups({
    String? subjectCode,
    String? gradeLevel,
    String? targetLevel,
  });

  Future<CommitmentGroupHub> fetchCommitmentGroupHub();
  Future<CommitmentGroupDetail> createCommitmentGroup({
    required String name,
    String petName = 'Mầm',
  });
  Future<void> inviteCommitmentFriend(String groupId, String recipientUserId);
  Future<void> respondCommitmentInvite(String inviteId, String decision);
  Future<void> requestCommitmentJoin(String groupCode);
  Future<CommitmentGroupDetail> respondCommitmentJoinRequest(
      String groupId, String requestId, String decision);
  Future<CommitmentGroupDetail> removeCommitmentMember(
      String groupId, String memberUserId);
  Future<void> leaveCommitmentGroup(String groupId);
  Future<void> deleteCommitmentGroup(String groupId);
  Future<CommitmentGroupHub> setPrimaryCommitmentGroup(String groupId);
  Future<CommitmentGroupDetail> reportCommitmentBusyToday(
    String groupId, {
    String reason = 'exam',
  });
  Future<Map<String, dynamic>> createGroupSchedule(
    String groupId, {
    required String localTime,
    required String subjectCode,
    String label = 'Hẹn học nhóm',
    int stakeCoins = 20,
  });
  Future<Map<String, dynamic>> acceptGroupSchedule(
    String scheduleId, {
    bool joinPot = true,
  });
  Future<CommitmentMistakeBountyItem> createGroupBounty(
    String groupId, {
    required String questionId,
  });
  Future<Map<String, dynamic>> rescueGroupBounty(
    String groupId,
    String bountyId, {
    required Object answerPayload,
    required String explanationVi,
  });
}
