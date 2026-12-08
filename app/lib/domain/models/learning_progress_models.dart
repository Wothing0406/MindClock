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

/// Lỗi sai đã phát hiện theo chuyên đề trong một môn học (`T149`).
class SubjectErrorEntry {
  const SubjectErrorEntry({
    required this.topicId,
    required this.topicTitleVi,
    required this.misconceptionVi,
    this.occurrences = 1,
    this.resolved = false,
  });

  final String topicId;
  final String topicTitleVi;
  final String misconceptionVi;
  final int occurrences;
  final bool resolved;

  factory SubjectErrorEntry.fromJson(Map<String, dynamic> json) {
    return SubjectErrorEntry(
      topicId: (json['topicId'] as String? ?? '').trim(),
      topicTitleVi: (json['topicTitleVi'] as String? ?? 'Chuyên đề').trim(),
      misconceptionVi: (json['misconceptionVi'] as String? ?? '').trim(),
      occurrences: (json['occurrences'] as num?)?.toInt() ?? 1,
      resolved: json['resolved'] == true,
    );
  }
}

/// Ưu điểm đang vững theo chuyên đề trong một môn học (`T149`).
class SubjectStrengthEntry {
  const SubjectStrengthEntry({
    required this.topicId,
    required this.topicTitleVi,
    required this.accuracyPercent,
    this.creditedCorrect = 0,
    this.attempts = 0,
  });

  final String topicId;
  final String topicTitleVi;
  final int accuracyPercent;
  final int creditedCorrect;
  final int attempts;

  factory SubjectStrengthEntry.fromJson(Map<String, dynamic> json) {
    return SubjectStrengthEntry(
      topicId: (json['topicId'] as String? ?? '').trim(),
      topicTitleVi: (json['topicTitleVi'] as String? ?? 'Chuyên đề').trim(),
      accuracyPercent: (json['accuracyPercent'] as num?)?.toInt() ?? 0,
      creditedCorrect: (json['creditedCorrect'] as num?)?.toInt() ?? 0,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Tín hiệu chủ đề học sinh từng hỏi NPC tại Quán Cafe (`NPC Signal Loop`, `T149`).
class NpcAskedTopicSignal {
  const NpcAskedTopicSignal({
    required this.topicId,
    required this.topicTitleVi,
    this.askCount = 1,
    this.lastNpcId = '',
    this.questionSnippet = '',
  });

  final String topicId;
  final String topicTitleVi;
  final int askCount;
  final String lastNpcId;
  final String questionSnippet;

  factory NpcAskedTopicSignal.fromJson(Map<String, dynamic> json) {
    return NpcAskedTopicSignal(
      topicId: (json['topicId'] as String? ?? '').trim(),
      topicTitleVi: (json['topicTitleVi'] as String? ?? 'Chuyên đề').trim(),
      askCount: (json['askCount'] as num?)?.toInt() ?? 1,
      lastNpcId: (json['lastNpcId'] as String? ?? '').trim(),
      questionSnippet: (json['questionSnippet'] as String? ?? '').trim(),
    );
  }
}

/// Hồ sơ tổng hợp Ưu điểm & Lỗi sai theo từng môn học (`T149`).
class SubjectLearningProfile {
  const SubjectLearningProfile({
    required this.subjectCode,
    required this.gradeLevel,
    this.masteryScore = 50,
    this.scoreBandEstimate = '7,0-7,8',
    this.errors = const <SubjectErrorEntry>[],
    this.strengths = const <SubjectStrengthEntry>[],
    this.npcAskedTopics = const <NpcAskedTopicSignal>[],
    this.weakTopics = const <String>[],
    this.strongTopics = const <String>[],
    this.recommendedTransitionFocus = '',
  });

  final String subjectCode;
  final String gradeLevel;
  final int masteryScore;
  final String scoreBandEstimate;
  final List<SubjectErrorEntry> errors;
  final List<SubjectStrengthEntry> strengths;
  final List<NpcAskedTopicSignal> npcAskedTopics;
  final List<String> weakTopics;
  final List<String> strongTopics;
  final String recommendedTransitionFocus;

  factory SubjectLearningProfile.fromJson(Map<String, dynamic> json) {
    final List<SubjectErrorEntry> parsedErrors =
        ((json['errors'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> e) =>
                SubjectErrorEntry.fromJson(e.cast<String, dynamic>()))
            .where((SubjectErrorEntry e) => e.topicId.isNotEmpty && !e.resolved)
            .toList(growable: false);
    final List<SubjectStrengthEntry> parsedStrengths =
        ((json['strengths'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> s) =>
                SubjectStrengthEntry.fromJson(s.cast<String, dynamic>()))
            .where((SubjectStrengthEntry s) => s.topicId.isNotEmpty)
            .toList(growable: false);
    final List<NpcAskedTopicSignal> parsedNpc =
        ((json['npcAskedTopics'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<dynamic, dynamic>>()
            .map((Map<dynamic, dynamic> n) =>
                NpcAskedTopicSignal.fromJson(n.cast<String, dynamic>()))
            .where((NpcAskedTopicSignal n) => n.topicId.isNotEmpty)
            .toList(growable: false);

    return SubjectLearningProfile(
      subjectCode: (json['subjectCode'] as String? ?? 'TOAN').trim(),
      gradeLevel: (json['gradeLevel'] as String? ?? 'Lớp 12').trim(),
      masteryScore: (json['masteryScore'] as num?)?.toInt() ?? 50,
      scoreBandEstimate:
          (json['scoreBandEstimate'] as String? ?? '7,0-7,8').trim(),
      errors: parsedErrors,
      strengths: parsedStrengths,
      npcAskedTopics: parsedNpc,
      weakTopics: ((json['weakTopics'] as List<dynamic>?) ?? const <dynamic>[])
          .map((dynamic e) => e.toString())
          .where((String s) => s.isNotEmpty)
          .toList(growable: false),
      strongTopics:
          ((json['strongTopics'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .where((String s) => s.isNotEmpty)
              .toList(growable: false),
      recommendedTransitionFocus:
          (json['recommendedTransitionFocus'] as String? ?? '').trim(),
    );
  }

  /// Tổng hợp trực tiếp từ `LearningProgressLedger` cục bộ (0ms, hỗ trợ cả offline/guest).
  factory SubjectLearningProfile.fromLedger({
    required LearningProgressLedger ledger,
    required String subjectCode,
    String gradeLevel = 'Lớp 12',
    List<NpcAskedTopicSignal> npcSignals = const <NpcAskedTopicSignal>[],
  }) {
    final String cleanSubj = subjectCode.trim().toUpperCase();
    final List<SubjectErrorEntry> errors = <SubjectErrorEntry>[];
    final List<SubjectStrengthEntry> strengths = <SubjectStrengthEntry>[];
    final List<String> weakTopics = <String>[];
    final List<String> strongTopics = <String>[];

    for (final MistakeNotebookEntry m in ledger.unresolvedMistakes) {
      if (m.subjectCode.toUpperCase() != cleanSubj) continue;
      if (!weakTopics.contains(m.topicId)) {
        weakTopics.add(m.topicId);
      }
      if (!errors.any((SubjectErrorEntry e) => e.topicId == m.topicId)) {
        errors.add(
          SubjectErrorEntry(
            topicId: m.topicId,
            topicTitleVi: m.topicTitleVi,
            misconceptionVi: m.detectedMisconceptionVi,
          ),
        );
      }
    }

    int subjAttempts = 0;
    int subjCorrect = 0;
    for (final TopicMasteryRecord t in ledger.topics) {
      if (t.subjectCode.toUpperCase() != cleanSubj) continue;
      subjAttempts += t.attemptsCount;
      subjCorrect += t.correctCount;
      final int acc = t.accuracyPercent;
      if (t.attemptsCount > 0 &&
          (acc < 70 || t.attemptsCount - t.correctCount > t.correctCount)) {
        if (!weakTopics.contains(t.topicId)) weakTopics.add(t.topicId);
        if (!errors.any((SubjectErrorEntry e) => e.topicId == t.topicId)) {
          errors.add(
            SubjectErrorEntry(
              topicId: t.topicId,
              topicTitleVi: t.topicTitleVi,
              misconceptionVi:
                  'Tỷ lệ đúng hiện đạt $acc% (${t.correctCount}/${t.attemptsCount} câu).',
              occurrences: (t.attemptsCount - t.correctCount).clamp(1, 99),
            ),
          );
        }
      } else if (t.correctCount >= 1 && acc >= 70) {
        if (!strongTopics.contains(t.topicId)) strongTopics.add(t.topicId);
        strengths.add(
          SubjectStrengthEntry(
            topicId: t.topicId,
            topicTitleVi: t.topicTitleVi,
            accuracyPercent: acc,
            creditedCorrect: t.correctCount,
            attempts: t.attemptsCount,
          ),
        );
      }
    }

    final int mastery = subjAttempts <= 0
        ? 50
        : (35 + ((subjCorrect * 60) / subjAttempts).round()).clamp(15, 98);
    final double estScore = 5.0 + (mastery / 100.0) * 4.75;
    final String band =
        '${(estScore - 0.35).clamp(4.0, 9.6).toStringAsFixed(1).replaceAll('.', ',')}-'
        '${(estScore + 0.45).clamp(4.8, 10.0).toStringAsFixed(1).replaceAll('.', ',')}';

    final String focusText = errors.isNotEmpty
        ? 'Ưu tiên vá ${errors.length} lỗi sai (${errors.take(2).map((e) => e.topicTitleVi).join(', ')}) & củng cố ${strengths.length} ưu điểm.'
        : (strengths.isNotEmpty
            ? 'Giữ vững ${strengths.length} ưu điểm & nâng tầm giải đề chuẩn QĐ 764.'
            : 'Làm 1 Bộ đề chuyển để đo chuẩn ưu điểm & lỗi sai môn $cleanSubj.');

    return SubjectLearningProfile(
      subjectCode: cleanSubj,
      gradeLevel: gradeLevel,
      masteryScore: mastery,
      scoreBandEstimate: band,
      errors: errors,
      strengths: strengths,
      npcAskedTopics: npcSignals,
      weakTopics: weakTopics,
      strongTopics: strongTopics,
      recommendedTransitionFocus: focusText,
    );
  }
}

/// Siêu dữ liệu **Bộ đề chuyển** QĐ 764 (`T149`).
class TransitionExamMeta {
  const TransitionExamMeta({
    this.adaptiveMode = 'transition',
    this.timedExam = false,
    this.examDurationMinutes = 15,
    this.fullExamDurationMinutes = 50,
    this.questionCount = 3,
    this.targetDifficultyBoost = '+0.5..+1.0',
    this.weakOrNpcCount = 0,
    this.strongOrCurrentCount = 0,
    this.weakTopicIds = const <String>[],
    this.npcTopicIds = const <String>[],
    this.strongTopicIds = const <String>[],
    this.corpusReferenceEntries = 17054,
    this.recommendedTransitionFocus = '',
  });

  final String adaptiveMode;
  final bool timedExam;
  final int examDurationMinutes;
  final int fullExamDurationMinutes;
  final int questionCount;
  final String targetDifficultyBoost;
  final int weakOrNpcCount;
  final int strongOrCurrentCount;
  final List<String> weakTopicIds;
  final List<String> npcTopicIds;
  final List<String> strongTopicIds;
  final int corpusReferenceEntries;
  final String recommendedTransitionFocus;

  factory TransitionExamMeta.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> mix =
        (json['targetTopicsMix'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    return TransitionExamMeta(
      adaptiveMode: (json['adaptiveMode'] as String? ?? 'transition').trim(),
      timedExam: json['timedExam'] == true,
      examDurationMinutes: (json['examDurationMinutes'] as num?)?.toInt() ?? 15,
      fullExamDurationMinutes:
          (json['fullExamDurationMinutes'] as num?)?.toInt() ?? 50,
      questionCount: (json['questionCount'] as num?)?.toInt() ?? 3,
      targetDifficultyBoost:
          (json['targetDifficultyBoost'] as String? ?? '+0.5..+1.0').trim(),
      weakOrNpcCount: (mix['weakOrNpcCount'] as num?)?.toInt() ?? 0,
      strongOrCurrentCount: (mix['strongOrCurrentCount'] as num?)?.toInt() ?? 0,
      weakTopicIds:
          ((mix['weakTopicIds'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
      npcTopicIds: ((mix['npcTopicIds'] as List<dynamic>?) ?? const <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(growable: false),
      strongTopicIds:
          ((mix['strongTopicIds'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
      corpusReferenceEntries:
          (json['corpusReferenceEntries'] as num?)?.toInt() ?? 17054,
      recommendedTransitionFocus:
          (json['recommendedTransitionFocus'] as String? ?? '').trim(),
    );
  }
}

/// Kiểm định chống khoanh lụi (`< 2500ms` MCQ chưa có giải thích) (`T149`).
class AntiGuessingAudit {
  const AntiGuessingAudit({
    this.flaggedCount = 0,
    this.flaggedQuestionIds = const <String>[],
    this.fastTapRate = 0.0,
    this.blurCount = 0,
    this.totalElapsedMs = 0,
    this.trustStatus = 'verified',
    this.noteVi = '',
  });

  final int flaggedCount;
  final List<String> flaggedQuestionIds;
  final double fastTapRate;
  final int blurCount;
  final int totalElapsedMs;
  final String trustStatus;
  final String noteVi;

  factory AntiGuessingAudit.fromJson(Map<String, dynamic> json) {
    return AntiGuessingAudit(
      flaggedCount: (json['flaggedCount'] as num?)?.toInt() ?? 0,
      flaggedQuestionIds:
          ((json['flaggedQuestionIds'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
      fastTapRate: (json['fastTapRate'] as num?)?.toDouble() ?? 0.0,
      blurCount: (json['blurCount'] as num?)?.toInt() ?? 0,
      totalElapsedMs: (json['totalElapsedMs'] as num?)?.toInt() ?? 0,
      trustStatus: (json['trustStatus'] as String? ?? 'verified').trim(),
      noteVi: (json['noteVi'] as String? ?? '').trim(),
    );
  }
}

/// Delta hiệu quả tiến bộ sau khi hoàn thành Bộ đề chuyển (`T149`).
class EffectivenessDelta {
  const EffectivenessDelta({
    required this.subjectCode,
    required this.preMastery,
    required this.postMastery,
    required this.masteryDelta,
    this.estimatedScoreBefore = 6.5,
    this.estimatedScoreAfter = 6.8,
    this.scoreBandDelta = 0.3,
    this.resolvedErrors = const <String>[],
    this.reinforcedStrengths = const <String>[],
    this.newErrors = const <String>[],
    this.nextTransitionFocus = '',
  });

  final String subjectCode;
  final int preMastery;
  final int postMastery;
  final int masteryDelta;
  final double estimatedScoreBefore;
  final double estimatedScoreAfter;
  final double scoreBandDelta;
  final List<String> resolvedErrors;
  final List<String> reinforcedStrengths;
  final List<String> newErrors;
  final String nextTransitionFocus;

  factory EffectivenessDelta.fromJson(Map<String, dynamic> json) {
    return EffectivenessDelta(
      subjectCode: (json['subjectCode'] as String? ?? 'TOAN').trim(),
      preMastery: (json['preMastery'] as num?)?.toInt() ?? 50,
      postMastery: (json['postMastery'] as num?)?.toInt() ?? 50,
      masteryDelta: (json['masteryDelta'] as num?)?.toInt() ?? 0,
      estimatedScoreBefore:
          (json['estimatedScoreBefore'] as num?)?.toDouble() ?? 6.5,
      estimatedScoreAfter:
          (json['estimatedScoreAfter'] as num?)?.toDouble() ?? 6.5,
      scoreBandDelta: (json['scoreBandDelta'] as num?)?.toDouble() ?? 0.0,
      resolvedErrors:
          ((json['resolvedErrors'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
      reinforcedStrengths:
          ((json['reinforcedStrengths'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
      newErrors: ((json['newErrors'] as List<dynamic>?) ?? const <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(growable: false),
      nextTransitionFocus:
          (json['nextTransitionFocus'] as String? ?? '').trim(),
    );
  }
}
