import '../game/solo_training_question_bank.dart';
import '../models/subject_catalog.dart';

/// Kết quả tuyển đề theo đúng môn học & đúng lớp THPT (`T100`).
class CafeSubjectQuizSelection {
  const CafeSubjectQuizSelection({
    required this.normalizedSubjectCode,
    required this.subjectNameVi,
    required this.requestedGradeLabel,
    required this.allExactGradeMatch,
    required this.questions,
  });

  final String normalizedSubjectCode;
  final String subjectNameVi;
  final String requestedGradeLabel;
  final bool allExactGradeMatch;
  final List<SoloApprovedQuestion> questions;
}

/// Kết quả chấm điểm một lượt Khế ước 3 luồng.
class CafeMiniQuizScore {
  const CafeMiniQuizScore({
    required this.correctCount,
    required this.totalCount,
    required this.percent,
    required this.passed60,
    required this.canCarryTeammate80,
  });

  final int correctCount;
  final int totalCount;
  final int percent;
  final bool passed60;
  final bool canCarryTeammate80;
}

/// Dịch vụ lấy đề ngắn đúng **môn học + trình độ lớp THPT (10/11/12)** cho Quán Cafe & StudySpace.
///
/// Kế thừa toàn bộ ngân hàng đã duyệt trong `SoloTrainingQuestionBank` và bổ sung bộ câu
/// chuẩn GDPT 2018 cho các cặp môn/lớp còn mỏng để mọi môn cốt lõi ở Lớp 10–12 đều có đề chuẩn.
class CafeSubjectQuizService {
  const CafeSubjectQuizService._();

  static String normalizeGradeLevel(String? rawGrade) {
    final String clean = (rawGrade ?? '').trim();
    if (clean.contains('12')) return 'Lớp 12';
    if (clean.contains('11')) return 'Lớp 11';
    return 'Lớp 10';
  }

  /// Chấm phần trăm và kiểm tra 2 ngưỡng quan trọng: `>= 60%` qua ải và `>= 80%` gánh bạn.
  static CafeMiniQuizScore evaluateScore({
    required int correctCount,
    required int totalCount,
  }) {
    final int safeTotal = totalCount <= 0 ? 1 : totalCount;
    final int safeCorrect = correctCount.clamp(0, safeTotal);
    final int pct = ((safeCorrect * 100) / safeTotal).round();
    return CafeMiniQuizScore(
      correctCount: safeCorrect,
      totalCount: safeTotal,
      percent: pct,
      passed60: pct >= 60,
      canCarryTeammate80: pct >= 80,
    );
  }

  /// Chọn bộ `count` câu hỏi (mặc định 3 câu cho Chốt sổ, 1 câu cho Cầu cứu 5p/Gánh bạn)
  /// khớp đúng `subjectCode` và ưu tiên khớp đúng `gradeLevel` 100%.
  static CafeSubjectQuizSelection selectQuestions({
    required String subjectCode,
    String? gradeLevel,
    int count = 3,
    int seed = 0,
    String? excludeQuestionId,
  }) {
    final String normSubject = SubjectCatalog.normalizeCode(subjectCode);
    final String targetGrade = normalizeGradeLevel(gradeLevel);
    final String subjectName = SubjectCatalog.nameFor(normSubject);

    final List<SoloApprovedQuestion> combined = _poolForSubject(normSubject);
    final List<SoloApprovedQuestion> exactGrade = _deterministicShuffle(
      combined
          .where((SoloApprovedQuestion q) => q.gradeBand.trim() == targetGrade)
          .toList(),
      seed,
    );
    final List<SoloApprovedQuestion> otherGrades = _deterministicShuffle(
      combined
          .where((SoloApprovedQuestion q) => q.gradeBand.trim() != targetGrade)
          .toList(),
      seed + 17,
    );

    final List<SoloApprovedQuestion> ordered = <SoloApprovedQuestion>[
      ...exactGrade,
      ...otherGrades,
    ];
    if (excludeQuestionId != null && ordered.length > 1) {
      ordered.removeWhere((SoloApprovedQuestion q) => q.id == excludeQuestionId);
    }

    final int takeCount = count.clamp(1, ordered.isEmpty ? 1 : ordered.length);
    final List<SoloApprovedQuestion> picked =
        ordered.take(takeCount).toList(growable: false);
    final bool exactAll = picked.isNotEmpty &&
        picked.every((SoloApprovedQuestion q) => q.gradeBand.trim() == targetGrade);

    return CafeSubjectQuizSelection(
      normalizedSubjectCode: normSubject,
      subjectNameVi: subjectName,
      requestedGradeLabel: targetGrade,
      allExactGradeMatch: exactAll,
      questions: picked,
    );
  }

  static List<SoloApprovedQuestion> _poolForSubject(String normSubject) {
    final List<SoloApprovedQuestion> base =
        SoloTrainingQuestionBank.questionsForSubject(normSubject);
    final List<SoloApprovedQuestion> extra = _supplementaryGdpt2018
        .where((SoloApprovedQuestion q) => q.subjectCode == normSubject)
        .toList(growable: false);

    final Set<String> seenIds = <String>{};
    final List<SoloApprovedQuestion> merged = <SoloApprovedQuestion>[];
    for (final SoloApprovedQuestion q in <SoloApprovedQuestion>[
      ...base,
      ...extra,
    ]) {
      if (seenIds.add(q.id)) {
        merged.add(q);
      }
    }
    return merged;
  }

  static List<SoloApprovedQuestion> _deterministicShuffle(
    List<SoloApprovedQuestion> input,
    int seed,
  ) {
    final List<SoloApprovedQuestion> out = List<SoloApprovedQuestion>.from(input);
    if (out.length <= 1) return out;
    int state = (seed ^ 0x5F3759DF) & 0x7FFFFFFF;
    for (int i = out.length - 1; i > 0; i--) {
      state = ((state * 1103515245) + 12345) & 0x7FFFFFFF;
      final int j = state % (i + 1);
      final SoloApprovedQuestion tmp = out[i];
      out[i] = out[j];
      out[j] = tmp;
    }
    return out;
  }

  static const List<SoloApprovedQuestion> _supplementaryGdpt2018 =
      <SoloApprovedQuestion>[
    // --- TOÁN Lớp 10 (GDPT 2018: Hàm bậc hai, Vectơ, Tổ hợp) ---
    SoloApprovedQuestion(
      id: 't130-math10-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Tìm hoành độ đỉnh x_I của parabol y = x^2 - 6x + 5.',
      reasoningPromptVi: 'Áp dụng công thức x_I = -b / (2a).',
      acceptedAnswers: <String>['3', 'x=3', 'x = 3'],
      reasoningKeywords: <String>['-b/2a', '6/2', '3'],
      oneStepHintVi: 'Với a = 1, b = -6 thì x_I = -(-6) / (2 * 1).',
      gradingRubricStepsVi: <String>['x_I = -(-6) / (2 * 1) = 3'],
      explanationAfterRevealVi: 'Hoành độ đỉnh parabol là x_I = -b/(2a) = 3.',
    ),
    SoloApprovedQuestion(
      id: 't130-math10-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Trong mặt phẳng Oxy, cho hai vectơ u = (2; 3) và v = (4; -1). Tính tích vô hướng u · v.',
      reasoningPromptVi: 'Nhân hoành với hoành cộng tung với tung.',
      acceptedAnswers: <String>['5'],
      reasoningKeywords: <String>['2*4', '3*(-1)', '8-3', '5'],
      oneStepHintVi: 'u · v = 2 * 4 + 3 * (-1).',
      gradingRubricStepsVi: <String>['u · v = 2 * 4 + 3 * (-1) = 8 - 3 = 5'],
      explanationAfterRevealVi: 'Tích vô hướng u · v = x1*x2 + y1*y2 = 8 - 3 = 5.',
    ),
    SoloApprovedQuestion(
      id: 't130-math10-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Có bao nhiêu cách xếp 4 học sinh vào một bàn dài có 4 ghế (mỗi ghế 1 bạn)?',
      reasoningPromptVi: 'Tính số hoán vị P4 = 4!.',
      acceptedAnswers: <String>['24'],
      reasoningKeywords: <String>['4!', '4*3*2*1', '24', 'hoan vi'],
      oneStepHintVi: 'Số hoán vị của 4 phần tử là 4! = 4 * 3 * 2 * 1.',
      gradingRubricStepsVi: <String>['P4 = 4! = 24 cách xếp'],
      explanationAfterRevealVi: 'Số cách xếp 4 bạn vào 4 ghế phân biệt là 4! = 24.',
    ),
    // --- TOÁN Lớp 11 (bổ sung cho đủ >= 3 câu) ---
    SoloApprovedQuestion(
      id: 't100-math11-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Tính giới hạn lim(x -> 2) của biểu thức (x^2 - 4) / (x - 2).',
      reasoningPromptVi: 'Rút gọn nhân tử (x - 2) trước khi thay x = 2.',
      acceptedAnswers: <String>['4'],
      reasoningKeywords: <String>['x+2', 'rut gon', '2+2'],
      oneStepHintVi: 'Phân tích tử số x^2 - 4 = (x - 2)(x + 2).',
      gradingRubricStepsVi: <String>['(x^2-4)/(x-2) = x+2 -> lim = 4'],
      explanationAfterRevealVi: 'Khử dạng 0/0 bằng hằng đẳng thức hiệu hai bình phương.',
    ),
    SoloApprovedQuestion(
      id: 't100-math11-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Cấp số cộng có u1 = 3 và công sai d = 4. Tìm số hạng u5.',
      reasoningPromptVi: 'Áp dụng công thức un = u1 + (n - 1)d.',
      acceptedAnswers: <String>['19'],
      reasoningKeywords: <String>['u1', '4d', '3+16'],
      oneStepHintVi: 'u5 = u1 + 4d = 3 + 4*4.',
      gradingRubricStepsVi: <String>['u5 = 3 + 4 * 4 = 19'],
      explanationAfterRevealVi: 'Số hạng thứ 5 của cấp số cộng bằng u1 + 4d = 19.',
    ),
    // --- NGỮ VĂN Lớp 10, 11, 12 ---
    SoloApprovedQuestion(
      id: 't100-lit10-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Sử thi Đăm Săn thuộc kho tàng sử thi của dân tộc nào?',
      reasoningPromptVi: 'Nhắc lại nguồn gốc sử thi anh hùng Tây Nguyên.',
      acceptedAnswers: <String>['Ê-đê', 'E-de', 'Ê đê'],
      reasoningKeywords: <String>['tay nguyen', 'anh hung'],
      oneStepHintVi: 'Gắn liền với buôn làng Tây Nguyên.',
      gradingRubricStepsVi: <String>['Đăm Săn là sử thi anh hùng của dân tộc Ê-đê.'],
      explanationAfterRevealVi: 'Sử thi Đăm Săn phản ánh khát vọng anh hùng của người Ê-đê.',
    ),
    SoloApprovedQuestion(
      id: 't100-lit10-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Tác giả bài thơ "Cảnh ngày hè" (Bảo kính cảnh giới - bài 43) là ai?',
      reasoningPromptVi: 'Nêu tên tác giả tập Quốc âm thi tập.',
      acceptedAnswers: <String>['Nguyễn Trãi', 'Nguyen Trai'],
      reasoningKeywords: <String>['quoc am', 'uc trai'],
      oneStepHintVi: 'Danh nhân văn hóa tác giả Quốc âm thi tập.',
      gradingRubricStepsVi: <String>['Nguyễn Trãi sáng tác Cảnh ngày hè.'],
      explanationAfterRevealVi: 'Bài thơ trích Quốc âm thi tập của Nguyễn Trãi.',
    ),
    SoloApprovedQuestion(
      id: 't100-lit10-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Bình Ngô đại cáo được Nguyễn Trãi viết theo thể văn nghị luận cổ nào?',
      reasoningPromptVi: 'Gọi đúng tên thể văn chính luận có kết cấu 4 phần.',
      acceptedAnswers: <String>['Cáo', 'Cao'],
      reasoningKeywords: <String>['the cao', 'nghi luan'],
      oneStepHintVi: 'Ngay trong nhan đề tác phẩm đã nêu tên thể loại.',
      gradingRubricStepsVi: <String>['Thể Cáo dùng để công bố chiến thắng, quốc sự.'],
      explanationAfterRevealVi: 'Bình Ngô đại cáo viết theo thể Cáo biền ngẫu.',
    ),
    SoloApprovedQuestion(
      id: 't100-lit11-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Nhân vật Huấn Cao trong "Chữ người tử tù" của Nguyễn Tuân đại diện cho cái gì?',
      reasoningPromptVi: 'Tài hoa nghệ sĩ gắn với thiên lương trong sáng.',
      acceptedAnswers: <String>['Cái đẹp và khí phách', 'Thiên lương và tài hoa'],
      reasoningKeywords: <String>['thien luong', 'cai dep', 'khi phach'],
      oneStepHintVi: 'Cái đẹp nghệ thuật thư pháp song hành khí phách hiên ngang.',
      gradingRubricStepsVi: <String>['Huấn Cao tiêu biểu cho cái đẹp, tài hoa và thiên lương.'],
      explanationAfterRevealVi: 'Nguyễn Tuân tôn vinh vẻ đẹp tài hoa đi cùng thiên lương.',
    ),
    SoloApprovedQuestion(
      id: 't100-lit11-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Ai là tác giả truyện ngắn "Chí Phèo" (Văn học hiện thực phê phán)?',
      reasoningPromptVi: 'Nêu tên nhà văn hiện thực 1930–1945.',
      acceptedAnswers: <String>['Nam Cao'],
      reasoningKeywords: <String>['hien thuc', 'lang vu dai'],
      oneStepHintVi: 'Tác giả truyện làng Vũ Đại ngày ấy.',
      gradingRubricStepsVi: <String>['Nam Cao sáng tác kiệt tác Chí Phèo năm 1941.'],
      explanationAfterRevealVi: 'Nam Cao khắc họa bi kịch bị cự tuyệt quyền làm người.',
    ),
    SoloApprovedQuestion(
      id: 't100-lit12-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Hình tượng trung tâm trong bút ký "Ai đã đặt tên cho dòng sông?" là con sông nào?',
      reasoningPromptVi: 'Nêu tên dòng sông gắn với cố đô Huế.',
      acceptedAnswers: <String>['Sông Hương', 'Song Huong'],
      reasoningKeywords: <String>['hue', 'hoang phu ngoc tuong'],
      oneStepHintVi: 'Dòng sông chảy qua thành phố Huế.',
      gradingRubricStepsVi: <String>['Hoàng Phủ Ngọc Tường viết về vẻ đẹp Sông Hương.'],
      explanationAfterRevealVi: 'Sông Hương được miêu tả ở thượng nguồn, đồng bằng và giữa lòng Huế.',
    ),
    SoloApprovedQuestion(
      id: 't100-lit12-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Nhân vật người đàn bà hàng chài trong "Chiếc thuyền ngoài xa" thể hiện vẻ đẹp gì?',
      reasoningPromptVi: 'Tình mẫu tử sâu sắc và đức hi sinh thầm lặng.',
      acceptedAnswers: <String>['Tình mẫu tử vị tha', 'Đức hi sinh vì con'],
      reasoningKeywords: <String>['vi con', 'mau tu', 'nhan hau'],
      oneStepHintVi: 'Bà chấp nhận ở lại trên thuyền vì muốn các con được no ấm.',
      gradingRubricStepsVi: <String>['Người đàn bà hàng chài giàu tình thương con và sự thấu hiểu lẽ đời.'],
      explanationAfterRevealVi: 'Nguyễn Minh Châu nhìn cuộc đời đa chiều qua câu chuyện ở tòa án huyện.',
    ),
    // --- TIẾNG ANH Lớp 11, 12 ---
    SoloApprovedQuestion(
      id: 't100-eng11-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Chọn dạng đúng: "Having ___ her homework, Lan went to sleep early."',
      reasoningPromptVi: 'Cấu trúc phân từ hoàn thành Having + V3/Ved.',
      acceptedAnswers: <String>['finished'],
      reasoningKeywords: <String>['having', 'v3', 'hoan thanh'],
      oneStepHintVi: 'Sau Having là quá khứ phân từ (V3/Ved).',
      gradingRubricStepsVi: <String>['Having + finished diễn tả hành động xảy ra trước.'],
      explanationAfterRevealVi: 'Perfect participle: Having + past participle (finished).',
    ),
    SoloApprovedQuestion(
      id: 't100-eng12-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Hoàn thành câu điều kiện hỗn hợp: "If he had revised last night, he ___ confident now."',
      reasoningPromptVi: 'Kết quả hiện tại (now) dùng would + V-bare.',
      acceptedAnswers: <String>['would be'],
      reasoningKeywords: <String>['would', 'hien tai', 'now'],
      oneStepHintVi: 'Mệnh đề If loại 3 đi với mệnh đề chính loại 2 (có "now").',
      gradingRubricStepsVi: <String>['would be + tính từ confident ở hiện tại.'],
      explanationAfterRevealVi: 'Mixed conditional: Past unreal (had + V3) -> Present result (would + V).',
    ),
    SoloApprovedQuestion(
      id: 't100-eng12-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Đảo ngữ câu điều kiện loại 3: "___ I known earlier, I would have joined."',
      reasoningPromptVi: 'Bỏ If và đảo trợ động từ quá khứ hoàn thành ra đầu câu.',
      acceptedAnswers: <String>['Had'],
      reasoningKeywords: <String>['dao ngu', 'had'],
      oneStepHintVi: 'Đảo "Had" lên trước chủ ngữ I.',
      gradingRubricStepsVi: <String>['Had + S + V3 = If + S + had + V3.'],
      explanationAfterRevealVi: 'Inversion of conditional type 3: Had I known = If I had known.',
    ),
    // --- VẬT LÍ Lớp 10, 11, 12 ---
    SoloApprovedQuestion(
      id: 't130-phys10-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Một vật khối lượng m = 2 kg chịu lực hợp lực F = 10 N. Gia tốc a của vật bằng bao nhiêu m/s^2?',
      reasoningPromptVi: 'Áp dụng định luật II Newton a = F / m.',
      acceptedAnswers: <String>['5'],
      reasoningKeywords: <String>['10/2', 'f/m', '5'],
      oneStepHintVi: 'Theo định luật II Newton: a = F / m = 10 / 2.',
      gradingRubricStepsVi: <String>['a = F / m = 10 / 2 = 5 m/s^2.'],
      explanationAfterRevealVi: 'Gia tốc cùng hướng hợp lực và có độ lớn a = F/m = 5 m/s^2.',
    ),
    SoloApprovedQuestion(
      id: 't130-phys10-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Vật khối lượng m = 2 kg chuyển động với tốc độ v = 4 m/s thì có động năng bằng bao nhiêu Jun (J)?',
      reasoningPromptVi: 'Áp dụng công thức Wd = 0,5 * m * v^2.',
      acceptedAnswers: <String>['16'],
      reasoningKeywords: <String>['0,5*2*16', 'mv^2', '16'],
      oneStepHintVi: 'Wd = (1/2) * 2 * 4^2.',
      gradingRubricStepsVi: <String>['Wd = 0,5 * 2 * 4^2 = 16 J.'],
      explanationAfterRevealVi: 'Động năng Wd = 1/2 * m * v^2 = 16 J.',
    ),
    SoloApprovedQuestion(
      id: 't130-phys10-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Vật khối lượng m = 3 kg chuyển động thẳng với vận tốc v = 6 m/s có độ lớn động lượng p bằng bao nhiêu kg.m/s?',
      reasoningPromptVi: 'Áp dụng công thức p = m * v.',
      acceptedAnswers: <String>['18'],
      reasoningKeywords: <String>['3*6', 'mv', '18'],
      oneStepHintVi: 'Độ lớn động lượng p = m * v = 3 * 6.',
      gradingRubricStepsVi: <String>['p = m * v = 3 * 6 = 18 kg.m/s.'],
      explanationAfterRevealVi: 'Động lượng của vật có độ lớn p = mv = 18 kg.m/s.',
    ),
    SoloApprovedQuestion(
      id: 't100-phys11-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Chu kỳ dao động điều hòa T liên hệ với tần số góc omega theo công thức nào?',
      reasoningPromptVi: 'Viết công thức chuẩn của dao động điều hòa.',
      acceptedAnswers: <String>['2*pi/omega', '2π/ω'],
      reasoningKeywords: <String>['2pi', 'omega'],
      oneStepHintVi: 'Chia chu kỳ tròn 2*pi cho tốc độ góc omega.',
      gradingRubricStepsVi: <String>['T = 2*pi / omega.'],
      explanationAfterRevealVi: 'Chu kỳ T = 2π/ω (đơn vị giây).',
    ),
    SoloApprovedQuestion(
      id: 't100-phys11-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Sóng cơ truyền được trong môi trường rắn, lỏng, khí; có truyền được trong chân không không?',
      reasoningPromptVi: 'Sóng cơ cần dao động phần tử vật chất để lan truyền.',
      acceptedAnswers: <String>['Không', 'Khong'],
      reasoningKeywords: <String>['chan khong', 'vat chat'],
      oneStepHintVi: 'Chân không không có phần tử vật chất đàn hồi.',
      gradingRubricStepsVi: <String>['Sóng cơ không truyền qua chân không.'],
      explanationAfterRevealVi: 'Khác sóng điện từ, sóng cơ chỉ truyền trong môi trường đàn hồi.',
    ),
    SoloApprovedQuestion(
      id: 't100-phys12-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Theo thuyết lượng tử ánh sáng, năng lượng của một photon bước sóng lambda (hằng số h, tốc độ c) là?',
      reasoningPromptVi: 'Công thức Planck epsilon = h*f.',
      acceptedAnswers: <String>['hc/lambda', 'h*c/lambda'],
      reasoningKeywords: <String>['hc', 'lambda', 'f=c/lambda'],
      oneStepHintVi: 'Thay f = c / lambda vào epsilon = h*f.',
      gradingRubricStepsVi: <String>['epsilon = hc / lambda.'],
      explanationAfterRevealVi: 'Bước sóng càng ngắn thì năng lượng photon càng lớn.',
    ),
    SoloApprovedQuestion(
      id: 't100-phys12-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Quá trình chuyển từ thể lỏng sang thể hơi ở bề mặt chất lỏng (Nhiệt học 12) gọi là gì?',
      reasoningPromptVi: 'Nêu đúng thuật ngữ vật lí nhiệt.',
      acceptedAnswers: <String>['Sự bay hơi', 'Bay hơi'],
      reasoningKeywords: <String>['be mat', 'hoi'],
      oneStepHintVi: 'Xảy ra ở mọi nhiệt độ tại mặt thoáng.',
      gradingRubricStepsVi: <String>['Quá trình chuyển lỏng -> khí tại mặt thoáng là sự bay hơi.'],
      explanationAfterRevealVi: 'Sự bay hơi phụ thuộc nhiệt độ, gió và diện tích mặt thoáng.',
    ),
    // --- HÓA HỌC Lớp 10, 11, 12 ---
    SoloApprovedQuestion(
      id: 't100-chem10-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Số proton trong hạt nhân nguyên tử bằng đại lượng nào của nguyên tố đó (Ký hiệu Z)?',
      reasoningPromptVi: 'Liên hệ giữa Z, số p và số hiệu nguyên tử.',
      acceptedAnswers: <String>['Số hiệu nguyên tử', 'Số electron ở vỏ'],
      reasoningKeywords: <String>['z', 'electron', 'trung hoa'],
      oneStepHintVi: 'Nguyên tử trung hòa điện nên p = e = Z.',
      gradingRubricStepsVi: <String>['Số hiệu nguyên tử Z = số p = số e.'],
      explanationAfterRevealVi: 'Z là số hiệu nguyên tử quyết định vị trí trong bảng tuần hoàn.',
    ),
    SoloApprovedQuestion(
      id: 't100-chem10-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Trong phản ứng oxi hóa - khử, chất KHỬ là chất nhường hay nhận electron?',
      reasoningPromptVi: 'Nhớ quy tắc "Khử cho - O nhận".',
      acceptedAnswers: <String>['Nhường electron', 'Cho electron'],
      reasoningKeywords: <String>['khu cho', 'nhuong'],
      oneStepHintVi: 'Số oxi hóa của chất khử tăng sau phản ứng.',
      gradingRubricStepsVi: <String>['Chất khử nhường electron, số oxi hóa tăng.'],
      explanationAfterRevealVi: 'Khử cho (nhường e, tăng số oxi hóa); Oxi hóa nhận e.',
    ),
    SoloApprovedQuestion(
      id: 't100-chem10-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Dung dịch nào sau đây có pH < 7 ở 25 độ C: HCl hay NaOH?',
      reasoningPromptVi: 'So sánh môi trường axit (pH < 7) và bazơ (pH > 7).',
      acceptedAnswers: <String>['HCl'],
      reasoningKeywords: <String>['axit', 'ph < 7'],
      oneStepHintVi: 'HCl là axit mạnh.',
      gradingRubricStepsVi: <String>['HCl là axit nên pH < 7.'],
      explanationAfterRevealVi: 'Axit có pH < 7, trung tính pH = 7, kiềm pH > 7.',
    ),
    SoloApprovedQuestion(
      id: 't100-chem11-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Công thức phân tử tổng quát của ankan (hiđrocacbon no, mạch hở) là gì?',
      reasoningPromptVi: 'Số H bằng 2 lần số C cộng 2.',
      acceptedAnswers: <String>['CnH2n+2'],
      reasoningKeywords: <String>['n>=1', 'no mach ho'],
      oneStepHintVi: 'Ví dụ metan CH4, etan C2H6.',
      gradingRubricStepsVi: <String>['Ankan mạch hở: CnH2n+2 (n >= 1).'],
      explanationAfterRevealVi: 'Ankan chỉ chứa liên kết đơn C-C và C-H.',
    ),
    SoloApprovedQuestion(
      id: 't100-chem11-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Hiđrocacbon không no Etilen (C2H4) làm mất màu dung dịch nào ở điều kiện thường?',
      reasoningPromptVi: 'Phản ứng cộng vào liên kết đôi C=C.',
      acceptedAnswers: <String>['Dung dịch Br2', 'Nước brom'],
      reasoningKeywords: <String>['lien ket doi', 'cong br2'],
      oneStepHintVi: 'Dùng nước brom màu da cam để nhận biết anken.',
      gradingRubricStepsVi: <String>['CH2=CH2 + Br2 -> CH2Br-CH2Br làm nhạt màu nước brom.'],
      explanationAfterRevealVi: 'Liên kết pi kém bền trong C2H4 dễ tham gia phản ứng cộng Br2.',
    ),
    SoloApprovedQuestion(
      id: 't100-chem12-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Thủy phân hoàn toàn este CH3COOC2H5 trong NaOH đun nóng thu được muối và ancol nào?',
      reasoningPromptVi: 'Phản ứng xà phòng hóa tạo RCOONa + R\'OH.',
      acceptedAnswers: <String>['C2H5OH', 'Etanol'],
      reasoningKeywords: <String>['xa phong hoa', 'c2h5oh'],
      oneStepHintVi: 'Nhóm R\' là C2H5-.',
      gradingRubricStepsVi: <String>['CH3COOC2H5 + NaOH -> CH3COONa + C2H5OH.'],
      explanationAfterRevealVi: 'Ancol tạo thành là etanol (C2H5OH).',
    ),
    SoloApprovedQuestion(
      id: 't100-chem12-03',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Kim loại nào dẫn điện tốt nhất trong tất cả các kim loại ở điều kiện thường?',
      reasoningPromptVi: 'So sánh thứ tự dẫn điện Ag, Cu, Au, Al.',
      acceptedAnswers: <String>['Ag', 'Bạc'],
      reasoningKeywords: <String>['dan dien', 'ag > cu'],
      oneStepHintVi: 'Thứ tự: Bạc > Đồng > Vàng > Nhôm.',
      gradingRubricStepsVi: <String>['Bạc (Ag) dẫn điện tốt nhất trong dãy kim loại.'],
      explanationAfterRevealVi: 'Ag đứng đầu về độ dẫn điện và dẫn nhiệt.',
    ),
    // --- SINH HỌC Lớp 11, 12 ---
    SoloApprovedQuestion(
      id: 't100-bio11-01',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Bào quan nào là nơi diễn ra quá trình quang hợp ở thực vật?',
      reasoningPromptVi: 'Chứa sắc tố diệp lục hấp thụ ánh sáng.',
      acceptedAnswers: <String>['Lục lạp', 'Luc lap'],
      reasoningKeywords: <String>['diep luc', 'anh sang'],
      oneStepHintVi: 'Có màng kép và chứa tilacoit.',
      gradingRubricStepsVi: <String>['Quang hợp diễn ra tại lục lạp.'],
      explanationAfterRevealVi: 'Pha sáng trên màng tilacoit, pha tối trong chất nền stroma.',
    ),
    SoloApprovedQuestion(
      id: 't100-bio11-02',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'mindclock_gdpt_review',
      prompt: 'Ở người bình thường, tim có bao nhiêu ngăn (tâm nhĩ và tâm thất)?',
      reasoningPromptVi: 'Cộng số tâm nhĩ và tâm thất của lớp Thú.',
      acceptedAnswers: <String>['4', '4 ngăn'],
      reasoningKeywords: <String>['2 tam nhi', '2 tam that'],
      oneStepHintVi: '2 tâm nhĩ phía trên và 2 tâm thất phía dưới.',
      gradingRubricStepsVi: <String>['Tim người gồm 4 ngăn tách biệt máu giàu O2 và giàu CO2.'],
      explanationAfterRevealVi: 'Hệ tuần hoàn kép giúp cung cấp oxi hiệu quả.',
    ),
  ];
}
