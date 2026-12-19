enum StudyAiRequestStatus {
  idle,
  loading,
  ready,
  timeout,
  rateLimited,
  offline,
  authExpired,
  error,
}

class StudyHelpTurn {
  const StudyHelpTurn({
    required this.role,
    required this.contentVi,
    this.nextQuestionVi,
    this.helpLevel,
    this.safetyStatus,
    this.isOfflineFallback = false,
  });

  final String role; // 'user' hoặc 'assistant'
  final String contentVi;
  final String? nextQuestionVi;
  final String? helpLevel;
  final String? safetyStatus;
  final bool isOfflineFallback;

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'role': role,
        'contentVi': contentVi,
        if (nextQuestionVi != null && nextQuestionVi!.isNotEmpty)
          'nextQuestionVi': nextQuestionVi,
      };
}

class StudyHelpResponse {
  const StudyHelpResponse({
    required this.messageVi,
    this.nextQuestionVi,
    this.helpLevel = 'socratic',
    this.safetyStatus = 'safe',
    this.isDebugFixture = false,
  });

  static const String offlineFallbackMessageVi =
      'Ghi lại bước bạn đang vướng, rồi thử một cách khác.';

  final String messageVi;
  final String? nextQuestionVi;
  final String helpLevel;
  final String safetyStatus;
  final bool isDebugFixture;

  factory StudyHelpResponse.fromJson(
    Map<String, dynamic> json, {
    required bool isDebugFixture,
  }) {
    final String rawMessage =
        (json['message_vi'] ?? json['messageVi'] ?? '').toString().trim();
    final String rawNext =
        (json['next_question_vi'] ?? json['nextQuestionVi'] ?? '')
            .toString()
            .trim();
    return StudyHelpResponse(
      messageVi:
          rawMessage.isEmpty ? offlineFallbackMessageVi : rawMessage,
      nextQuestionVi: rawNext.isEmpty ? null : rawNext,
      helpLevel:
          (json['help_level'] ?? json['helpLevel'] ?? 'socratic').toString(),
      safetyStatus:
          (json['safety_status'] ?? json['safetyStatus'] ?? 'safe').toString(),
      isDebugFixture: isDebugFixture,
    );
  }
}

class RemoteStudySessionResult {
  const RemoteStudySessionResult({
    required this.remoteSessionId,
    required this.clientSessionId,
    required this.state,
    this.xpAwarded,
    this.xpStatus,
    this.dailyStudyXpRemaining,
    this.isDebugFixture = false,
  });

  final String remoteSessionId;
  final String clientSessionId;
  final String state;
  final int? xpAwarded;
  final String? xpStatus;
  final int? dailyStudyXpRemaining;
  final bool isDebugFixture;

  factory RemoteStudySessionResult.fromJson(
    Map<String, dynamic> json, {
    required String fallbackClientSessionId,
    required bool isDebugFixture,
  }) {
    final String clientId =
        (json['clientSessionId'] ?? fallbackClientSessionId).toString();
    final String remoteId =
        (json['sessionId'] ?? json['id'] ?? clientId).toString();
    return RemoteStudySessionResult(
      remoteSessionId: remoteId.isEmpty ? clientId : remoteId,
      clientSessionId: clientId,
      state: (json['state'] ?? 'synced').toString(),
      xpAwarded: (json['xpAwarded'] as num?)?.toInt(),
      xpStatus: json['xpStatus'] as String?,
      dailyStudyXpRemaining: (json['dailyStudyXpRemaining'] as num?)?.toInt(),
      isDebugFixture: isDebugFixture,
    );
  }
}

class PersonalizedPracticeQuestion {
  const PersonalizedPracticeQuestion({
    required this.questionId,
    required this.subjectCode,
    required this.gradeBand,
    required this.topicId,
    required this.difficulty,
    required this.prompt,
    required this.reasoningPromptVi,
    required this.steps,
    this.acceptedAnswers = const <String>[],
    this.hintVi,
    required this.status,
    required this.sourceType,
    required this.modelVersion,
    this.xpAwarded = 0,
    this.fallbackUsed = false,
    this.isDebugFixture = false,
  });

  final String questionId;
  final String subjectCode;
  final String gradeBand;
  final String topicId;
  final int difficulty;
  final String prompt;
  final String reasoningPromptVi;
  final List<String> steps;
  final List<String> acceptedAnswers;
  final String? hintVi;
  final String status;
  final String sourceType;
  final String modelVersion;
  final int xpAwarded;
  final bool fallbackUsed;
  final bool isDebugFixture;

  factory PersonalizedPracticeQuestion.fromJson(
    Map<String, dynamic> json, {
    required bool isDebugFixture,
  }) {
    final List<dynamic> rawSteps =
        (json['steps'] as List<dynamic>?) ?? const <dynamic>[];
    final List<dynamic> rawAccepted =
        (json['acceptedAnswers'] as List<dynamic>?) ?? const <dynamic>[];
    final String rawHint = (json['hintVi'] ?? '').toString().trim();
    return PersonalizedPracticeQuestion(
      questionId: (json['questionId'] ?? '').toString(),
      subjectCode: (json['subjectCode'] ?? 'TOAN').toString(),
      gradeBand: (json['gradeBand'] ?? 'Lớp 9').toString(),
      topicId: (json['topicId'] ?? '').toString(),
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      prompt: (json['prompt'] ?? '').toString(),
      reasoningPromptVi: (json['reasoningPromptVi'] ?? '').toString(),
      steps: rawSteps
          .map((dynamic e) => e.toString().trim())
          .where((String s) => s.isNotEmpty)
          .toList(growable: false),
      acceptedAnswers: rawAccepted
          .map((dynamic e) => e.toString().trim())
          .where((String s) => s.isNotEmpty)
          .toList(growable: false),
      hintVi: rawHint.isEmpty ? null : rawHint,
      status: (json['status'] ?? 'draft').toString(),
      sourceType: (json['sourceType'] ?? 'ai_personalized_draft').toString(),
      modelVersion: (json['modelVersion'] ?? 'gemini-3.8-flash').toString(),
      xpAwarded: (json['xpAwarded'] as num?)?.toInt() ?? 0,
      fallbackUsed: json['fallbackUsed'] == true,
      isDebugFixture: isDebugFixture,
    );
  }
}

class GeminiLiveSessionToken {
  const GeminiLiveSessionToken({
    required this.tokenName,
    required this.wsUrl,
    required this.model,
    required this.expiresAt,
    required this.expiresInSeconds,
    required this.responseModalities,
    required this.contextSummary,
    this.isMock = false,
    this.isDebugFixture = false,
  });

  final String tokenName;
  final String wsUrl;
  final String model;
  final String expiresAt;
  final int expiresInSeconds;
  final List<String> responseModalities;
  final String contextSummary;
  final bool isMock;
  final bool isDebugFixture;

  factory GeminiLiveSessionToken.fromJson(
    Map<String, dynamic> json, {
    required bool isDebugFixture,
  }) {
    final List<dynamic> rawModalities =
        (json['responseModalities'] as List<dynamic>?) ?? const <dynamic>['AUDIO'];
    return GeminiLiveSessionToken(
      tokenName: (json['tokenName'] ?? '').toString(),
      wsUrl: (json['wsUrl'] ?? '').toString(),
      model: (json['model'] ?? 'gemini-3.8-live').toString(),
      expiresAt: (json['expiresAt'] ?? '').toString(),
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 600,
      responseModalities: rawModalities
          .map((dynamic e) => e.toString().trim())
          .where((String s) => s.isNotEmpty)
          .toList(growable: false),
      contextSummary: (json['contextSummary'] ?? '').toString(),
      isMock: json['isMock'] == true,
      isDebugFixture: isDebugFixture,
    );
  }
}

class AiRoleOverviewItem {
  const AiRoleOverviewItem({
    required this.id,
    required this.titleVi,
    required this.ruleVi,
  });

  final String id;
  final String titleVi;
  final String ruleVi;

  factory AiRoleOverviewItem.fromJson(Map<String, dynamic> json) {
    return AiRoleOverviewItem(
      id: (json['id'] ?? '').toString(),
      titleVi: (json['titleVi'] ?? '').toString(),
      ruleVi: (json['ruleVi'] ?? '').toString(),
    );
  }
}

class AiWorkBackupItem {
  const AiWorkBackupItem({
    required this.id,
    required this.clientBackupId,
    required this.taskType,
    required this.subjectCode,
    required this.titleVi,
    required this.payload,
    required this.status,
    required this.reason,
    this.resumeAfterIso,
    this.errorMessageVi = '',
    this.updatedAtIso,
  });

  final String id;
  final String clientBackupId;
  final String taskType;
  final String subjectCode;
  final String titleVi;
  final Map<String, dynamic> payload;
  final String status;
  final String reason;
  final String? resumeAfterIso;
  final String errorMessageVi;
  final String? updatedAtIso;

  bool get isPendingResume => status == 'pending_resume';

  factory AiWorkBackupItem.fromJson(Map<String, dynamic> json) {
    final Object? rawPayload = json['payload'];
    final Map<String, dynamic> payloadMap = rawPayload is Map<String, dynamic>
        ? rawPayload
        : (rawPayload is Map
            ? Map<String, dynamic>.from(rawPayload)
            : const <String, dynamic>{});
    return AiWorkBackupItem(
      id: (json['id'] ?? '').toString(),
      clientBackupId: (json['clientBackupId'] ?? json['id'] ?? '').toString(),
      taskType: (json['taskType'] ?? 'exam_draft').toString(),
      subjectCode: (json['subjectCode'] ?? 'TOAN').toString(),
      titleVi: (json['titleVi'] ?? 'Bản lưu bài học').toString(),
      payload: payloadMap,
      status: (json['status'] ?? 'saved').toString(),
      reason: (json['reason'] ?? 'near_limit').toString(),
      resumeAfterIso: json['resumeAfterIso']?.toString(),
      errorMessageVi: (json['errorMessageVi'] ?? '').toString(),
      updatedAtIso: json['updatedAtIso']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clientBackupId': clientBackupId,
        'taskType': taskType,
        'subjectCode': subjectCode,
        'titleVi': titleVi,
        'payload': payload,
        'status': status,
        'reason': reason,
        if (resumeAfterIso != null) 'resumeAfterIso': resumeAfterIso,
        'errorMessageVi': errorMessageVi,
        if (updatedAtIso != null) 'updatedAtIso': updatedAtIso,
      };
}

class AiQuotaStatus {
  const AiQuotaStatus({
    required this.status,
    required this.usedToday,
    required this.dailyLimit,
    required this.remaining,
    required this.usageRatio,
    required this.resetAtIso,
    required this.retryAfterSeconds,
    required this.statusLabelVi,
    this.rolesSummaryVi = const <AiRoleOverviewItem>[],
    this.activeBackups = const <AiWorkBackupItem>[],
  });

  final String status; // 'ok' | 'near_limit' | 'exhausted'
  final int usedToday;
  final int dailyLimit;
  final int remaining;
  final double usageRatio;
  final String resetAtIso;
  final int retryAfterSeconds;
  final String statusLabelVi;
  final List<AiRoleOverviewItem> rolesSummaryVi;
  final List<AiWorkBackupItem> activeBackups;

  bool get isNearLimit => status == 'near_limit';
  bool get isExhausted => status == 'exhausted';

  factory AiQuotaStatus.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawRoles =
        (json['rolesSummaryVi'] as List<dynamic>?) ?? const <dynamic>[];
    final List<dynamic> rawBackups =
        (json['activeBackups'] as List<dynamic>?) ?? const <dynamic>[];
    return AiQuotaStatus(
      status: (json['status'] ?? 'ok').toString(),
      usedToday: (json['usedToday'] as num?)?.toInt() ?? 0,
      dailyLimit: (json['dailyLimit'] as num?)?.toInt() ?? 80,
      remaining: (json['remaining'] as num?)?.toInt() ?? 80,
      usageRatio: (json['usageRatio'] as num?)?.toDouble() ?? 0.0,
      resetAtIso: (json['resetAtIso'] ?? '').toString(),
      retryAfterSeconds: (json['retryAfterSeconds'] as num?)?.toInt() ?? 0,
      statusLabelVi: (json['statusLabelVi'] ?? 'Trợ lý học tập sẵn sàng').toString(),
      rolesSummaryVi: rawRoles
          .whereType<Map>()
          .map((Map<dynamic, dynamic> e) =>
              AiRoleOverviewItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      activeBackups: rawBackups
          .whereType<Map>()
          .map((Map<dynamic, dynamic> e) =>
              AiWorkBackupItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
    );
  }
}

class AiBackupResumeResult {
  const AiBackupResumeResult({
    required this.resumed,
    required this.status,
    required this.retryAfterSeconds,
    this.taskType,
    this.result,
    this.restoredPayload,
    this.backup,
    this.quotaStatus,
  });

  final bool resumed;
  final String status;
  final int retryAfterSeconds;
  final String? taskType;
  final Map<String, dynamic>? result;
  final Map<String, dynamic>? restoredPayload;
  final AiWorkBackupItem? backup;
  final AiQuotaStatus? quotaStatus;

  factory AiBackupResumeResult.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? toMap(Object? raw) {
      if (raw is Map<String, dynamic>) return raw;
      if (raw is Map) return Map<String, dynamic>.from(raw);
      return null;
    }

    final Map<String, dynamic>? rawBackup = toMap(json['backup']);
    final Map<String, dynamic>? rawQuota = toMap(json['quotaStatus']);
    return AiBackupResumeResult(
      resumed: json['resumed'] == true,
      status: (json['status'] ?? 'still_waiting').toString(),
      retryAfterSeconds: (json['retryAfterSeconds'] as num?)?.toInt() ?? 0,
      taskType: json['taskType']?.toString(),
      result: toMap(json['result']),
      restoredPayload: toMap(json['restoredPayload']),
      backup: rawBackup != null ? AiWorkBackupItem.fromJson(rawBackup) : null,
      quotaStatus: rawQuota != null ? AiQuotaStatus.fromJson(rawQuota) : null,
    );
  }
}
