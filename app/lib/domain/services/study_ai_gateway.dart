import '../models/study_ai_models.dart';
import '../models/study_focus_models.dart';

/// - `POST /v1/study/sessions` (tạo/đồng bộ metadata idempotent)
/// - `POST /v1/study/sessions/{id}/finish` (kết thúc idempotent)
abstract interface class StudyAiGateway {
  bool get isDebugFixture;

  Future<RemoteStudySessionResult> createStudySession({
    required StudyFocusSessionSnapshot snapshot,
    required String idempotencyKey,
  });

  Future<RemoteStudySessionResult> finishStudySession({
    required StudyFocusRecord record,
    required String idempotencyKey,
  });

  Future<StudyHelpResponse> requestHelp({
    required String sessionId,
    required String taskTitle,
    String? subjectCode,
    String? gradeLevel,
    required String questionText,
    required List<StudyHelpTurn> recentTurns,
    required String idempotencyKey,
  });

  Future<PersonalizedPracticeQuestion> generatePersonalizedQuestion({
    required String subjectCode,
    String? gradeLevel,
    String? topicHint,
    int difficulty = 1,
    required String idempotencyKey,
  });

  Future<GeminiLiveSessionToken> requestLiveToken({
    String? sessionId,
    required String subjectCode,
    String? gradeLevel,
    required String taskTitle,
    String responseModality = 'AUDIO',
    required bool consentGranted,
  });

  Future<void> syncLearningProfile({
    String? alias,
    String? gradeLevel,
    List<String>? selectedSubjects,
    bool? liveConsentGranted,
  });
}
