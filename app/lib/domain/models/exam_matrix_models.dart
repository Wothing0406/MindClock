class ExamMatrixCellItem {
  const ExamMatrixCellItem({
    required this.id,
    required this.orderIndex,
    required this.topicId,
    required this.topicTitleVi,
    required this.weightPoints,
    required this.questionQuota,
    required this.difficultyBand,
    required this.verifyState,
    required this.userConfirmed,
    required this.armorHp,
    required this.armorRemaining,
    required this.attemptsCount,
    required this.correctCount,
  });

  final String id;
  final int orderIndex;
  final String topicId;
  final String topicTitleVi;
  final double weightPoints;
  final int questionQuota;
  final String difficultyBand;
  final String verifyState;
  final bool userConfirmed;
  final int armorHp;
  final int armorRemaining;
  final int attemptsCount;
  final int correctCount;

  String get difficultyLabelVi {
    switch (difficultyBand.toLowerCase()) {
      case 'easy':
        return 'Dễ';
      case 'hard':
        return 'Khó';
      default:
        return 'Vừa';
    }
  }

  factory ExamMatrixCellItem.fromJson(Map<String, dynamic> json) {
    return ExamMatrixCellItem(
      id: (json['id'] ?? '').toString(),
      orderIndex: (json['orderIndex'] as num?)?.toInt() ?? 0,
      topicId: (json['topicId'] ?? 'general').toString(),
      topicTitleVi: (json['topicTitleVi'] ?? 'Chủ đề trọng tâm').toString(),
      weightPoints: (json['weightPoints'] as num?)?.toDouble() ?? 1.0,
      questionQuota: (json['questionQuota'] as num?)?.toInt() ?? 2,
      difficultyBand: (json['difficultyBand'] ?? 'medium').toString(),
      verifyState: (json['verifyState'] ?? 'needs_review').toString(),
      userConfirmed: json['userConfirmed'] as bool? ?? false,
      armorHp: (json['armorHp'] as num?)?.toInt() ?? 30,
      armorRemaining: (json['armorRemaining'] as num?)?.toInt() ?? 0,
      attemptsCount: (json['attemptsCount'] as num?)?.toInt() ?? 0,
      correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class ExamMatrixItem {
  const ExamMatrixItem({
    required this.id,
    required this.ownerUserId,
    required this.scope,
    required this.trackKey,
    required this.subjectCode,
    required this.subjectLabelVi,
    required this.gradeLevel,
    required this.titleVi,
    required this.sourceKind,
    required this.sourceCleaned,
    required this.alignmentScore,
    required this.status,
    required this.bossTotalHp,
    required this.bossRemainingHp,
    required this.cells,
    this.groupId,
    this.examDate,
    this.sourceFileName = '',
  });

  final String id;
  final String ownerUserId;
  final String? groupId;
  final String scope;
  final String trackKey;
  final String subjectCode;
  final String subjectLabelVi;
  final String gradeLevel;
  final String titleVi;
  final String? examDate;
  final String sourceKind;
  final String sourceFileName;
  final bool sourceCleaned;
  final int alignmentScore;
  final String status;
  final int bossTotalHp;
  final int bossRemainingHp;
  final List<ExamMatrixCellItem> cells;

  double get armorRatio =>
      bossTotalHp <= 0 ? 0.0 : (bossRemainingHp / bossTotalHp).clamp(0.0, 1.0);

  factory ExamMatrixItem.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawCells =
        json['cells'] is List<dynamic> ? json['cells'] as List<dynamic> : const <dynamic>[];
    return ExamMatrixItem(
      id: (json['id'] ?? '').toString(),
      ownerUserId: (json['ownerUserId'] ?? '').toString(),
      groupId: json['groupId']?.toString(),
      scope: (json['scope'] ?? 'personal').toString(),
      trackKey: (json['trackKey'] ?? '').toString(),
      subjectCode: (json['subjectCode'] ?? 'TOAN').toString(),
      subjectLabelVi: (json['subjectLabelVi'] ?? json['subjectCode'] ?? 'Toán').toString(),
      gradeLevel: (json['gradeLevel'] ?? 'Lớp 12').toString(),
      titleVi: (json['titleVi'] ?? 'Ma trận ôn tập').toString(),
      examDate: json['examDate']?.toString(),
      sourceKind: (json['sourceKind'] ?? 'text').toString(),
      sourceFileName: (json['sourceFileName'] ?? '').toString(),
      sourceCleaned: json['sourceCleaned'] as bool? ?? false,
      alignmentScore: (json['alignmentScore'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'draft').toString(),
      bossTotalHp: (json['bossTotalHp'] as num?)?.toInt() ?? 0,
      bossRemainingHp: (json['bossRemainingHp'] as num?)?.toInt() ?? 0,
      cells: rawCells
          .whereType<Map<String, dynamic>>()
          .map(ExamMatrixCellItem.fromJson)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toGodotHostFragment() {
    final List<ExamMatrixCellItem> confirmed =
        cells.where((ExamMatrixCellItem c) => c.userConfirmed).toList();
    confirmed.sort((ExamMatrixCellItem a, ExamMatrixCellItem b) {
      final int aAlive = a.armorRemaining > 0 ? 1 : 0;
      final int bAlive = b.armorRemaining > 0 ? 1 : 0;
      if (aAlive != bAlive) return bAlive.compareTo(aAlive);
      return b.armorRemaining.compareTo(a.armorRemaining);
    });
    return <String, dynamic>{
      'activeMatrixId': id,
      'activeMatrixTitle': titleVi,
      'activeMatrixSubject': subjectCode,
      'activeMatrixTopics': confirmed
          .map((ExamMatrixCellItem c) => <String, String>{
                'cellId': c.id,
                'topicId': c.topicId,
                'topicTitleVi': c.topicTitleVi,
              })
          .toList(growable: false),
    };
  }
}

class ExamMatrixForecastItem {
  const ExamMatrixForecastItem({
    required this.matrixId,
    required this.summaryVi,
  });

  final String matrixId;
  final String summaryVi;

  factory ExamMatrixForecastItem.fromJson(Map<String, dynamic> json) {
    return ExamMatrixForecastItem(
      matrixId: (json['matrixId'] ?? '').toString(),
      summaryVi: (json['summaryVi'] ?? '').toString(),
    );
  }
}
