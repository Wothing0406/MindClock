import '../game/solo_training_question_bank.dart';

/// Mệnh đề con `a), b), c), d)` trong **PHẦN II — Trắc nghiệm Đúng / Sai** chuẩn THPT GDPT 2018 (`T135`).
class DiagnosticStatement {
  const DiagnosticStatement({
    required this.key,
    required this.textVi,
    required this.isTrue,
    required this.explanationVi,
  });

  final String key;
  final String textVi;
  final bool isTrue;
  final String explanationVi;

  factory DiagnosticStatement.fromJson(Map<String, dynamic> json) {
    return DiagnosticStatement(
      key: (json['key'] as String? ?? 'a').trim(),
      textVi: (json['textVi'] as String? ?? '').trim(),
      isTrue: json['isTrue'] == true,
      explanationVi: (json['explanationVi'] as String? ?? '').trim(),
    );
  }
}

/// Câu hỏi rèn luyện chuẩn Đề thi Tốt nghiệp THPT GDPT 2018 đủ **3 Phần rõ chữ** (`T135`):
/// - `examPart == 1` (`questionFormat == 'mcq'`): **PHẦN I. Trắc nghiệm 4 phương án lựa chọn**
/// - `examPart == 2` (`questionFormat == 'true_false_4'`): **PHẦN II. Trắc nghiệm Đúng / Sai (4 mệnh đề a, b, c, d)**
/// - `examPart == 3` (`questionFormat == 'short_answer'`): **PHẦN III. Trắc nghiệm Trả lời ngắn (tự tính & điền đáp số)**
class DiagnosticQuestion {
  const DiagnosticQuestion({
    required this.id,
    required this.subjectCode,
    required this.subjectLabelVi,
    required this.gradeBand,
    required this.topicId,
    required this.topicTitleVi,
    required this.prompt,
    this.options = const <String>[],
    this.correctIndex = 0,
    this.optionMisconceptionsVi = const <String>[],
    required this.stepByStepFixVi,
    required this.keyFormulaVi,
    this.difficultyBand = 2,
    this.difficultyLabelVi = 'Bậc 2/4 · Thông hiểu',
    this.examPart = 1,
    this.examPartLabelVi = 'PHẦN I · Trắc nghiệm 4 phương án',
    this.questionFormat = 'mcq',
    this.isReviewTopic = false,
    this.statements = const <DiagnosticStatement>[],
    this.shortAnswerCanonical = '',
    this.acceptedAnswers = const <String>[],
    this.shortAnswerUnitHintVi = '',
    this.numericTrapsVi = const <String, String>{},
  });

  final String id;
  final String subjectCode;
  final String subjectLabelVi;
  final String gradeBand;
  final String topicId;
  final String topicTitleVi;
  final String prompt;
  final List<String> options;
  final int correctIndex;

  /// Giải thích đích danh lỗi nhầm lẫn ứng với từng phương án `0..3` (Phần I).
  final List<String> optionMisconceptionsVi;
  final String stepByStepFixVi;
  final String keyFormulaVi;
  final int difficultyBand;
  final String difficultyLabelVi;

  /// Cấu trúc 3 Phần chuẩn THPT GDPT 2018 (`1`, `2`, `3`).
  final int examPart;
  final String examPartLabelVi;
  final String questionFormat; // 'mcq' | 'true_false_4' | 'short_answer'
  final bool isReviewTopic;

  /// Dành cho PHẦN II (`true_false_4`): 4 mệnh đề `a), b), c), d)`.
  final List<DiagnosticStatement> statements;

  /// Dành cho PHẦN III (`short_answer`): đáp số chuẩn & tập biến thể dấu `,` / `.`.
  final String shortAnswerCanonical;
  final List<String> acceptedAnswers;
  final String shortAnswerUnitHintVi;
  final Map<String, String> numericTrapsVi;

  String get correctOptionText {
    if (questionFormat == 'true_false_4' && statements.isNotEmpty) {
      return statements
          .map((DiagnosticStatement s) => '${s.key}) ${s.isTrue ? "Đúng" : "Sai"}')
          .join(' · ');
    }
    if (questionFormat == 'short_answer') {
      return shortAnswerCanonical;
    }
    return options.isNotEmpty
        ? options[correctIndex.clamp(0, options.length - 1)]
        : '';
  }

  factory DiagnosticQuestion.fromMorningDeckJson(Map<String, dynamic> json) {
    final String subj = DiagnosticQuestionBank.normalizeSubjectCode(
      (json['subjectCode'] as String? ?? 'TOAN'),
    );
    final List<String> opts =
        (json['options'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(growable: false);
    final List<String> whys =
        (json['optionMisconceptionsVi'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(growable: false);
    final List<DiagnosticStatement> stmts =
        (json['statements'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(DiagnosticStatement.fromJson)
            .toList(growable: false);
    final List<String> accepted =
        (json['acceptedAnswers'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(growable: false);

    final int part = ((json['examPart'] as num?)?.toInt() ?? 1).clamp(1, 3);
    final String rawFormat = (json['questionFormat'] as String? ?? '').trim();
    final String qFormat = rawFormat.isNotEmpty
        ? rawFormat
        : (part == 2 && stmts.length >= 4
            ? 'true_false_4'
            : (part == 3 ? 'short_answer' : 'mcq'));
    final int band =
        ((json['difficultyBand'] as num?)?.toInt() ?? 2).clamp(1, 4);
    final String shortCanonical =
        (json['shortAnswerText'] as String? ?? (accepted.isNotEmpty ? accepted.first : ''))
            .trim();

    return DiagnosticQuestion(
      id: (json['questionId'] as String? ?? 'mdeck_item').trim(),
      subjectCode: subj,
      subjectLabelVi: DiagnosticQuestionBank.subjectLabelOf(subj),
      gradeBand: (json['gradeBand'] as String? ?? 'Lớp 12').trim(),
      topicId: (json['topicId'] as String? ?? 'general').trim(),
      topicTitleVi: (json['topicTitleVi'] as String? ?? 'Chuyên đề THPT').trim(),
      prompt: (json['prompt'] as String? ?? '').trim(),
      options: qFormat == 'mcq'
          ? (opts.length >= 4 ? opts : const <String>['A', 'B', 'C', 'D'])
          : opts,
      correctIndex:
          ((json['correctOptionIndex'] as num?)?.toInt() ?? 0).clamp(0, 3),
      optionMisconceptionsVi: qFormat == 'mcq'
          ? (whys.length >= 4
              ? whys
              : List<String>.filled(
                  4,
                  'Đối chiếu lại công thức gốc SGK GDPT 2018.',
                ))
          : whys,
      stepByStepFixVi: (json['stepByStepFixVi'] as String? ?? '').trim(),
      keyFormulaVi: (json['keyFormulaVi'] as String? ?? '').trim(),
      difficultyBand: band,
      difficultyLabelVi: (json['difficultyLabelVi'] as String? ??
              DiagnosticQuestionBank.bandLabelVi(band))
          .trim(),
      examPart: part,
      examPartLabelVi: (json['examPartLabelVi'] as String? ??
              DiagnosticQuestionBank.examPartLabelOf(part))
          .trim(),
      questionFormat: qFormat,
      isReviewTopic: json['isReviewTopic'] == true,
      statements: stmts,
      shortAnswerCanonical: shortCanonical,
      acceptedAnswers: accepted,
      shortAnswerUnitHintVi:
          (json['shortAnswerUnitHintVi'] as String? ?? '').trim(),
    );
  }
}

class DiagnosticEvaluation {
  const DiagnosticEvaluation({
    required this.isCorrect,
    required this.chosenOptionText,
    required this.correctOptionText,
    required this.misconceptionVi,
    required this.stepByStepFixVi,
    required this.keyFormulaVi,
    this.scorePoints = 0.0,
    this.scoreLabelVi = '',
    this.matchedStatementsCount = 0,
  });

  final bool isCorrect;
  final String chosenOptionText;
  final String correctOptionText;
  final String misconceptionVi;
  final String stepByStepFixVi;
  final String keyFormulaVi;
  final double scorePoints;
  final String scoreLabelVi;
  final int matchedStatementsCount;
}

class DiagnosticQuestionBank {
  const DiagnosticQuestionBank._();

  static const Map<String, String> subjectNamesVi = <String, String>{
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'VAT_LI': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'TIENG_ANH': 'Tiếng Anh',
    'SINH_HOC': 'Sinh học',
    'NGU_VAN': 'Ngữ văn',
  };

  static String subjectLabelOf(String code) {
    final String upper = normalizeSubjectCode(code);
    return subjectNamesVi[upper] ?? 'Tổng hợp';
  }

  static String examPartLabelOf(int examPart) => switch (examPart.clamp(1, 3)) {
        1 => 'PHẦN I · Trắc nghiệm 4 phương án',
        2 => 'PHẦN II · Đúng / Sai (4 mệnh đề a, b, c, d)',
        _ => 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      };

  static String bandLabelVi(int band) => switch (band.clamp(1, 4)) {
        1 => 'Bậc 1/4 · Khởi động chuẩn',
        2 => 'Bậc 2/4 · Thông hiểu',
        3 => 'Bậc 3/4 · Vận dụng',
        _ => 'Bậc 4/4 · Vận dụng cao',
      };

  /// Hiển thị phân phối chương trình thực tế theo tháng năm học (`T135`).
  static String currentCurriculumBannerVi(String? gradeBand, {int? month}) {
    final int m = month ?? DateTime.now().month;
    final String grade = SoloTrainingQuestionBank.normalizeGradeBand(gradeBand);
    if (grade == 'Lớp 12') {
      if (m == 11 || m == 12 || m == 1) {
        return 'Tháng $m · Trọng tâm trên lớp: Vectơ không gian, Tọa độ Oxyz & Mẫu số liệu ghép nhóm (Ôn bài cũ tự động nâng lên Vận dụng)';
      }
      if (m >= 2 && m <= 4) {
        return 'Tháng $m · Trọng tâm HK2: Nguyên hàm - Tích phân, Mặt phẳng - Đường thẳng - Mặt cầu Oxyz & Xác suất Bayes';
      }
      if (m >= 5 && m <= 8) {
        return 'Tháng $m · Tổng ôn nước rút Tốt nghiệp THPT đủ 3 Phần (Phần I · Phần II Đúng/Sai · Phần III Trả lời ngắn)';
      }
      return 'Tháng $m · Trọng tâm đầu HK1: Ứng dụng đạo hàm khảo sát hàm số & Vectơ trong không gian';
    }
    if (grade == 'Lớp 11') {
      if (m == 11 || m == 12 || m == 1) {
        return 'Tháng $m · Trọng tâm trên lớp: Giới hạn - Hàm số liên tục & Quan hệ song song trong không gian';
      }
      return 'Tháng $m · Trọng tâm Lớp 11: Mũ - Lôgarit, Đạo hàm & Quan hệ vuông góc trong không gian';
    }
    if (m == 11 || m == 12 || m == 1) {
      return 'Tháng $m · Trọng tâm trên lớp: Hệ thức lượng tam giác, Vectơ & Tích vô hướng';
    }
    return 'Tháng $m · Trọng tâm Lớp 10: Hàm số bậc hai, Tọa độ Oxy & Đại số tổ hợp';
  }

  /// Tính bậc độ khó tăng dần theo ngày rèn luyện (số câu đã giải, độ chính xác % và chuỗi sáng).
  static ({int band, String labelVi}) computeProgressiveBand({
    required int totalPracticed,
    required int accuracyPercent,
    int streakDays = 0,
  }) {
    int band;
    if (totalPracticed < 3 && streakDays < 3) {
      band = 1;
    } else if ((totalPracticed >= 18 || streakDays >= 10) &&
        accuracyPercent >= 80) {
      band = 4;
    } else if ((totalPracticed >= 9 || streakDays >= 5) &&
        accuracyPercent >= 68) {
      band = 3;
    } else if (totalPracticed >= 3 || streakDays >= 2) {
      band = 2;
    } else {
      band = 1;
    }
    if (totalPracticed >= 4 && accuracyPercent < 45 && band > 2) {
      band = 2;
    }
    return (band: band, labelVi: bandLabelVi(band));
  }

  static String normalizeSubjectCode(String raw) {
    final String u = raw.trim().toUpperCase();
    if (u == 'MATH' || u == 'TOAN') return 'TOAN';
    if (u == 'PHYSICS' || u == 'VAT_LY' || u == 'VAT_LI') return 'VAT_LY';
    if (u == 'CHEMISTRY' || u == 'HOA_HOC') return 'HOA_HOC';
    if (u == 'ENGLISH' || u == 'TIENG_ANH') return 'TIENG_ANH';
    if (u == 'BIOLOGY' || u == 'SINH_HOC') return 'SINH_HOC';
    if (u == 'LITERATURE' || u == 'NGU_VAN') return 'NGU_VAN';
    return 'TOAN';
  }

  static String normalizeNumericInput(String raw) {
    String cleaned = raw.trim().toLowerCase();
    cleaned = cleaned.replaceAll(' ', '').replaceAll(',', '.');
    for (final String prefix in <String>['x=', 'y=', 't=', 'p=', 's=', 'm=']) {
      if (cleaned.startsWith(prefix)) {
        cleaned = cleaned.substring(prefix.length);
      }
    }
    if (cleaned.endsWith('.0')) {
      cleaned = cleaned.substring(0, cleaned.length - 2);
    }
    return cleaned;
  }

  static const List<DiagnosticQuestion> catalog = <DiagnosticQuestion>[
    // ==================== LỚP 12 — TOÁN (ĐỀ CHUẨN 3 PHẦN THÁNG 12: OXYZ & MẪU GHÉP NHÓM) ====================
    DiagnosticQuestion(
      id: 'diag_toan12_oxyz_hop_p1',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_vecto_khong_gian_oxyz',
      topicTitleVi: 'Vectơ trong không gian & Tọa độ đỉnh hình hộp Oxyz',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt:
          'Trong không gian Oxyz, cho hình hộp ABCD.A\'B\'C\'D\' biết A(1; 0; 1), B(2; 1; 2), D(1; -1; 1) và A\'(3; 2; 0). Tọa độ đỉnh C\' của hình hộp là:',
      options: <String>['(4; 2; 1)', '(6; 2; 3)', '(5; 2; 2)', '(2; 0; 1)'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Áp dụng quy tắc hình hộp AC\' = AB + AD + AA\' ⇒ C\' = B + D + A\' - 2A = (4; 2; 1).',
        'Lỗi quên trừ 2 lần tọa độ gốc A: bạn đã lấy B + D + A\' = (6; 2; 3) mà quên trừ 2A khi đổi từ đẳng thức vectơ sang tọa độ điểm!',
        'Lỗi nhầm sang quy tắc hình bình hành phẳng: bạn mới trừ 1 lần điểm A (B + D + A\' - A) thay vì trừ 2A cho 3 vectơ chung gốc A.',
        'Lỗi dừng giữa chừng ở mặt đáy: (2; 0; 1) là tọa độ đỉnh C = B + D - A ở mặt đáy ABCD, bạn quên cộng tiếp vectơ cạnh bên AA\'!',
      ],
      stepByStepFixVi:
          'Bước 1: Áp dụng quy tắc hình hộp xuất phát từ đỉnh A: vectơ AC\' = vectơ AB + vectơ AD + vectơ AA\'.\n'
          'Bước 2: Chuyển sang tọa độ điểm: C\' - A = (B - A) + (D - A) + (A\' - A) ⇒ C\' = B + D + A\' - 2A.\n'
          'Bước 3: Thay tọa độ: x = 2 + 1 + 3 - 2(1) = 4; y = 1 + (-1) + 2 - 0 = 2; z = 2 + 1 + 0 - 2(1) = 1 ⇒ C\'(4; 2; 1).',
      keyFormulaVi: 'Hình hộp ABCD.A\'B\'C\'D\': C\' = B + D + A\' - 2A (nhớ hệ số -2A!).',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_oxyz_uav_p2',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_vecto_khong_gian_oxyz',
      topicTitleVi: 'Tọa độ vectơ vận tốc & Hình chiếu không gian Oxyz',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai (4 mệnh đề a, b, c, d)',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt:
          'Trong không gian Oxyz (đơn vị trên mỗi trục là mét, mặt phẳng (Oxy) trùng mặt đất), thiết bị bay UAV xuất phát từ vị trí M(2; 1; 3) và chuyển động thẳng đều với vectơ vận tốc v = (1; 2; -1) (m/s). Xét tính Đúng / Sai của 4 mệnh đề sau:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi: 'Sau t = 2 giây kể từ lúc ở M, UAV bay tới vị trí N(4; 5; 1).',
          isTrue: true,
          explanationVi: 'a) Đúng: r(2) = M + 2v = (2 + 2; 1 + 4; 3 - 2) = (4; 5; 1).',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi: 'Tốc độ chuyển động của UAV bằng 4 m/s.',
          isTrue: false,
          explanationVi:
              'b) Sai: Tốc độ là độ dài vectơ vận tốc |v| = √(1² + 2² + (-1)²) = √6 ≈ 2,45 m/s (bẫy cộng trị tuyệt đối |1|+|2|+|-1| = 4!).',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi: 'Tại thời điểm t = 3 giây, UAV hạ cánh chạm mặt đất (Oxy).',
          isTrue: true,
          explanationVi: 'c) Đúng: Cao độ z(t) = 3 - t = 0 ⇔ t = 3 giây.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi: 'Khoảng cách từ M(2; 1; 3) đến trục cao độ Oz bằng 3 m.',
          isTrue: false,
          explanationVi:
              'd) Sai: Hình chiếu của M lên trục Oz là H(0; 0; 3) ⇒ d(M, Oz) = MH = √(2² + 1²) = √5 m (3 m là khoảng cách tới mặt phẳng (Oxy)!).',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Lập tọa độ theo thời gian r(t) = (2 + t; 1 + 2t; 3 - t) ⇒ kiểm tra ngay a) Đúng và c) Đúng.\n'
          'Bước 2: Tính tốc độ bằng chuẩn Euclid |v| = √(vx² + vy² + vz²) = √6 ≠ 4 ⇒ b) Sai.\n'
          'Bước 3: Chiếu M(2; 1; 3) lên trục Oz phải giữ nguyên z = 3, cho x = y = 0 được H(0; 0; 3) ⇒ MH = √5 ⇒ d) Sai.',
      keyFormulaVi: 'd(M, Oz) = √(xM² + yM²); còn d(M, (Oxy)) = |zM| — tuyệt đối không nhầm!',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_oxyz_cuctri_p3',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_cuc_tri_vecto_oxyz',
      topicTitleVi: 'Cực trị Vectơ tâm tỉ cự trong không gian Oxyz',
      examPart: 3,
      examPartLabelVi: 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      questionFormat: 'short_answer',
      difficultyBand: 4,
      difficultyLabelVi: 'Bậc 4/4 · Vận dụng cao',
      prompt:
          'Trong không gian Oxyz, cho hai điểm A(1; 2; 3) và B(4; -1; 6). Gọi M(a; b; 0) là điểm thuộc mặt phẳng (Oxy) sao cho độ dài vectơ |MA + 2MB| đạt giá trị nhỏ nhất. Tính giá trị của biểu thức T = a + b + |MA + 2MB|_min.',
      shortAnswerCanonical: '18',
      acceptedAnswers: <String>['18', '18,0', '18.0'],
      shortAnswerUnitHintVi: 'Điền số nguyên hoặc số thập phân (chấp nhận cả dấu phẩy "," và dấu chấm ".").',
      numericTrapsVi: <String, String>{
        '8': 'Lỗi bỏ quên hệ số tổng tâm tỉ cự k = 1 + 2 = 3: bạn đã lấy MI_min = 5 thay vì |MA + 2MB|_min = 3 × MI_min = 15 (nên tính ra 3 + 0 + 5 = 8 thay vì 18)!',
        '15': 'Bạn mới tính đúng |MA + 2MB|_min = 15 nhưng quên cộng hoành độ a = 3 và tung độ b = 0 của điểm M(3; 0; 0) vào biểu thức T!',
        '3': 'Bạn mới tìm được a + b = 3 của điểm hình chiếu M(3; 0; 0), chưa cộng giá trị nhỏ nhất |MA + 2MB|_min = 15!',
      },
      stepByStepFixVi:
          'Bước 1: Gọi điểm tâm tỉ cự I thỏa vectơ IA + 2·vectơ IB = 0 ⇒ I = (A + 2B)/3 = ((1+8)/3; (2-2)/3; (3+12)/3) = (3; 0; 5).\n'
          'Bước 2: Thu gọn |MA + 2MB| = |3·MI| = 3·MI. Vì M ∈ (Oxy) nên MI nhỏ nhất khi M là hình chiếu vuông góc của I lên (Oxy) ⇒ M(3; 0; 0) (a = 3, b = 0) và MI_min = |zI| = 5.\n'
          'Bước 3: Suy ra |MA + 2MB|_min = 3 × 5 = 15 ⇒ T = 3 + 0 + 15 = 18.',
      keyFormulaVi: 'Tâm tỉ cự: k₁·MA + k₂·MB = (k₁ + k₂)·MI với I = (k₁A + k₂B)/(k₁ + k₂).',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_tiem_can_review_b3',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_tiem_can_nang_cao',
      topicTitleVi: 'Ôn tập Vận dụng: Bẫy triệt tiêu căn thức khi đếm Tiệm cận',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án (Ôn bài cũ nâng cao)',
      questionFormat: 'mcq',
      isReviewTopic: true,
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Ôn tập nâng độ khó)',
      prompt:
          '[Ôn tập Chuyên đề cũ · Vận dụng] Tổng số đường tiệm cận đứng và tiệm cận ngang của đồ thị hàm số y = [√(x² + 9) - 3] / (x² - 4x) là:',
      options: <String>['2', '3', '1', '4'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Có 1 TCN y = 0 và chỉ có 1 TCĐ x = 4 (nghiệm x = 0 bị triệt tiêu dạng 0/0 sau khi nhân liên hợp) ⇒ tổng cộng 2 đường.',
        'Lỗi sập bẫy đếm cả nghiệm mẫu x = 0: tại x = 0 tử số cũng bằng √9 - 3 = 0; nhân liên hợp rút gọn được x nên lim(x→0) y = 0 hữu hạn, x = 0 KHÔNG phải tiệm cận đứng!',
        'Lỗi bỏ sót tiệm cận ngang y = 0: khi x → ±∞ bậc tử là 1 nhỏ hơn bậc mẫu là 2 nên lim y = 0 ⇒ y = 0 là 1 tiệm cận ngang.',
        'Lỗi tưởng √(x² + 9) sinh ra 2 tiệm cận ngang ±1 khi x → ±∞ và đếm luôn cả 2 nghiệm mẫu.',
      ],
      stepByStepFixVi:
          'Bước 1: Xét x → ±∞: bậc tử (1) < bậc mẫu (2) ⇒ lim(x→±∞) y = 0 ⇒ có đúng 1 tiệm cận ngang y = 0.\n'
          'Bước 2: Nhân liên hợp tử số: y = x² / [x(x - 4)(√(x² + 9) + 3)] = x / [(x - 4)(√(x² + 9) + 3)] (với x ≠ 0).\n'
          'Bước 3: Khi x → 0 thì y → 0 (hữu hạn, loại x = 0); khi x → 4 thì y → ∞ (nhận x = 4). Tổng số tiệm cận là 1 + 1 = 2.',
      keyFormulaVi: 'Khi ôn Tiệm cận nâng cao: nghiệm mẫu làm tử = 0 phải nhân liên hợp kiểm tra khử dạng 0/0!',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_mau_ghep_nhom_p3',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_mau_ghep_nhom',
      topicTitleVi: 'Khoảng tứ phân vị ΔQ của mẫu số liệu ghép nhóm',
      examPart: 3,
      examPartLabelVi: 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      questionFormat: 'short_answer',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt:
          'Thời gian tự học buổi tối (phút) của 20 học sinh được ghép thành 4 nhóm có độ dài bằng 20: [20; 40): 5 em, [40; 60): 8 em, [60; 80): 5 em, [80; 100): 2 em. Tính khoảng tứ phân vị ΔQ = Q₃ - Q₁ của mẫu số liệu ghép nhóm này.',
      shortAnswerCanonical: '28',
      acceptedAnswers: <String>['28', '28,0', '28.0'],
      shortAnswerUnitHintVi: 'Điền giá trị số của ΔQ = Q₃ - Q₁.',
      numericTrapsVi: <String, String>{
        '40': 'Lỗi lấy đầu mút khoảng (60 và 20 hoặc 80 và 40) trừ nhau mà chưa áp dụng công thức nội suy tứ phân vị mẫu ghép nhóm!',
        '68': 'Đó là giá trị Q₃ = 68, bạn quên trừ Q₁ = 40 để ra khoảng tứ phân vị ΔQ = Q₃ - Q₁ = 28!',
      },
      stepByStepFixVi:
          'Bước 1: Cỡ mẫu n = 20 ⇒ n/4 = 5 (rơi đúng ranh giới nhóm 1 và nhóm 2) ⇒ Q₁ = 40.\n'
          'Bước 2: 3n/4 = 15; tần số tích lũy hai nhóm đầu là 5 + 8 = 13 < 15 nên Q₃ thuộc nhóm [60; 80) (tần số 5): Q₃ = 60 + [(15 - 13)/5] × 20 = 68.\n'
          'Bước 3: Khoảng tứ phân vị ΔQ = Q₃ - Q₁ = 68 - 40 = 28.',
      keyFormulaVi: 'Qk = u_m + [(k·n/4 - C) / n_m] · (u_{m+1} - u_m); ΔQ = Q₃ - Q₁.',
    ),

    // ==================== LỚP 12 — VẬT LÍ (ĐỀ CHUẨN 3 PHẦN) ====================
    DiagnosticQuestion(
      id: 'diag_ly12_tu_thong_p1',
      subjectCode: 'VAT_LY',
      subjectLabelVi: 'Vật lí',
      gradeBand: 'Lớp 12',
      topicId: 'ly12_cam_ung_dien_tu',
      topicTitleVi: 'Cảm ứng điện từ Faraday & Bẫy góc hợp với mặt phẳng khung',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt:
          'Cuộn dây phẳng N = 100 vòng, diện tích mỗi vòng S = 20 cm² đặt trong từ trường đều có vectơ B hợp với MẶT PHẲNG khung góc 30°. Cho B giảm đều từ 0,4 T về 0 trong Δt = 0,05 s. Độ lớn suất điện động cảm ứng trong cuộn dây là:',
      options: <String>['0,8 V', '1,39 V', '8000 V', '1,6 V'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: S = 20×10⁻⁴ m², α = 90° - 30° = 60° ⇒ |ec| = 100 × 0,4 × 2×10⁻³ × cos60° / 0,05 = 0,8 V.',
        'Lỗi sập bẫy góc 30°: bạn đã thay thẳng cos30° thay vì góc hợp với pháp tuyến α = 90° - 30° = 60°!',
        'Lỗi quên đổi đơn vị cm² sang m²: 1 cm² = 10⁻⁴ m² (bạn giữ nguyên S = 20 làm kết quả vọt gấp 10.000 lần!).',
        'Lỗi bỏ quên thừa số cos60° = 0,5 trong biểu thức độ biến thiên từ thông.',
      ],
      stepByStepFixVi:
          'Bước 1: Đổi diện tích S = 20 cm² = 2×10⁻³ m² và tìm góc với pháp tuyến α = 90° - 30° = 60°.\n'
          'Bước 2: Tính |ΔΦ| = N · |ΔB| · S · cos60° = 100 × 0,4 × 2×10⁻³ × 0,5 = 0,04 Wb.\n'
          'Bước 3: Áp dụng Faraday |ec| = |ΔΦ| / Δt = 0,04 / 0,05 = 0,8 V.',
      keyFormulaVi: 'Đề cho góc β hợp với MẶT PHẲNG khung ⇒ góc pháp tuyến α = 90° - β; 1 cm² = 10⁻⁴ m².',
    ),
    DiagnosticQuestion(
      id: 'diag_ly12_luc_tu_p2',
      subjectCode: 'VAT_LY',
      subjectLabelVi: 'Vật lí',
      gradeBand: 'Lớp 12',
      topicId: 'ly12_tu_truong',
      topicTitleVi: 'Lực từ tác dụng lên đoạn dây dẫn mang dòng điện',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai (4 mệnh đề a, b, c, d)',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt:
          'Đoạn dây dẫn thẳng dài L = 50 cm mang dòng điện I = 4 A đặt trong từ trường đều B = 0,2 T, hợp với các đường sức từ một góc α = 30°. Xét tính Đúng / Sai của 4 mệnh đề:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi: 'Đổi sang đơn vị chuẩn SI, chiều dài đoạn dây là L = 0,5 m.',
          isTrue: true,
          explanationVi: 'a) Đúng: 50 cm = 0,5 m.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi: 'Độ lớn lực từ tác dụng lên đoạn dây là F = 0,2 N.',
          isTrue: true,
          explanationVi: 'b) Đúng: F = B·I·L·sin30° = 0,2 × 4 × 0,5 × 0,5 = 0,2 N.',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi: 'Khi xoay dây song song với các đường sức từ (α = 0°), lực từ đạt cực đại 0,4 N.',
          isTrue: false,
          explanationVi: 'c) Sai: Khi α = 0° thì sin0° = 0 ⇒ lực từ F = 0 N (cực đại khi dây vuông góc đường sức α = 90°!).',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi: 'Phương của lực từ luôn nằm trong mặt phẳng chứa đoạn dây và vectơ cảm ứng từ B.',
          isTrue: false,
          explanationVi: 'd) Sai: Theo quy tắc bàn tay trái, lực từ F vuông góc với mặt phẳng chứa dòng điện và vectơ B!',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Áp dụng F = B·I·L·sinα = 0,2 × 4 × 0,5 × sin30° = 0,2 N (a, b Đúng).\n'
          'Bước 2: Xét α = 0° ⇒ sin0° = 0 ⇒ F = 0 (c Sai).\n'
          'Bước 3: Vectơ F vuông góc với cả dây dẫn và vectơ B (d Sai).',
      keyFormulaVi: 'Lực từ F = B·I·L·sinα vuông góc mặt phẳng (I, B); dây song song từ trường thì F = 0.',
    ),
    DiagnosticQuestion(
      id: 'diag_ly12_khi_kelvin_p3',
      subjectCode: 'VAT_LY',
      subjectLabelVi: 'Vật lí',
      gradeBand: 'Lớp 12',
      topicId: 'ly12_khi_ly_tuong',
      topicTitleVi: 'Phương trình trạng thái Khí lý tưởng (Ôn tập Vận dụng)',
      examPart: 3,
      examPartLabelVi: 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      questionFormat: 'short_answer',
      isReviewTopic: true,
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Ôn tập nâng độ khó)',
      prompt:
          'Một khối khí lý tưởng trong bình kín dung tích không đổi ở nhiệt độ 27°C có áp suất 1,8 atm. Khi đun nóng khối khí tới 177°C thì áp suất trong bình bằng bao nhiêu atm?',
      shortAnswerCanonical: '2,7',
      acceptedAnswers: <String>['2,7', '2.7', '2,70', '2.70'],
      shortAnswerUnitHintVi: 'Điền đáp số theo đơn vị atm (VD: 2,7).',
      numericTrapsVi: <String, String>{
        '11.8': 'Lỗi kinh điển quên đổi °C sang Kelvin: bạn đã lấy 1,8 × (177/27) = 11,8 atm thay vì đổi T₁ = 300 K và T₂ = 450 K!',
        '11,8': 'Lỗi kinh điển quên đổi °C sang Kelvin: bạn đã lấy 1,8 × (177/27) = 11,8 atm thay vì đổi T₁ = 300 K và T₂ = 450 K!',
        '1.2': 'Lỗi nghịch đảo tỉ số nhiệt độ: đẳng tích thì p tỉ lệ THUẬN với T, không phải tỉ lệ nghịch!',
      },
      stepByStepFixVi:
          'Bước 1: Đổi nhiệt độ sang Kelvin: T₁ = 27 + 273 = 300 K; T₂ = 177 + 273 = 450 K.\n'
          'Bước 2: Bình kín dung tích không đổi (đẳng tích): p₂ / p₁ = T₂ / T₁.\n'
          'Bước 3: p₂ = 1,8 × (450 / 300) = 1,8 × 1,5 = 2,7 atm.',
      keyFormulaVi: 'Mọi bài Khí lý tưởng: luôn đổi T(K) = t(°C) + 273 trước tiên!',
    ),

    // ==================== LỚP 12 — HÓA HỌC (ĐỀ CHUẨN 3 PHẦN) ====================
    DiagnosticQuestion(
      id: 'diag_hoa12_tinh_bot_p1',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 12',
      topicId: 'hoa12_carbohydrate_polymer',
      topicTitleVi: 'Thủy phân - Lên men Tinh bột có hiệu suất hai giai đoạn',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Lên men 324 gam tinh bột thành ancol etylic (C₂H₅OH) với hiệu suất toàn quá trình đạt 75%. Khối lượng C₂H₅OH thu được là:',
      options: <String>['138 gam', '184 gam', '69 gam', '245,3 gam'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: n(mắt xích C₆H₁₀O₅) = 324/162 = 2 mol ⇒ n(C₂H₅OH) = 2 × 2 × 0,75 = 3 mol ⇒ m = 3 × 46 = 138 gam.',
        'Lỗi quên nhân hiệu suất 75%: 184 gam là khối lượng lý thuyết khi H = 100%.',
        'Lỗi quên hệ số cân bằng 2 ancol: 1 mắt xích C₆H₁₀O₅ tạo ra 2 phân tử C₂H₅OH + 2 CO₂, bạn chỉ nhân tỉ lệ 1:1!',
        'Lỗi chia cho hiệu suất thay vì nhân: tính lượng sản phẩm thu được (thuận chiều) phải NHÂN H%!',
      ],
      stepByStepFixVi:
          'Bước 1: Tính số mol mắt xích tinh bột n(C₆H₁₀O₅) = 324 / 162 = 2 mol.\n'
          'Bước 2: Theo sơ đồ (C₆H₁₀O₅)n → n C₆H₁₂O₆ → 2n C₂H₅OH và H = 75%: n(ancol) = 2 × 2 × 0,75 = 3 mol.\n'
          'Bước 3: m(C₂H₅OH) = 3 × 46 = 138 gam.',
      keyFormulaVi: '1 mắt xích C₆H₁₀O₅ (M = 162) → 2 C₂H₅OH (M = 46); tính sản phẩm nhớ nhân H%.',
    ),
    DiagnosticQuestion(
      id: 'diag_hoa12_este_phenol_p2',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 12',
      topicId: 'hoa12_ester_phenol',
      topicTitleVi: 'Bẫy tỉ lệ mol 1:2 của Este của Phenol với NaOH',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai (4 mệnh đề a, b, c, d)',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Cho 0,1 mol phenyl axetat (CH₃COOC₆H₅, M = 136) tác dụng hoàn toàn với dung dịch chứa 0,25 mol NaOH đun nóng, cô cạn dung dịch sau phản ứng. Xét 4 mệnh đề:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi: 'Phenyl axetat phản ứng với NaOH theo tỉ lệ mol tối đa 1 : 2 tạo hai muối và nước.',
          isTrue: true,
          explanationVi: 'a) Đúng: CH₃COOC₆H₅ + 2NaOH → CH₃COONa + C₆H₅ONa + H₂O.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi: 'Phản ứng sinh ra ancol benzylic C₆H₅CH₂OH.',
          isTrue: false,
          explanationVi: 'b) Sai: Đây là este của phenol (gốc -C₆H₅ gắn trực tiếp vào O), không sinh ra ancol!',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi: 'Số mol NaOH còn dư sau phản ứng là 0,05 mol.',
          isTrue: true,
          explanationVi: 'c) Đúng: n(NaOH phản ứng) = 2 × 0,1 = 0,20 mol ⇒ n(NaOH dư) = 0,25 - 0,20 = 0,05 mol.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi: 'Khối lượng chất rắn khan thu được sau khi cô cạn là 19,8 gam.',
          isTrue: false,
          explanationVi:
              'd) Sai: m(rắn khan) gồm hai muối (0,1×82 + 0,1×116 = 19,8 g) CỘNG thêm 0,05 mol NaOH dư (2,0 g) = 21,8 gam!',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Viết phương trình CH₃COOC₆H₅ + 2NaOH → CH₃COONa + C₆H₅ONa + H₂O (a Đúng, b Sai).\n'
          'Bước 2: Tính NaOH dư = 0,25 - 0,20 = 0,05 mol (c Đúng).\n'
          'Bước 3: Bảo toàn khối lượng m(rắn) = m(este) + m(NaOH ban đầu) - m(H₂O) = 13,6 + 10,0 - 1,8 = 21,8 gam (d Sai).',
      keyFormulaVi: 'Cô cạn dung dịch kiềm dư: m(rắn khan) = m(các muối) + m(kiềm còn dư)!',
    ),
    DiagnosticQuestion(
      id: 'diag_hoa12_xa_phong_p3',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 12',
      topicId: 'hoa12_lipid_xa_phong',
      topicTitleVi: 'Xà phòng hóa Triolein sản xuất xà phòng',
      examPart: 3,
      examPartLabelVi: 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      questionFormat: 'short_answer',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Xà phòng hóa hoàn toàn 88,4 gam triolein ((C₁₇H₃₃COO)₃C₃H₅, M = 884) bằng dung dịch NaOH vừa đủ. Tính khối lượng muối natri oleat (C₁₇H₃₃COONa, M = 304) thu được (theo đơn vị gam).',
      shortAnswerCanonical: '91,2',
      acceptedAnswers: <String>['91,2', '91.2'],
      shortAnswerUnitHintVi: 'Điền khối lượng muối theo đơn vị gam (VD: 91,2).',
      numericTrapsVi: <String, String>{
        '30,4': 'Lỗi quên hệ số 3 gốc axit béo trong chất béo: 1 mol triolein tạo ra 3 mol muối C₁₇H₃₃COONa!',
        '30.4': 'Lỗi quên hệ số 3 gốc axit béo trong chất béo: 1 mol triolein tạo ra 3 mol muối C₁₇H₃₃COONa!',
      },
      stepByStepFixVi:
          'Bước 1: n(triolein) = 88,4 / 884 = 0,1 mol.\n'
          'Bước 2: 1 phân tử chất béo thủy phân tạo 3 phân tử muối ⇒ n(muối) = 3 × 0,1 = 0,3 mol.\n'
          'Bước 3: m(C₁₇H₃₃COONa) = 0,3 × 304 = 91,2 gam.',
      keyFormulaVi: '(RCOO)₃C₃H₅ + 3NaOH → 3RCOONa + C₃H₅(OH)₃.',
    ),

    // ==================== LỚP 12 — TIẾNG ANH / SINH HỌC / NGỮ VĂN ====================
    DiagnosticQuestion(
      id: 'diag_anh12_participle_p1',
      subjectCode: 'TIENG_ANH',
      subjectLabelVi: 'Tiếng Anh',
      gradeBand: 'Lớp 12',
      topicId: 'anh12_perfect_participle',
      topicTitleVi: 'Phân từ hoàn thành (Having + V3/ed) & Đảo ngữ',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Choose the best option: ____ all the safety instructions carefully, the students started the chemistry experiment.',
      options: <String>[
        'Having read',
        'Having been read',
        'To have read',
        'Read',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Chủ ngữ "the students" chủ động đọc xong hướng dẫn TRƯỚC khi bắt đầu thí nghiệm ⇒ rút gọn bằng "Having + V3/ed" (Having read).',
        'Lỗi nhầm sang bị động: "Having been read" mang nghĩa các học sinh "bị đọc" — sai chủ ngữ đồng quy chiếu!',
        'Lỗi dùng To-infinitive chỉ mục đích thay vì hành động đã hoàn tất trước hành động chính.',
        'Lỗi dùng quá khứ phân từ "Read" mang nghĩa bị động ("được đọc"), không khớp chủ ngữ "the students".',
      ],
      stepByStepFixVi:
          'Bước 1: Xác định chủ ngữ vế chính là "the students" (chủ động thực hiện hành động "read").\n'
          'Bước 2: Hành động đọc xảy ra TRƯỚC hành động "started" ⇒ nhấn mạnh tính hoàn tất bằng Perfect Participle.\n'
          'Bước 3: Chọn cấu trúc chủ động "Having + V3/ed" → "Having read".',
      keyFormulaVi: 'Đồng chủ ngữ + hoàn tất trước chủ động: Having + V3/ed, S + V2/ed.',
    ),
    DiagnosticQuestion(
      id: 'diag_sinh12_mach_bo_sung_p1',
      subjectCode: 'SINH_HOC',
      subjectLabelVi: 'Sinh học',
      gradeBand: 'Lớp 12',
      topicId: 'sinh12_phien_ma_dich_ma',
      topicTitleVi: 'Bẫy Mạch bổ sung (5\'→3\') vs Mạch gốc (3\'→5\') khi Phiên mã',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Một đoạn MẠCH BỔ SUNG (không làm khuôn phiên mã) của gen cấu trúc có trình tự 5\' - A T G X G T - 3\'. Phân tử mARN tổng hợp từ gen này có trình tự là:',
      options: <String>[
        '5\' - A U G X G U - 3\'',
        '5\' - U A X G X A - 3\'',
        '3\' - A U G X G U - 5\'',
        '5\' - A T G X G T - 3\'',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Đề cho MẠCH BỔ SUNG 5\'→3\' ⇒ mARN 5\'→3\' có trình tự giống hệt mạch bổ sung, chỉ thay T bằng U!',
        'Lỗi đọc lướt sập bẫy đề bài: bạn tưởng đề cho mạch gốc 3\'→5\' nên đem bắt cặp bổ sung một lần nữa thành U A X G X A!',
        'Lỗi ghi ngược chiều phân tử mARN thành 3\'→5\'.',
        'Lỗi quên thay bazơ Timin (T) thành Uraxin (U) trên phân tử ARN.',
      ],
      stepByStepFixVi:
          'Bước 1: Đọc kỹ đề cho MẠCH BỔ SUNG 5\' - A T G X G T - 3\' ⇒ suy ra mạch gốc là 3\' - T A X G X A - 5\'.\n'
          'Bước 2: Phiên mã từ mạch gốc 3\'→5\' tạo mARN: 5\' - A U G X G U - 3\'.\n'
          'Bước 3: Mẹo kiểm tra nhanh: mARN (5\'→3\') giống hệt mạch bổ sung (5\'→3\') khi thay T → U.',
      keyFormulaVi: 'Đề cho Mạch bổ sung 5\'→3\': chỉ cần thay T → U là ra ngay mARN 5\'→3\'!',
    ),
    DiagnosticQuestion(
      id: 'diag_van12_doc_hieu_01',
      subjectCode: 'NGU_VAN',
      subjectLabelVi: 'Ngữ văn',
      gradeBand: 'Lớp 12',
      topicId: 'van12_bien_phap_tu_tu',
      topicTitleVi: 'Đọc hiểu văn bản: Phân biệt chiều sâu Ẩn dụ & Hoán dụ',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 2,
      difficultyLabelVi: 'Bậc 2/4 · Thông hiểu',
      prompt:
          'Trong câu thơ "Áo chàm đưa buổi phân li / Cầm tay nhau biết nói gì hôm nay", hình ảnh "Áo chàm" sử dụng biện pháp tu từ nào?',
      options: <String>['Hoán dụ', 'Ẩn dụ', 'Nhân hóa', 'So sánh'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: lấy dấu hiệu trang phục quen thuộc ("Áo chàm") để gọi đồng bào Việt Bắc (quan hệ gần gũi đi liền nhau → Hoán dụ).',
        'Lỗi nhầm sang Ẩn dụ: Ẩn dụ dựa trên nét TƯƠNG ĐỒNG ngầm so sánh, còn trang phục gắn liền với người mặc là quan hệ GẦN GŨI → phải là Hoán dụ!',
        'Lỗi nhầm Nhân hóa: "cầm tay" là hành động của con người được gọi tên qua hoán dụ "Áo chàm", không phải gán tính người cho đồ vật vô tri.',
        'Lỗi nhầm So sánh: trong câu hoàn toàn không có vế đối chiếu tương đồng trực tiếp.',
      ],
      stepByStepFixVi:
          'Bước 1: Xác định "Áo chàm" chỉ ai → chỉ người dân Việt Bắc.\n'
          'Bước 2: Xét mối quan hệ giữa "Áo chàm" và "người dân Việt Bắc": trang phục đi liền với con người (quan hệ gần gũi).\n'
          'Bước 3: Quan hệ gần gũi ⇒ kết luận là Hoán dụ (còn quan hệ tương đồng mới là Ẩn dụ).',
      keyFormulaVi: 'Tương đồng (giống nhau) → Ẩn dụ; Gần gũi (bộ phận, trang phục) → Hoán dụ.',
    ),

    // ==================== LỚP 11 (ĐỀ CHUẨN 3 PHẦN THÁNG 12: GIỚI HẠN & QUAN HỆ SONG SONG) ====================
    DiagnosticQuestion(
      id: 'diag_toan11_gioi_han_p1',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 11',
      topicId: 'toan11_gioi_han_ham_so',
      topicTitleVi: 'Giới hạn hàm số dạng vô định 0/0 chứa căn thức',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt: 'Giá trị của giới hạn L = lim(x→1) [√(x + 3) - 2] / (x - 1) bằng:',
      options: <String>['1/4', '1/2', '0', '+∞'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Nhân liên hợp được (x - 1) / [(x - 1)(√(x + 3) + 2)] = 1 / (√4 + 2) = 1/4.',
        'Lỗi quên cộng số hạng thứ hai ở mẫu liên hợp: bạn chỉ lấy 1 / √(1 + 3) = 1/2 mà quên cộng 2 ở (√(x + 3) + 2)!',
        'Lỗi kết luận tử bằng 0 nên giới hạn bằng 0 mà quên mẫu số x - 1 cũng tiến về 0 (dạng vô định 0/0)!',
        'Lỗi thấy mẫu tiến về 0 vội kết luận +∞ mà chưa rút gọn nhân tử chung (x - 1).',
      ],
      stepByStepFixVi:
          'Bước 1: Thay x = 1 thấy tử = 0, mẫu = 0 (dạng vô định 0/0).\n'
          'Bước 2: Nhân cả tử và mẫu với biểu thức liên hợp (√(x + 3) + 2): tử trở thành (x + 3) - 4 = x - 1.\n'
          'Bước 3: Rút gọn (x - 1), thay x = 1 vào 1 / (√(1 + 3) + 2) = 1/4.',
      keyFormulaVi: 'Dạng 0/0 chứa √A - B: nhân liên hợp (√A + B) để khử nhân tử gây 0.',
    ),
    DiagnosticQuestion(
      id: 'diag_toan11_csc_p2',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 11',
      topicId: 'toan11_day_so_csc',
      topicTitleVi: 'Cấp số cộng & Tổng n số hạng đầu (Ôn tập Vận dụng)',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai (4 mệnh đề a, b, c, d)',
      questionFormat: 'true_false_4',
      isReviewTopic: true,
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Ôn tập nâng độ khó)',
      prompt:
          'Cho cấp số cộng (uₙ) thỏa mãn u₂ + u₅ = 14 và u₃ = 5. Xét tính Đúng / Sai của 4 mệnh đề sau:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi: 'Công sai của cấp số cộng là d = 4.',
          isTrue: true,
          explanationVi: 'a) Đúng: u₃ = u₁ + 2d = 5 và 2u₁ + 5d = 14 ⇒ d = 14 - 10 = 4, u₁ = -3.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi: 'Số hạng đầu tiên của cấp số cộng là u₁ = 3.',
          isTrue: false,
          explanationVi: 'b) Sai: u₁ = 5 - 2d = 5 - 8 = -3 (bẫy đổi dấu khi chuyển vế!).',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi: 'Số 77 là số hạng thứ 21 của cấp số cộng đã cho.',
          isTrue: true,
          explanationVi: 'c) Đúng: u₂₁ = -3 + 20 × 4 = 77.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi: 'Tổng 10 số hạng đầu tiên S₁₀ bằng 160.',
          isTrue: false,
          explanationVi: 'd) Sai: S₁₀ = 10 × [2×(-3) + 9×4] / 2 = 5 × 30 = 150 (160 là do nhầm n - 1 = 9 thành 10!).',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Đưa hệ về u₁ và d: {u₁ + 2d = 5; 2u₁ + 5d = 14} ⇒ u₁ = -3, d = 4 (a Đúng, b Sai).\n'
          'Bước 2: Giải -3 + (n - 1)·4 = 77 ⇒ n - 1 = 20 ⇒ n = 21 (c Đúng).\n'
          'Bước 3: S₁₀ = 10·[2u₁ + 9d]/2 = 150 (d Sai).',
      keyFormulaVi: 'uₙ = u₁ + (n - 1)d; Sₙ = n·[2u₁ + (n - 1)d] / 2.',
    ),
    DiagnosticQuestion(
      id: 'diag_toan11_song_song_p3',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 11',
      topicId: 'toan11_quan_he_song_song',
      topicTitleVi: 'Thiết diện song song & Định lí Thales trong hình chóp',
      examPart: 3,
      examPartLabelVi: 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      questionFormat: 'short_answer',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt:
          'Cho hình chóp S.ABCD có đáy ABCD là hình bình hành diện tích bằng 36. Gọi M là điểm trên cạnh SA sao cho SM = (2/3)SA. Mặt phẳng (α) qua M và song song với mặt đáy (ABCD) cắt hình chóp theo một thiết diện có diện tích bằng bao nhiêu?',
      shortAnswerCanonical: '16',
      acceptedAnswers: <String>['16', '16,0', '16.0'],
      shortAnswerUnitHintVi: 'Điền diện tích thiết diện.',
      numericTrapsVi: <String, String>{
        '24': 'Lỗi nhân tỉ số đồng dạng k = 2/3 thay vì BÌNH PHƯƠNG tỉ số đồng dạng k² = (2/3)² = 4/9 cho diện tích!',
      },
      stepByStepFixVi:
          'Bước 1: Mặt phẳng (α) // (ABCD) cắt các mặt bên theo thiết diện đồng dạng với đáy ABCD theo tỉ số k = SM/SA = 2/3.\n'
          'Bước 2: Tỉ số diện tích hai hình đồng dạng bằng BÌNH PHƯƠNG tỉ số đồng dạng: S(thiết diện) / S(ABCD) = k² = (2/3)² = 4/9.\n'
          'Bước 3: S(thiết diện) = 36 × (4/9) = 16.',
      keyFormulaVi: 'Thiết diện song song đáy theo tỉ số k = SM/SA ⇒ S_thiết_diện = k² · S_đáy!',
    ),

    // ==================== LỚP 10 (ĐỀ CHUẨN 3 PHẦN THÁNG 12: HỆ THỨC LƯỢNG & VECTƠ) ====================
    DiagnosticQuestion(
      id: 'diag_toan10_vecto_hop_luc_p1',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 10',
      topicId: 'toan10_tich_vo_huong_vecto',
      topicTitleVi: 'Tổng hai vectơ lực & Tích vô hướng (Trọng tâm Tháng 12)',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Trọng tâm Tháng 12)',
      prompt:
          'Hai lực F₁, F₂ cùng tác dụng vào vật tại điểm O có độ lớn |F₁| = 30 N, |F₂| = 50 N và góc giữa hai vectơ lực bằng 120°. Độ lớn hợp lực |F₁ + F₂| bằng:',
      options: <String>['10√19 N', '70 N', '80 N', '20 N'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: |F₁ + F₂|² = 30² + 50² + 2·30·50·cos120° = 900 + 2500 - 1500 = 1900 ⇒ |F₁ + F₂| = 10√19 N.',
        'Lỗi nhầm dấu định lí Côsin tam giác: trong bình phương tổng hai vectơ chung gốc O là dấu CỘNG (+2·F₁·F₂·cos120° = -1500), bạn dùng dấu TRỪ nên biến thành +1500 = 4900 ⇒ 70 N!',
        'Lỗi cộng đại số trực tiếp 30 + 50 = 80 N (chỉ đúng khi hai lực cùng hướng 0°).',
        'Lỗi trừ đại số |50 - 30| = 20 N (chỉ đúng khi hai lực ngược hướng 180°).',
      ],
      stepByStepFixVi:
          'Bước 1: Bình phương vô hướng tổng hai vectơ: |F₁ + F₂|² = F₁² + F₂² + 2·|F₁|·|F₂|·cos(F₁, F₂).\n'
          'Bước 2: Thay cos120° = -1/2: |F₁ + F₂|² = 900 + 2500 + 2·30·50·(-1/2) = 1900.\n'
          'Bước 3: Khai căn |F₁ + F₂| = √1900 = 10√19 N.',
      keyFormulaVi: '|a + b|² = |a|² + |b|² + 2|a||b|cos(a, b) (chú ý dấu + khác định lí cosin cạnh đối!).',
    ),
    DiagnosticQuestion(
      id: 'diag_toan10_oxy_p2',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 10',
      topicId: 'toan10_toa_do_vecto',
      topicTitleVi: 'Tọa độ vectơ, Trọng tâm & Góc giữa hai vectơ trên Oxy',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai (4 mệnh đề a, b, c, d)',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Trong mặt phẳng Oxy, cho ba điểm A(1; 2), B(4; -1) và C(1; -4). Xét tính Đúng / Sai của 4 mệnh đề:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi: 'Vectơ AB có tọa độ là (3; -3).',
          isTrue: true,
          explanationVi: 'a) Đúng: AB = (4 - 1; -1 - 2) = (3; -3).',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi: 'Tam giác ABC vuông tại đỉnh B.',
          isTrue: true,
          explanationVi: 'b) Đúng: BA = (-3; 3), BC = (-3; -3) ⇒ BA · BC = (-3)(-3) + 3(-3) = 0 ⇒ BA ⊥ BC.',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi: 'Trọng tâm G của tam giác ABC có tọa độ là (3; -1,5).',
          isTrue: false,
          explanationVi: 'c) Sai: Trọng tâm chia cho 3 (không phải chia 2!): G = ((1+4+1)/3; (2-1-4)/3) = (2; -1).',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi: 'Diện tích tam giác ABC bằng 18.',
          isTrue: false,
          explanationVi: 'd) Sai: BA = √18, BC = √18 ⇒ S = ½ · BA · BC = ½ × 18 = 9 (quên nhân ½!).',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Tính AB = (3; -3), BC = (-3; -3) ⇒ tích vô hướng = 0 nên vuông tại B (a, b Đúng).\n'
          'Bước 2: Trọng tâm G = (A + B + C)/3 = (2; -1) (c Sai).\n'
          'Bước 3: Diện tích tam giác vuông S = ½ · BA · BC = ½ · √18 · √18 = 9 (d Sai).',
      keyFormulaVi: 'Trọng tâm G = (A + B + C)/3; diện tích tam giác vuông S = ½·cạnh_góc_vuông_1·cạnh_góc_vuông_2.',
    ),
    DiagnosticQuestion(
      id: 'diag_toan10_cosin_p3',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 10',
      topicId: 'toan10_he_thuc_luong',
      topicTitleVi: 'Ứng dụng Định lí Côsin đo khoảng cách thực tế',
      examPart: 3,
      examPartLabelVi: 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      questionFormat: 'short_answer',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Để đo khoảng cách giữa hai trạm B và C bị ngăn bởi một hồ nước, người ta chọn điểm A trên bờ sao cho AB = 50 m, AC = 80 m và góc BAC = 60°. Khoảng cách BC bằng bao nhiêu mét?',
      shortAnswerCanonical: '70',
      acceptedAnswers: <String>['70', '70,0', '70.0'],
      shortAnswerUnitHintVi: 'Điền độ dài BC theo đơn vị mét.',
      numericTrapsVi: <String, String>{
        '4900': 'Đó là BC² = 4900, bạn quên khai căn bậc hai √4900 = 70 m!',
      },
      stepByStepFixVi:
          'Bước 1: Áp dụng định lí Côsin trong tam giác ABC: BC² = AB² + AC² - 2·AB·AC·cos60°.\n'
          'Bước 2: Thay số BC² = 50² + 80² - 2·50·80·0,5 = 2500 + 6400 - 4000 = 4900.\n'
          'Bước 3: Khai căn BC = √4900 = 70 m.',
      keyFormulaVi: 'Định lí Côsin trong tam giác: a² = b² + c² - 2bc·cosA.',
    ),
  ];

  /// Rút danh sách câu hỏi đúng khối lớp (`Lớp 10 / 11 / 12`) và môn học.
  /// Khi `limit == 3` và không ở chế độ ôn lỗi riêng, ưu tiên xếp chuẩn **PHẦN I → PHẦN II → PHẦN III**!
  static List<DiagnosticQuestion> questionsFor({
    required String gradeBand,
    String? subjectCode,
    List<String> prioritizeQuestionIds = const <String>[],
    int limit = 3,
  }) {
    final String normalizedGrade =
        SoloTrainingQuestionBank.normalizeGradeBand(gradeBand);
    final String? cleanSubj = (subjectCode == null ||
            subjectCode.trim().isEmpty ||
            subjectCode.trim().toUpperCase() == 'AUTO')
        ? null
        : normalizeSubjectCode(subjectCode);

    final List<DiagnosticQuestion> result = <DiagnosticQuestion>[];
    if (prioritizeQuestionIds.isNotEmpty) {
      for (final String qid in prioritizeQuestionIds) {
        for (final DiagnosticQuestion q in catalog) {
          if (q.id == qid &&
              !result.any((DiagnosticQuestion x) => x.id == q.id)) {
            result.add(q);
          }
        }
      }
      if (result.length >= limit) {
        return result.take(limit).toList(growable: false);
      }
    }

    List<DiagnosticQuestion> pool = catalog
        .where(
          (DiagnosticQuestion q) =>
              q.gradeBand == normalizedGrade &&
              (cleanSubj == null || q.subjectCode == cleanSubj),
        )
        .toList(growable: false);
    if (pool.isEmpty) {
      pool = catalog
          .where((DiagnosticQuestion q) => q.gradeBand == normalizedGrade)
          .toList(growable: false);
    }
    if (pool.isEmpty) {
      pool = catalog;
    }

    // Ưu tiên ghép đủ 3 Phần chuẩn THPT (Phần I -> Phần II -> Phần III) nếu đang mở đề mới
    if (prioritizeQuestionIds.isEmpty && limit >= 3) {
      for (final int part in const <int>[1, 2, 3]) {
        for (final DiagnosticQuestion q in pool) {
          if (q.examPart == part &&
              !result.any((DiagnosticQuestion x) => x.id == q.id)) {
            result.add(q);
            break;
          }
        }
      }
      // Nếu môn đang chọn mới có Phần I, bù thêm Phần II & Phần III cùng khối lớp để đề luôn đủ 3 Phần rõ chữ
      final List<DiagnosticQuestion> gradeFallback = catalog
          .where((DiagnosticQuestion q) => q.gradeBand == normalizedGrade)
          .toList(growable: false);
      for (final int part in const <int>[1, 2, 3]) {
        if (result.length >= limit) break;
        if (!result.any((DiagnosticQuestion x) => x.examPart == part)) {
          for (final DiagnosticQuestion q in gradeFallback) {
            if (q.examPart == part &&
                !result.any((DiagnosticQuestion x) => x.id == q.id)) {
              result.add(q);
              break;
            }
          }
        }
      }
      result.sort((DiagnosticQuestion a, DiagnosticQuestion b) =>
          a.examPart.compareTo(b.examPart));
    }

    for (final DiagnosticQuestion q in pool) {
      if (result.length >= limit) break;
      if (!result.any((DiagnosticQuestion x) => x.id == q.id)) {
        result.add(q);
      }
    }
    return result.take(limit).toList(growable: false);
  }

  static DiagnosticQuestion? byId(String questionId) {
    for (final DiagnosticQuestion q in catalog) {
      if (q.id == questionId) return q;
    }
    return null;
  }

  /// Chấm **PHẦN I — Trắc nghiệm 4 phương án** (`A, B, C, D`).
  static DiagnosticEvaluation evaluateChoice(
    DiagnosticQuestion question,
    int chosenIndex,
  ) {
    final int safeIdx = chosenIndex.clamp(0, question.options.length - 1);
    final bool ok = safeIdx == question.correctIndex;
    return DiagnosticEvaluation(
      isCorrect: ok,
      chosenOptionText: question.options[safeIdx],
      correctOptionText: question.correctOptionText,
      misconceptionVi: question.optionMisconceptionsVi[safeIdx],
      stepByStepFixVi: question.stepByStepFixVi,
      keyFormulaVi: question.keyFormulaVi,
      scorePoints: ok ? 0.25 : 0.0,
      scoreLabelVi: ok ? '0,25 / 0,25 điểm (Phần I)' : '0,00 / 0,25 điểm (Phần I)',
    );
  }

  /// Chấm **PHẦN II — Đúng / Sai 4 mệnh đề `a), b), c), d)`** theo đúng thang điểm Bộ GD&ĐT (`0,1 / 0,25 / 0,5 / 1,0đ`).
  static DiagnosticEvaluation evaluateTrueFalse4(
    DiagnosticQuestion question,
    List<bool> userChoices,
  ) {
    final List<DiagnosticStatement> stmts = question.statements;
    int matched = 0;
    final List<String> wrongReasons = <String>[];
    final List<String> chosenSummary = <String>[];

    for (int i = 0; i < stmts.length; i++) {
      final DiagnosticStatement s = stmts[i];
      final bool picked = i < userChoices.length ? userChoices[i] : false;
      chosenSummary.add('${s.key}) ${picked ? "Đúng" : "Sai"}');
      if (picked == s.isTrue) {
        matched += 1;
      } else {
        wrongReasons.add('• Mệnh đề ${s.explanationVi}');
      }
    }

    final double pts = switch (matched) {
      4 => 1.0,
      3 => 0.5,
      2 => 0.25,
      1 => 0.1,
      _ => 0.0,
    };
    final bool allRight = matched == stmts.length && stmts.isNotEmpty;
    final String ptsLabel =
        '${pts.toStringAsFixed(2).replaceAll(".", ",")} / 1,00 điểm (Đúng $matched/${stmts.length} mệnh đề)';
    final String misconception = allRight
        ? 'Xuất sắc! Bạn phân tích đúng cả 4/4 mệnh đề (đạt trọn 1,00 điểm chuẩn Bộ GD&ĐT).'
        : 'Bạn đúng $matched/4 mệnh đề ($ptsLabel). Các mệnh đề bị sập bẫy cần sửa:\n${wrongReasons.join("\n")}';

    return DiagnosticEvaluation(
      isCorrect: allRight,
      chosenOptionText: chosenSummary.join(' · '),
      correctOptionText: question.correctOptionText,
      misconceptionVi: misconception,
      stepByStepFixVi: question.stepByStepFixVi,
      keyFormulaVi: question.keyFormulaVi,
      scorePoints: pts,
      scoreLabelVi: ptsLabel,
      matchedStatementsCount: matched,
    );
  }

  /// Chấm **PHẦN III — Trắc nghiệm Trả lời ngắn** (chấp nhận dấu `,` và `.`, chẩn đoán bẫy số học).
  static DiagnosticEvaluation evaluateShortAnswer(
    DiagnosticQuestion question,
    String rawInput,
  ) {
    final String normUser = normalizeNumericInput(rawInput);
    final Set<String> normTargets = <String>{
      if (question.shortAnswerCanonical.isNotEmpty)
        normalizeNumericInput(question.shortAnswerCanonical),
      for (final String ans in question.acceptedAnswers)
        normalizeNumericInput(ans),
    }..removeWhere((String s) => s.isEmpty);

    bool ok = normUser.isNotEmpty && normTargets.contains(normUser);
    if (!ok && normUser.isNotEmpty) {
      final double? userVal = double.tryParse(normUser);
      if (userVal != null) {
        for (final String target in normTargets) {
          final double? targetVal = double.tryParse(target);
          if (targetVal != null && (userVal - targetVal).abs() <= 1e-3) {
            ok = true;
            break;
          }
        }
      }
    }

    String misconception;
    if (ok) {
      misconception =
          'Chính xác tuyệt đối! Đáp số ${question.shortAnswerCanonical} khớp chuẩn Phần III Trả lời ngắn.';
    } else if (question.numericTrapsVi.containsKey(rawInput.trim())) {
      misconception = question.numericTrapsVi[rawInput.trim()]!;
    } else if (question.numericTrapsVi.containsKey(normUser)) {
      misconception = question.numericTrapsVi[normUser]!;
    } else {
      final ({String misconceptionVi, String stepByStepFixVi}) diag =
          diagnoseFreeForm(
        subjectCode: question.subjectCode,
        prompt: question.prompt,
        studentAnswer: rawInput.trim(),
        hintVi: question.stepByStepFixVi,
      );
      misconception =
          '${diag.misconceptionVi} (Đáp số đúng chuẩn Phần III: ${question.shortAnswerCanonical}).';
    }

    return DiagnosticEvaluation(
      isCorrect: ok,
      chosenOptionText: rawInput.trim(),
      correctOptionText: question.shortAnswerCanonical,
      misconceptionVi: misconception,
      stepByStepFixVi: question.stepByStepFixVi,
      keyFormulaVi: question.keyFormulaVi,
      scorePoints: ok ? 0.5 : 0.0,
      scoreLabelVi: ok ? '0,50 / 0,50 điểm (Phần III)' : '0,00 / 0,50 điểm (Phần III)',
    );
  }

  /// Phân tích lỗi sai thông minh cho cả câu tự điền ở Báo thức Sáng & Phần III.
  static ({String misconceptionVi, String stepByStepFixVi}) diagnoseFreeForm({
    required String subjectCode,
    required String prompt,
    required String studentAnswer,
    String? hintVi,
  }) {
    final String lp = prompt.toLowerCase();
    final String subj = normalizeSubjectCode(subjectCode);
    if (lp.contains('°c') ||
        lp.contains('đẳng tích') ||
        lp.contains('khí lý tưởng')) {
      return (
        misconceptionVi:
            'Khả năng cao bạn chưa đổi nhiệt độ Celsius sang Kelvin (T = t + 273) trước khi lập tỉ số áp suất/thể tích.',
        stepByStepFixVi:
            hintVi ?? 'Đổi T(K) = t(°C) + 273 rồi thay vào p₁V₁/T₁ = p₂V₂/T₂.',
      );
    }
    if (lp.contains('tiệm cận')) {
      return (
        misconceptionVi:
            'Kiểm tra xem nghiệm mẫu số có làm tử số bằng 0 (cần nhân liên hợp khử dạng 0/0) hay nhầm giữa TCN và TCĐ không.',
        stepByStepFixVi:
            hintVi ??
                'Nhân liên hợp khử dạng 0/0 trước khi đếm TCĐ và xét lim(x→±∞) cho TCN.',
      );
    }
    if (lp.contains('oxyz') ||
        lp.contains('khoảng cách') ||
        lp.contains('độ dài') ||
        lp.contains('ma + 2mb')) {
      return (
        misconceptionVi:
            'Kiểm tra hệ số tâm tỉ cự k = k₁ + k₂, căn bậc hai tổng bình phương 3 tọa độ (√(Δx² + Δy² + Δz²)) và dấu tọa độ.',
        stepByStepFixVi: hintVi ??
            'Xác định tâm tỉ cự / hình chiếu vuông góc rồi nhân đủ hệ số độ dài vectơ.',
      );
    }
    if (lp.contains('tứ phân vị') || lp.contains('ghép nhóm')) {
      return (
        misconceptionVi:
            'Kiểm tra lại tần số tích lũy C của nhóm đứng trước nhóm chứa Q₁, Q₃ và độ dài khoảng ghép nhóm.',
        stepByStepFixVi:
            hintVi ?? 'Dùng Qk = u_m + [(k·n/4 - C)/n_m]·h rồi tính ΔQ = Q₃ - Q₁.',
      );
    }
    if (subj == 'TIENG_ANH') {
      return (
        misconceptionVi:
            'Đáp án "$studentAnswer" chưa khớp cấu trúc rút gọn phân từ hoặc đảo ngữ của mệnh đề chính.',
        stepByStepFixVi: hintVi ??
            'Kiểm tra quan hệ chủ động/bị động với chủ ngữ vế chính và thứ tự thời gian.',
      );
    }
    if (subj == 'HOA_HOC') {
      return (
        misconceptionVi:
            'Kiểm tra lại hệ số cân bằng (tỉ lệ 1:2 với este của phenol hoặc 1:3 với chất béo) và hiệu suất H%.',
        stepByStepFixVi: hintVi ??
            'Viết sơ đồ phản ứng, tính số mol theo hệ số chuẩn rồi nhân phân tử khối M.',
      );
    }
    return (
      misconceptionVi:
          'Kết quả "$studentAnswer" lệch ở bước biến đổi trung gian hoặc quên kiểm tra điều kiện/đơn vị chuẩn.',
      stepByStepFixVi: hintVi ??
          'Viết lại công thức gốc ra nháp, kiểm tra đơn vị chuẩn và tính lại từng bước một.',
    );
  }
}
