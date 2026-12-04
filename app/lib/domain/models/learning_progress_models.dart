/// Mô hình Sổ tay Lỗi sai & Bản đồ Chuyên đề Đã học (`T133` — MindClock Learning Ledger).
///
/// Thể hiện minh bạch học sinh:
/// 1. Đã rèn luyện bao nhiêu câu, độ chính xác bao nhiêu %, tập trung bao nhiêu phút.
/// 2. Đã học được những chuyên đề cụ thể nào theo từng môn THPT.
/// 3. Đã phát hiện những lỗi sai nào và đã tự sửa thành công bao nhiêu lỗi.
class TopicMasteryRecord {
  const TopicMasteryRecord({
    required this.topicId,
    required this.topicTitleVi,
    required this.subjectCode,
    required this.gradeBand,
    required this.attemptsCount,
    required this.correctCount,
    required this.lastPracticedIso,
  });

  final String topicId;
  final String topicTitleVi;
  final String subjectCode;
  final String gradeBand;
  final int attemptsCount;
  final int correctCount;
  final String lastPracticedIso;

  int get accuracyPercent =>
      attemptsCount <= 0 ? 0 : ((correctCount * 100) / attemptsCount).round();

  bool get isMastered => correctCount >= 2 && accuracyPercent >= 75;

  String get statusLabelVi {
    if (isMastered) return 'Đã nắm vững';
    if (correctCount >= 1) return 'Đang tiến bộ';
    return 'Cần ôn lại';
  }

  TopicMasteryRecord copyWith({
    String? topicTitleVi,
    String? gradeBand,
    int? attemptsCount,
    int? correctCount,
    String? lastPracticedIso,
  }) {
    return TopicMasteryRecord(
      topicId: topicId,
      topicTitleVi: topicTitleVi ?? this.topicTitleVi,
      subjectCode: subjectCode,
      gradeBand: gradeBand ?? this.gradeBand,
      attemptsCount: attemptsCount ?? this.attemptsCount,
      correctCount: correctCount ?? this.correctCount,
      lastPracticedIso: lastPracticedIso ?? this.lastPracticedIso,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'topicId': topicId,
        'topicTitleVi': topicTitleVi,
        'subjectCode': subjectCode,
        'gradeBand': gradeBand,
        'attemptsCount': attemptsCount,
        'correctCount': correctCount,
        'lastPracticedIso': lastPracticedIso,
      };

  factory TopicMasteryRecord.fromJson(Map<String, dynamic> json) {
    return TopicMasteryRecord(
      topicId: (json['topicId'] as String? ?? 'general').trim(),
      topicTitleVi: (json['topicTitleVi'] as String? ?? 'Chuyên đề trọng tâm').trim(),
      subjectCode: (json['subjectCode'] as String? ?? 'TOAN').trim(),
      gradeBand: (json['gradeBand'] as String? ?? 'Lớp 12').trim(),
      attemptsCount: (json['attemptsCount'] as num?)?.toInt() ?? 0,
      correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
      lastPracticedIso: (json['lastPracticedIso'] as String? ?? '').trim(),
    );
  }
}

class MistakeNotebookEntry {
  const MistakeNotebookEntry({
    required this.questionId,
    required this.subjectCode,
    required this.gradeBand,
    required this.topicId,
    required this.topicTitleVi,
    required this.prompt,
    required this.wrongAnswerText,
    required this.correctAnswerText,
    required this.detectedMisconceptionVi,
    required this.stepByStepFixVi,
    required this.recordedAtIso,
    this.resolved = false,
    this.resolvedAtIso,
  });

  final String questionId;
  final String subjectCode;
  final String gradeBand;
  final String topicId;
  final String topicTitleVi;
  final String prompt;
  final String wrongAnswerText;
  final String correctAnswerText;
  final String detectedMisconceptionVi;
  final String stepByStepFixVi;
  final String recordedAtIso;
  final bool resolved;
  final String? resolvedAtIso;

  MistakeNotebookEntry copyWith({
    String? wrongAnswerText,
    String? correctAnswerText,
    String? detectedMisconceptionVi,
    String? stepByStepFixVi,
    bool? resolved,
    String? resolvedAtIso,
  }) {
    return MistakeNotebookEntry(
      questionId: questionId,
      subjectCode: subjectCode,
      gradeBand: gradeBand,
      topicId: topicId,
      topicTitleVi: topicTitleVi,
      prompt: prompt,
      wrongAnswerText: wrongAnswerText ?? this.wrongAnswerText,
      correctAnswerText: correctAnswerText ?? this.correctAnswerText,
      detectedMisconceptionVi:
          detectedMisconceptionVi ?? this.detectedMisconceptionVi,
      stepByStepFixVi: stepByStepFixVi ?? this.stepByStepFixVi,
      recordedAtIso: recordedAtIso,
      resolved: resolved ?? this.resolved,
      resolvedAtIso: resolvedAtIso ?? this.resolvedAtIso,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'questionId': questionId,
        'subjectCode': subjectCode,
        'gradeBand': gradeBand,
        'topicId': topicId,
        'topicTitleVi': topicTitleVi,
        'prompt': prompt,
        'wrongAnswerText': wrongAnswerText,
        'correctAnswerText': correctAnswerText,
        'detectedMisconceptionVi': detectedMisconceptionVi,
        'stepByStepFixVi': stepByStepFixVi,
        'recordedAtIso': recordedAtIso,
        'resolved': resolved,
        'resolvedAtIso': resolvedAtIso,
      };

  factory MistakeNotebookEntry.fromJson(Map<String, dynamic> json) {
    return MistakeNotebookEntry(
      questionId: (json['questionId'] as String? ?? '').trim(),
      subjectCode: (json['subjectCode'] as String? ?? 'TOAN').trim(),
      gradeBand: (json['gradeBand'] as String? ?? 'Lớp 12').trim(),
      topicId: (json['topicId'] as String? ?? 'general').trim(),
      topicTitleVi: (json['topicTitleVi'] as String? ?? 'Chuyên đề').trim(),
      prompt: (json['prompt'] as String? ?? '').trim(),
      wrongAnswerText: (json['wrongAnswerText'] as String? ?? '').trim(),
      correctAnswerText: (json['correctAnswerText'] as String? ?? '').trim(),
      detectedMisconceptionVi:
          (json['detectedMisconceptionVi'] as String? ?? '').trim(),
      stepByStepFixVi: (json['stepByStepFixVi'] as String? ?? '').trim(),
      recordedAtIso: (json['recordedAtIso'] as String? ?? '').trim(),
      resolved: json['resolved'] as bool? ?? false,
      resolvedAtIso: json['resolvedAtIso'] as String?,
    );
  }
}

class LearningProgressLedger {
  const LearningProgressLedger({
    this.totalPracticed = 0,
    this.totalCorrect = 0,
    this.focusMinutes = 0,
    this.topics = const <TopicMasteryRecord>[],
    this.mistakes = const <MistakeNotebookEntry>[],
  });

  final int totalPracticed;
  final int totalCorrect;
  final int focusMinutes;
  final List<TopicMasteryRecord> topics;
  final List<MistakeNotebookEntry> mistakes;

  int get accuracyPercent =>
      totalPracticed <= 0 ? 0 : ((totalCorrect * 100) / totalPracticed).round();

  List<MistakeNotebookEntry> get unresolvedMistakes => mistakes
      .where((MistakeNotebookEntry m) => !m.resolved)
      .toList(growable: false);

  int get resolvedMistakeCount =>
      mistakes.where((MistakeNotebookEntry m) => m.resolved).length;

  int get masteredTopicCount =>
      topics.where((TopicMasteryRecord t) => t.isMastered).length;

  LearningProgressLedger recordQuestionOutcome({
    required String questionId,
    required String subjectCode,
    required String gradeBand,
    required String topicId,
    required String topicTitleVi,
    required String prompt,
    required bool isCorrect,
    required String studentAnswerText,
    required String correctAnswerText,
    required String detectedMisconceptionVi,
    required String stepByStepFixVi,
    required String nowIso,
  }) {
    final String cleanTopicId =
        topicId.trim().isEmpty ? '${subjectCode}_general' : topicId.trim();
    final List<TopicMasteryRecord> nextTopics = List<TopicMasteryRecord>.of(topics);
    final int existingTopicIdx = nextTopics.indexWhere(
      (TopicMasteryRecord t) => t.topicId == cleanTopicId,
    );
    if (existingTopicIdx >= 0) {
      final TopicMasteryRecord prev = nextTopics[existingTopicIdx];
      nextTopics[existingTopicIdx] = prev.copyWith(
        topicTitleVi: topicTitleVi.isNotEmpty ? topicTitleVi : prev.topicTitleVi,
        gradeBand: gradeBand,
        attemptsCount: prev.attemptsCount + 1,
        correctCount: prev.correctCount + (isCorrect ? 1 : 0),
        lastPracticedIso: nowIso,
      );
    } else {
      nextTopics.insert(
        0,
        TopicMasteryRecord(
          topicId: cleanTopicId,
          topicTitleVi:
              topicTitleVi.isNotEmpty ? topicTitleVi : 'Chuyên đề $subjectCode',
          subjectCode: subjectCode,
          gradeBand: gradeBand,
          attemptsCount: 1,
          correctCount: isCorrect ? 1 : 0,
          lastPracticedIso: nowIso,
        ),
      );
    }

    final List<MistakeNotebookEntry> nextMistakes =
        List<MistakeNotebookEntry>.of(mistakes);
    final int existingMistakeIdx = nextMistakes.indexWhere(
      (MistakeNotebookEntry m) => m.questionId == questionId,
    );

    if (isCorrect) {
      if (existingMistakeIdx >= 0 && !nextMistakes[existingMistakeIdx].resolved) {
        nextMistakes[existingMistakeIdx] =
            nextMistakes[existingMistakeIdx].copyWith(
          resolved: true,
          resolvedAtIso: nowIso,
        );
      }
    } else {
      final MistakeNotebookEntry updated = MistakeNotebookEntry(
        questionId: questionId,
        subjectCode: subjectCode,
        gradeBand: gradeBand,
        topicId: cleanTopicId,
        topicTitleVi: topicTitleVi,
        prompt: prompt,
        wrongAnswerText: studentAnswerText,
        correctAnswerText: correctAnswerText,
        detectedMisconceptionVi: detectedMisconceptionVi,
        stepByStepFixVi: stepByStepFixVi,
        recordedAtIso: nowIso,
        resolved: false,
      );
      if (existingMistakeIdx >= 0) {
        nextMistakes.removeAt(existingMistakeIdx);
      }
      nextMistakes.insert(0, updated);
      if (nextMistakes.length > 40) {
        nextMistakes.removeRange(40, nextMistakes.length);
      }
    }

    return LearningProgressLedger(
      totalPracticed: totalPracticed + 1,
      totalCorrect: totalCorrect + (isCorrect ? 1 : 0),
      focusMinutes: focusMinutes,
      topics: nextTopics,
      mistakes: nextMistakes,
    );
  }

  LearningProgressLedger addFocusMinutes(int deltaMinutes) {
    if (deltaMinutes <= 0) return this;
    return LearningProgressLedger(
      totalPracticed: totalPracticed,
      totalCorrect: totalCorrect,
      focusMinutes: focusMinutes + deltaMinutes,
      topics: topics,
      mistakes: mistakes,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'totalPracticed': totalPracticed,
        'totalCorrect': totalCorrect,
        'focusMinutes': focusMinutes,
        'topics': topics.map((TopicMasteryRecord t) => t.toJson()).toList(),
        'mistakes':
            mistakes.map((MistakeNotebookEntry m) => m.toJson()).toList(),
      };

  factory LearningProgressLedger.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawTopics =
        json['topics'] as List<dynamic>? ?? const <dynamic>[];
    final List<dynamic> rawMistakes =
        json['mistakes'] as List<dynamic>? ?? const <dynamic>[];
    return LearningProgressLedger(
      totalPracticed: (json['totalPracticed'] as num?)?.toInt() ?? 0,
      totalCorrect: (json['totalCorrect'] as num?)?.toInt() ?? 0,
      focusMinutes: (json['focusMinutes'] as num?)?.toInt() ?? 0,
      topics: rawTopics
          .whereType<Map<String, dynamic>>()
          .map(TopicMasteryRecord.fromJson)
          .toList(growable: false),
      mistakes: rawMistakes
          .whereType<Map<String, dynamic>>()
          .map(MistakeNotebookEntry.fromJson)
          .toList(growable: false),
    );
  }
}
