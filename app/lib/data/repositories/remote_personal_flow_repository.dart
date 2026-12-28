import '../../domain/models/personal_flow_models.dart';
import '../../domain/models/xp_history.dart';
import '../../domain/models/study_profile.dart';
import '../../domain/models/subject_catalog.dart';
import '../../domain/models/timetable.dart';
import '../../domain/services/personal_flow_repository.dart';
import '../services/local_id_generator.dart';
import '../services/personal_api_client.dart';

class RemotePersonalFlowRepository implements PersonalFlowRepository {
  const RemotePersonalFlowRepository({required PersonalApiClient apiClient})
      : _apiClient = apiClient;

  final PersonalApiClient _apiClient;

  PersonalApiClient get apiClient => _apiClient;

  @override
  bool get isDebugFixture => false;

  @override
  Future<void> syncProfile({required StudyProfile profile}) async {
    final Map<String, dynamic> body = <String, dynamic>{
      if (profile.alias.trim().isNotEmpty) 'alias': profile.alias.trim(),
      if (profile.avatarId.trim().isNotEmpty)
        'avatarId': profile.avatarId.trim(),
      if (profile.gradeLevel != null && profile.gradeLevel!.trim().isNotEmpty)
        'gradeLevel': profile.gradeLevel!.trim(),
      'selectedSubjects': profile.selectedSubjectCodes,
      'goalLabel': profile.goalLabel.trim(),
    };
    await _apiClient.patchJson('/me', body: body);
  }

  @override
  Future<void> syncProfileCustomization({
    String? alias,
    String? gradeLevel,
    String? goalLabel,
    String? equippedTitleId,
    String? equippedBadgeId,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{
      if (alias != null && alias.trim().isNotEmpty) 'alias': alias.trim(),
      if (gradeLevel != null && gradeLevel.trim().isNotEmpty)
        'gradeLevel': gradeLevel.trim(),
      if (goalLabel != null) 'goalLabel': goalLabel.trim(),
      if (equippedTitleId != null && equippedTitleId.trim().isNotEmpty)
        'equippedTitleId': equippedTitleId.trim(),
      if (equippedBadgeId != null && equippedBadgeId.trim().isNotEmpty)
        'equippedBadgeId': equippedBadgeId.trim(),
    };
    if (body.isEmpty) return;
    await _apiClient.patchJson('/me', body: body);
  }

  @override
  Future<StudyProfile?> fetchProfileSnapshot() async {
    final Map<String, dynamic> json = await _apiClient.getJson('/me');
    final Object? rawSubjects = json['selectedSubjects'];
    final List<String> subjects = rawSubjects is List<dynamic>
        ? rawSubjects
            .whereType<String>()
            .map(SubjectCatalog.normalizeCode)
            .where((String s) => s.isNotEmpty)
            .toSet()
            .toList(growable: false)
        : const <String>[];
    final String rawAvatar = (json['avatarId'] as String? ?? 'sunrise').trim();
    final String normalizedAvatar =
        rawAvatar.startsWith('avatar_') ? rawAvatar.substring(7) : rawAvatar;
    return StudyProfile(
      alias: (json['alias'] as String? ?? '').trim(),
      avatarId: normalizedAvatar.isNotEmpty ? normalizedAvatar : 'sunrise',
      gradeLevel: json['gradeLevel'] as String?,
      selectedSubjectCodes: subjects,
      goalLabel: (json['goalLabel'] as String? ?? '').trim(),
    );
  }

  @override
  Future<void> recordConsent({
    required String scope,
    required String version,
    required bool granted,
  }) async {
    await _apiClient.postJson(
      '/me/consent',
      idempotencyKey: 'consent_${scope}_$version',
      body: <String, dynamic>{
        'scope': scope,
        'version': version,
        'granted': granted,
      },
    );
  }

  @override
  Future<void> syncTimetable({required WeeklyTimetable timetable}) async {
    final List<Map<String, dynamic>> slots = <Map<String, dynamic>>[];
    for (final DaySchedule day in timetable.days) {
      if (day.isRestDay) continue;
      for (final TimetableEntry entry in day.sortedEntries) {
        slots.add(<String, dynamic>{
          'weekday': day.weekday,
          'subjectCode': entry.subjectCode,
          'topicId': entry.note.trim().length <= 64 ? entry.note.trim() : '',
        });
        if (slots.length >= 56) break;
      }
      if (slots.length >= 56) break;
    }
    await _apiClient.putJson(
      '/timetable',
      body: <String, dynamic>{'slots': slots},
    );
  }

  @override
  Future<WeeklyTimetable?> fetchTimetableSnapshot() async {
    final Map<String, dynamic> json = await _apiClient.getJson('/timetable');
    final Object? rawSlots = json['slots'];
    if (rawSlots is! List<dynamic>) return null;
    final Map<int, List<TimetableEntry>> byDay = <int, List<TimetableEntry>>{
      for (int w = 1; w <= 7; w++) w: <TimetableEntry>[],
    };
    for (final Map<String, dynamic> item
        in rawSlots.whereType<Map<String, dynamic>>()) {
      final int weekday = (item['weekday'] as num?)?.toInt() ?? 1;
      if (weekday < 1 || weekday > 7) continue;
      final int pos = (item['position'] as num?)?.toInt() ?? byDay[weekday]!.length;
      final String subjectCode = SubjectCatalog.normalizeCode(
        item['subjectCode'] as String? ?? 'math',
      );
      final String note = (item['topicId'] as String? ?? '').trim();
      byDay[weekday]!.add(
        TimetableEntry(
          id: 'srv_${weekday}_$pos',
          subjectCode: subjectCode,
          startMinutes: 420 + pos * 50,
          note: note,
        ),
      );
    }
    final bool hasAny = byDay.values.any((List<TimetableEntry> e) => e.isNotEmpty);
    if (!hasAny) return null;
    return WeeklyTimetable(
      days: List<DaySchedule>.generate(7, (int idx) {
        final int w = idx + 1;
        final List<TimetableEntry> entries = byDay[w]!;
        return DaySchedule(
          weekday: w,
          isRestDay: entries.isEmpty && w == 7,
          entries: entries,
        );
      }),
    );
  }

  @override
  Future<void> deleteAccount() async {
    await _apiClient.deleteNoContent('/me');
  }

  @override
  Future<ChallengeQuestion> fetchNextChallenge({
    required String localDate,
    String? subjectCode,
    String mode = 'bank',
    String? difficulty,
    String? gradeLevel,
    List<String> excludeQuestionIds = const <String>[],
  }) async {
    final Map<String, String> query = <String, String>{
      'date': localDate,
      if (mode.trim().isNotEmpty) 'mode': mode.trim(),
      if (difficulty != null && difficulty.trim().isNotEmpty)
        'difficulty': difficulty.trim(),
      if (gradeLevel != null && gradeLevel.trim().isNotEmpty)
        'grade': gradeLevel.trim(),
      if (excludeQuestionIds.isNotEmpty)
        'exclude_ids': excludeQuestionIds.join(','),
    };
    if (subjectCode != null && subjectCode.trim().isNotEmpty) {
      query['subject'] = subjectCode.trim();
    }
    final Map<String, dynamic> json = await _apiClient.getJson(
      '/challenges/next',
      queryParameters: query,
    );
    return ChallengeQuestion.fromJson(json, isDebugFixture: false);
  }

  @override
  Future<StudySessionRecord> createOrSyncSession({
    required String alarmId,
    required String localSessionId,
    required String localDate,
    required String questionId,
    required int questionRevision,
    required DateTime startedAtUtc,
    required String idempotencyKey,
  }) async {
    final Map<String, dynamic> json = await _apiClient.postJson(
      '/sessions',
      idempotencyKey: idempotencyKey,
      body: <String, dynamic>{
        'alarmId': alarmId,
        'localSessionId': localSessionId,
        'localDate': localDate,
        'questionId': questionId,
        'questionRevision': questionRevision,
        'startedAt': startedAtUtc.toUtc().toIso8601String(),
      },
    );
    return StudySessionRecord.fromJson(json, localSessionId: localSessionId);
  }

  @override
  Future<StudySessionRecord> postSessionEvent({
    required String sessionId,
    required String eventType,
    required DateTime occurredAtUtc,
    required int version,
    required String idempotencyKey,
  }) async {
    final Map<String, dynamic> json = await _apiClient.postJson(
      '/sessions/$sessionId/events',
      idempotencyKey: idempotencyKey,
      body: <String, dynamic>{
        'eventType': eventType,
        'occurredAt': occurredAtUtc.toUtc().toIso8601String(),
        'version': version,
      },
    );
    return StudySessionRecord.fromJson(json, localSessionId: sessionId);
  }

  @override
  Future<SessionAbandonResult> abandonSession({
    required String sessionId,
    required String idempotencyKey,
    bool immediate = false,
  }) async {
    final String path = immediate
        ? '/sessions/$sessionId/abandon?immediate=true'
        : '/sessions/$sessionId/abandon';
    final Map<String, dynamic> json = await _apiClient.postJson(
      path,
      idempotencyKey: idempotencyKey,
      body: <String, dynamic>{'sessionId': sessionId, 'action': 'abandon'},
    );
    return SessionAbandonResult.fromJson(json);
  }

  @override
  Future<GradingResult> submitTextAnswer({
    required String sessionId,
    required String answerValue,
    required String reasoningText,
    required String clientAttemptId,
    required String idempotencyKey,
    int? selectedIndex,
    List<int>? quizAnswers,
  }) async {
    final Map<String, dynamic> json = await _apiClient.postJson(
      '/sessions/$sessionId/answers',
      idempotencyKey: idempotencyKey,
      body: <String, dynamic>{
        'answerValue': answerValue,
        'reasoningText': reasoningText,
        'clientAttemptId': clientAttemptId,
        if (selectedIndex != null) 'selectedIndex': selectedIndex,
        if (quizAnswers != null && quizAnswers.isNotEmpty)
          'quizAnswers': quizAnswers,
      },
    );
    return GradingResult.fromJson(
      json,
      isServerAuthoritative: true,
      isDebugFixture: false,
    );
  }

  @override
  Future<GradingResult> submitPhotoAttempt({
    required String sessionId,
    required String questionId,
    required String answerValue,
    required PhotoAttemptUpload photo,
    required String clientAttemptId,
    required String idempotencyKey,
  }) async {
    final Map<String, dynamic> json = await _apiClient.postMultipartAttempt(
      path: '/sessions/$sessionId/attempts',
      idempotencyKey: idempotencyKey,
      fields: <String, String>{
        'answerValue': answerValue,
        'questionId': questionId,
        'submissionKind': 'handwritten',
        'clientAttemptId': clientAttemptId,
      },
      photo: photo,
    );
    return GradingResult.fromJson(
      json,
      isServerAuthoritative: true,
      isDebugFixture: false,
    );
  }

  @override
  Future<FeedbackReportResult> reportGradingFeedback({
    required String sessionId,
    required String attemptId,
    required String category,
    required String idempotencyKey,
    String? comment,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{
      'attemptId': attemptId,
      'category': category,
      if (comment != null && comment.trim().isNotEmpty)
        'comment': comment.trim(),
    };
    final Map<String, dynamic> json = await _apiClient.postJson(
      '/sessions/$sessionId/feedback',
      idempotencyKey: idempotencyKey,
      body: body,
    );
    return FeedbackReportResult.fromJson(json);
  }

  @override
  Future<ProgressSummary> fetchProgressSummary() async {
    final Map<String, dynamic> json =
        await _apiClient.getJson('/progress/summary');
    return ProgressSummary.fromJson(
      json,
      isServerAuthoritative: true,
      isDebugFixture: false,
    );
  }

  @override
  Future<DailyReportSubmitResult> submitDailyReport({
    required int tasksCompleted,
    required String feeling,
    required String reflectionNote,
    required String idempotencyKey,
  }) async {
    final Map<String, dynamic> json = await _apiClient.postJson(
      '/progress/daily-report',
      idempotencyKey: idempotencyKey,
      body: <String, dynamic>{
        'tasksCompleted': tasksCompleted.clamp(0, 50),
        'feeling': feeling,
        'reflectionNote': reflectionNote.trim(),
      },
    );
    return DailyReportSubmitResult.fromJson(
      json,
      isServerAuthoritative: true,
      isDebugFixture: false,
    );
  }

  @override
  Future<List<DailyReportRecord>> fetchDailyReports({int limit = 14}) async {
    final Map<String, dynamic> json = await _apiClient.getJson(
      '/progress/daily-reports',
      queryParameters: <String, String>{
        'limit': limit.clamp(1, 60).toString(),
      },
    );
    final List<dynamic> items =
        json['items'] as List<dynamic>? ?? const <dynamic>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(DailyReportRecord.fromJson)
        .toList(growable: false);
  }

  @override
  Future<XpHistoryPage> fetchXpHistory({int limit = 20, int offset = 0}) async {
    return XpHistoryPage.fromJson(await _apiClient.getJson(
      '/progress/xp-history',
      queryParameters: {
        'limit': limit.clamp(1, 100).toString(),
        'offset': offset.clamp(0, 2147483647).toString(),
      },
    ));
  }

  @override
  Future<List<SessionHistoryItem>> fetchSessionHistory({
    int limit = 20,
    String? cursor,
  }) async {
    final Map<String, String> query = <String, String>{
      'limit': limit.clamp(1, 50).toString(),
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };
    final Map<String, dynamic> json = await _apiClient.getJson(
      '/sessions',
      queryParameters: query,
    );
    final List<dynamic> items =
        json['items'] as List<dynamic>? ?? const <dynamic>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(SessionHistoryItem.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<Map<String, dynamic>>> parseTimetableImage({
    required String imageBase64,
    String mimeType = 'image/jpeg',
  }) async {
    final Map<String, dynamic> res = await _apiClient.parseTimetableImage(
      imageBase64: imageBase64,
      mimeType: mimeType,
    );
    final List<dynamic> rawSlots =
        res['slots'] as List<dynamic>? ?? <dynamic>[];
    return rawSlots.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  @override
  Future<ProfileShowcase> fetchProfileShowcase() async {
    final Map<String, dynamic> json =
        await _apiClient.getJson('/profile/showcase');
    return ProfileShowcase.fromJson(json);
  }

  @override
  Future<WeeklySubjectLeaderboard> fetchWeeklySubjectLeaderboard({
    String subjectCode = 'TOAN',
    int limit = 20,
  }) async {
    final Map<String, dynamic> json = await _apiClient.getJson(
      '/leaderboard/weekly',
      queryParameters: <String, String>{
        'subject': subjectCode,
        'limit': limit.clamp(1, 50).toString(),
      },
    );
    return WeeklySubjectLeaderboard.fromJson(json);
  }

  Future<Map<String, dynamic>> fetchSharedWallet() {
    return _apiClient.getJson('/wallet');
  }

  Future<Map<String, dynamic>> fetchMorningMicroQuiz() {
    return _apiClient.getJson('/morning/micro-quiz');
  }

  Future<Map<String, dynamic>> submitMorningMicroQuiz({
    required String questionId,
    required int selectedIndex,
  }) {
    return _apiClient.postJson(
      '/morning/micro-quiz/submit',
      idempotencyKey: LocalIdGenerator.nextUuidV4(),
      body: <String, dynamic>{
        'questionId': questionId,
        'selectedIndex': selectedIndex,
      },
    );
  }

  Future<Map<String, dynamic>> startStreakRecoverQuest() {
    return _apiClient.postJson(
      '/streak/recover-quest/start',
      idempotencyKey: LocalIdGenerator.nextUuidV4(),
      body: const <String, dynamic>{},
    );
  }

  Future<Map<String, dynamic>> recoverYesterdayStreak({
    required String mode,
    String? questToken,
    List<Map<String, dynamic>>? answers,
  }) {
    return _apiClient.postJson(
      '/streak/recover',
      idempotencyKey: LocalIdGenerator.nextUuidV4(),
      body: <String, dynamic>{
        'mode': mode,
        if (questToken != null) 'questToken': questToken,
        if (answers != null) 'answers': answers,
      },
    );
  }

  Future<Map<String, dynamic>> buySharedWalletItem({
    required String itemType,
    String payWith = 'coins',
    int? costOverride,
    String? itemName,
    String? idempotencyKey,
  }) {
    return _apiClient.postJson(
      '/wallet/buy-item',
      idempotencyKey: idempotencyKey ?? LocalIdGenerator.nextUuidV4(),
      body: <String, dynamic>{
        'itemType': itemType,
        'payWith': payWith,
        if (costOverride != null) 'costOverride': costOverride,
        if (itemName != null) 'itemName': itemName,
      },
    );
  }

  Future<Map<String, dynamic>> useSharedBreakTicket({
    String? sessionId,
    bool useCoinsDirectly = false,
    String? idempotencyKey,
  }) {
    return _apiClient.postJson(
      '/wallet/use-break-ticket',
      idempotencyKey: idempotencyKey ?? LocalIdGenerator.nextUuidV4(),
      body: <String, dynamic>{
        if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
        'useCoinsDirectly': useCoinsDirectly,
      },
    );
  }
}
