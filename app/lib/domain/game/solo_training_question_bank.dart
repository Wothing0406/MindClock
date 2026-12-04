import '../models/study_ai_models.dart';
import '../services/answer_normalizer.dart';
import 'solo_combat_engine.dart';

/// Một câu hỏi thuộc bộ ngân hàng đã duyệt (cache cục bộ cho G1 Luyện đơn offline).
///
/// Đáp án (`acceptedAnswers`) và `gradingRubricStepsVi` KHÔNG hiển thị trước khi nộp.
class SoloApprovedQuestion {
  const SoloApprovedQuestion({
    required this.id,
    required this.revision,
    required this.rubricRevision,
    required this.subjectCode,
    required this.gradeBand,
    required this.curriculum,
    required this.approvedBy,
    required this.prompt,
    required this.reasoningPromptVi,
    required this.acceptedAnswers,
    required this.reasoningKeywords,
    required this.oneStepHintVi,
    required this.gradingRubricStepsVi,
    required this.explanationAfterRevealVi,
    this.isAiGenerated = false,
  });

  final String id;
  final int revision;
  final int rubricRevision;
  final String subjectCode;
  final String gradeBand;
  final String curriculum;
  final String approvedBy;
  final String prompt;
  final String reasoningPromptVi;
  final List<String> acceptedAnswers;
  final List<String> reasoningKeywords;
  final String oneStepHintVi;
  final List<String> gradingRubricStepsVi;
  final String explanationAfterRevealVi;
  final bool isAiGenerated;
}

/// Kết quả chấm bài 3 trạng thái trong Luyện đơn cục bộ (không chấm RP/XP online).
class SoloGradingFeedback {
  const SoloGradingFeedback({
    required this.status,
    required this.feedbackVi,
    this.oneStepHintVi,
    required this.canRetry,
    required this.canSwapQuestion,
    required this.canRevealRubric,
  });

  final SoloGradeStatus status;
  final String feedbackVi;
  final String? oneStepHintVi;
  final bool canRetry;
  final bool canSwapQuestion;
  final bool canRevealRubric;
}

/// Phương án thẻ bài nhanh 1 chạm cho Đấu trường (`T087`).
class SoloQuickChoice {
  const SoloQuickChoice({
    required this.label,
    required this.answerValue,
    required this.reasoningStep,
  });

  final String label;
  final String answerValue;
  final String reasoningStep;
}

/// Bộ câu hỏi đã duyệt cache sẵn trên máy cho G1 Luyện đơn (offline-safe).
///
/// Các môn chưa có bộ câu duyệt sẽ trả về danh sách rỗng để UI thông báo trung thực.
class SoloTrainingQuestionBank {
  const SoloTrainingQuestionBank._();

  /// Sinh 4 thẻ đáp án nhanh từ câu hỏi hiện tại (gồm 1 thẻ đúng + bước chuẩn và 3 thẻ nhiễu hợp lý).
  static List<SoloQuickChoice> quickChoicesFor(SoloApprovedQuestion q) {
    final String correctAns = q.acceptedAnswers.first;
    final String correctReason = q.gradingRubricStepsVi.isNotEmpty
        ? q.gradingRubricStepsVi.first
        : q.oneStepHintVi;

    final List<String> distractors = <String>[];
    final RegExpMatch? numMatch =
        RegExp(r'^(-?\d+(?:[.,]\d+)?)(.*)$').firstMatch(correctAns.trim());
    if (numMatch != null) {
      final double? parsed =
          double.tryParse((numMatch.group(1) ?? '').replaceAll(',', '.'));
      final String unit = (numMatch.group(2) ?? '').trim();
      final String suffix = unit.isEmpty ? '' : ' $unit';
      if (parsed != null) {
        final bool isInt = parsed == parsed.roundToDouble();
        for (final num d in const <num>[2, -1, 4, -3, 6]) {
          final double v = parsed + d;
          final String formatted =
              isInt ? '${v.round()}$suffix' : '${v.toStringAsFixed(1)}$suffix';
          if (!q.acceptedAnswers.any(
                (String a) => a.toLowerCase() == formatted.toLowerCase(),
              ) &&
              !distractors.contains(formatted)) {
            distractors.add(formatted);
          }
          if (distractors.length == 3) break;
        }
      }
    }
    const List<String> fallbackPool = <String>[
      'Giá trị đối dấu',
      'Thiếu điều kiện',
      'Sai đơn vị chuẩn',
      'Chưa rút gọn',
    ];
    for (final String f in fallbackPool) {
      if (distractors.length >= 3) break;
      if (!distractors.contains(f) && f != correctAns) {
        distractors.add(f);
      }
    }

    final List<SoloQuickChoice> items = <SoloQuickChoice>[
      SoloQuickChoice(
        label: correctAns,
        answerValue: correctAns,
        reasoningStep: correctReason,
      ),
      for (final String d in distractors.take(3))
        SoloQuickChoice(
          label: d,
          answerValue: d,
          reasoningStep: 'Bước 1: Thử chọn phương án $d = 0.',
        ),
    ];

    final int shift = q.id.hashCode.abs() % items.length;
    return <SoloQuickChoice>[
      for (int i = 0; i < items.length; i++) items[(i + shift) % items.length],
    ];
  }

  static const List<SoloApprovedQuestion> allCachedApprovedQuestions =
      <SoloApprovedQuestion>[
    // --- TOÁN THPT CHUẨN ĐỀ MINH HỌA GDPT 2018 (2025+) ---
    SoloApprovedQuestion(
      id: 'g1-math-001',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Toán 12 · Tối ưu thực tế] Chi phí biên khi vận hành dây chuyền với công suất x (đơn vị: tạ/giờ, x > 0) được cho bởi C\'(x) = 2(x - 3) - 10 (triệu đồng). Tại công suất x bằng bao nhiêu thì chi phí đạt cực tiểu?',
      reasoningPromptVi: 'Giải phương trình điểm dừng C\'(x) = 0 tìm x.',
      acceptedAnswers: <String>['8', 'x=8', 'x = 8'],
      reasoningKeywords: <String>['chia', 'chuyển', 'x - 3', 'x-3', '2x', '= 5', '=5', '= 16', '=16', 'đạo hàm'],
      oneStepHintVi: 'Cho C\'(x) = 0 <=> 2(x - 3) = 10, chia hai vế cho 2 rồi tìm x.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Điểm dừng C\'(x) = 0 <=> 2(x - 3) = 10 <=> x - 3 = 5.',
        'Bước 2: Suy ra x = 8 (C\' đổi dấu từ âm sang dương qua x = 8 nên đạt cực tiểu).',
      ],
      explanationAfterRevealVi: 'C\'(x) = 0 <=> 2(x - 3) = 10 <=> x - 3 = 5 <=> x = 8.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math-002',
      revision: 3,
      rubricRevision: 3,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Toán 12 · PHẦN II Đúng/Sai 4 mệnh đề · Oxyz] Trong không gian Oxyz (đơn vị: m), thiết bị bay UAV xuất phát từ M(2; 1; 3) chuyển động thẳng đều với vectơ vận tốc v = (1; 2; -1) (m/s). Xét 4 mệnh đề: a) Sau 2 giây UAV ở N(4; 5; 1); b) Tốc độ của UAV bằng 4 m/s; c) Lúc t = 3 giây UAV chạm mặt phẳng (Oxy); d) Hình chiếu của M lên trục Oz cách M một đoạn 3 m. Nhập chuỗi 4 ký tự Đ/S theo thứ tự a,b,c,d:',
      reasoningPromptVi: 'Tính r(t) = M + t·v, độ dài |v| = √(1²+2²+(-1)²) và hình chiếu lên Oz.',
      acceptedAnswers: <String>['ĐSĐS', 'dsds', 'đsđs', 'Đ S Đ S'],
      reasoningKeywords: <String>['căn 6', 'sqrt(6)', 'z = 0', 't = 3', '4; 5; 1', 'đsđs'],
      oneStepHintVi: 'a) M + 2v = (4;5;1); b) |v| = √6 ≠ 4; c) z = 3 - t = 0 khi t = 3; d) d(M, Oz) = √(2²+1²) = √5 ≠ 3.',
      gradingRubricStepsVi: <String>[
        'Bước 1: a) Đúng (r(2) = (4; 5; 1)); b) Sai vì |v| = √(1+4+1) = √6 m/s.',
        'Bước 2: c) Đúng (z(3) = 0); d) Sai vì khoảng cách đến trục Oz là √(2²+1²) = √5 => ĐSĐS.',
      ],
      explanationAfterRevealVi: 'a) Đúng, b) Sai (|v| = √6), c) Đúng (t = 3s chạm Oxy), d) Sai (d(M, Oz) = √5) -> ĐSĐS.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math-003',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Toán 12 · Tọa độ Oxyz thực tế] Trong không gian Oxyz (đơn vị: trăm mét), một trạm radar đặt tại A(1; 2; 2) theo dõi flycam tại B(3; 5; 8). Khoảng cách AB bằng bao nhiêu trăm mét?',
      reasoningPromptVi: 'Tính độ dài vectơ AB = (2; 3; 6).',
      acceptedAnswers: <String>['7', 'ab=7', 'ab = 7'],
      reasoningKeywords: <String>['2^2', '3^2', '6^2', '49', 'căn', 'vectơ', '4 + 9 + 36'],
      oneStepHintVi: 'Tính vectơ AB = (2; 3; 6) rồi lấy căn bậc hai của 2² + 3² + 6².',
      gradingRubricStepsVi: <String>[
        'Bước 1: Vectơ AB = (3 - 1; 5 - 2; 8 - 2) = (2; 3; 6).',
        'Bước 2: AB = √(4 + 9 + 36) = √49 = 7 (trăm mét).',
      ],
      explanationAfterRevealVi: 'AB = √((3-1)² + (5-2)² + (8-2)²) = √(4 + 9 + 36) = 7.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math-004',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Toán 12 · Xác suất có điều kiện Bayes] Một lô linh kiện gồm 60% do máy I sản xuất (tỉ lệ phế phẩm 2%) và 40% do máy II sản xuất (tỉ lệ phế phẩm 5%). Lấy ngẫu nhiên 1 linh kiện thấy là phế phẩm; xác suất nó do máy II sản xuất bằng bao nhiêu (viết dạng số thập phân làm tròn 2 chữ số, dùng dấu phẩy hoặc chấm)?',
      reasoningPromptVi: 'Áp dụng công thức xác suất toàn phần và công thức Bayes.',
      acceptedAnswers: <String>['0,625', '0.625', '0,63', '0.63', '5/8'],
      reasoningKeywords: <String>['bayes', '0,4*0,05', '0.4*0.05', '0,02', '0,032', '5/8'],
      oneStepHintVi: 'P(phế) = 0,6·0,02 + 0,4·0,05 = 0,032; theo Bayes P(II|phế) = 0,020 / 0,032 = 5/8.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Xác suất toàn phần P(B) = 0,6×0,02 + 0,4×0,05 = 0,012 + 0,020 = 0,032.',
        'Bước 2: Theo Bayes: P(A2|B) = 0,020 / 0,032 = 5/8 = 0,625 (≈ 0,63).',
      ],
      explanationAfterRevealVi: 'P(II | phế) = (0,4 × 0,05) / (0,6 × 0,02 + 0,4 × 0,05) = 0,02 / 0,032 = 5/8 = 0,625.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math-005',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'math',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Toán 11 · Cấp số & Lãi kép] Một sinh viên gửi tiết kiệm định kỳ cấp số cộng: tháng đầu 2 triệu đồng, mỗi tháng sau tăng thêm 0,5 triệu đồng so với tháng liền trước. Hỏi sau đúng 12 tháng, tổng số tiền gốc đã gửi là bao nhiêu triệu đồng?',
      reasoningPromptVi: 'Dùng công thức tổng S12 của cấp số cộng u1 = 2, d = 0,5.',
      acceptedAnswers: <String>['57', '57 triệu', 's12=57'],
      reasoningKeywords: <String>['s12', '2u1', '11d', '12/2', '6*(4 + 5,5)', '57'],
      oneStepHintVi: 'Áp dụng S_n = n·[2u1 + (n - 1)d]/2 với n = 12, u1 = 2, d = 0,5.',
      gradingRubricStepsVi: <String>[
        'Bước 1: S12 = (12 / 2) × [2 × 2 + (12 - 1) × 0,5].',
        'Bước 2: S12 = 6 × (4 + 5,5) = 6 × 9,5 = 57 (triệu đồng).',
      ],
      explanationAfterRevealVi: 'S12 = 6 × (4 + 11 × 0,5) = 6 × 9,5 = 57 triệu đồng.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math-006',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Toán 12 · Tích phân chuyển động] Một ô tô đang chạy với vận tốc 20 m/s thì đạp phanh chuyển động chậm dần đều với v(t) = 20 - 4t (m/s). Quãng đường ô tô đi thêm từ lúc đạp phanh đến khi dừng hẳn bằng bao nhiêu mét?',
      reasoningPromptVi: 'Tìm thời điểm dừng v(t) = 0 rồi tính tích phân của v(t).',
      acceptedAnswers: <String>['50', '50m', '50 m', 's=50'],
      reasoningKeywords: <String>['t = 5', 't=5', 'tích phân', '20t - 2t^2', '50'],
      oneStepHintVi: 'Xe dừng khi 20 - 4t = 0 => t = 5s; quãng đường s = ∫(0->5) (20 - 4t)dt.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Xe dừng hẳn khi v(t) = 0 <=> 20 - 4t = 0 <=> t = 5 (s).',
        'Bước 2: s = [20t - 2t²] từ 0 đến 5 = 100 - 50 = 50 (m).',
      ],
      explanationAfterRevealVi: 'Dừng tại t = 5s; s = ∫(0..5)(20 - 4t)dt = 20·5 - 2·5² = 50 m.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math-007',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'math',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Toán 10 · Tối ưu Quy hoạch & Hàm bậc hai] Cổng vòm parabol có chiều rộng chân cổng 8 m và chiều cao đỉnh vòm 8 m. Một xe tải rộng 4 m đi chính giữa cổng thì chiều cao xe tối đa (sát vòm) không vượt quá bao nhiêu mét?',
      reasoningPromptVi: 'Chọn hệ trục tọa độ đỉnh I(0; 8), chân cổng (±4; 0) để lập phương trình parabol.',
      acceptedAnswers: <String>['6', '6m', '6 m', 'y=6'],
      reasoningKeywords: <String>['parabol', '-0,5x^2', '8 - x^2/2', 'x = 2', '6'],
      oneStepHintVi: 'Chọn gốc tại tâm chân cổng: y = a·x² + 8 đi qua (4; 0) => a = -1/2; thay x = 2.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Phương trình vòm y = -1/2 · x² + 8 (vì qua (0; 8) và (4; 0)).',
        'Bước 2: Xe rộng 4 m đi chính giữa ứng với mép xe x = 2 => y(2) = -1/2 · 4 + 8 = 6 m.',
      ],
      explanationAfterRevealVi: 'y = -0,5x² + 8; tại mép xe x = 2 m thì y = -0,5·4 + 8 = 6 m.',
    ),

    // --- VẬT LÍ THPT GDPT 2018 (physics) ---
    SoloApprovedQuestion(
      id: 'g1-phys-001',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'physics',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Vật lí 12 · Cảm ứng điện từ] Một khung dây phẳng diện tích S = 200 cm² gồm N = 100 vòng đặt vuông góc với cảm ứng từ B. Trong Δt = 0,1 s, cảm ứng từ giảm đều từ 0,5 T về 0,1 T. Suất điện động cảm ứng xuất hiện trong khung có độ lớn bằng bao nhiêu Vôn (V)?',
      reasoningPromptVi: 'Đổi S ra m² và áp dụng định luật Faraday e = N·|ΔB|·S / Δt.',
      acceptedAnswers: <String>['8', '8v', '8 v', 'e=8'],
      reasoningKeywords: <String>['faraday', '0,02', '0.02', '0,4', '100*0,4*0,02/0,1', 'delta'],
      oneStepHintVi: 'Đổi S = 0,02 m²; áp dụng |ec| = N · |ΔB| · S / Δt.',
      gradingRubricStepsVi: <String>[
        'Bước 1: S = 200 cm² = 0,02 m²; |ΔB| = 0,5 - 0,1 = 0,4 T.',
        'Bước 2: |ec| = 100 × 0,4 × 0,02 / 0,1 = 8 V.',
      ],
      explanationAfterRevealVi: '|ec| = N·|ΔB|·S/Δt = 100 × 0,4 × 0,02 / 0,1 = 8 V.',
    ),
    SoloApprovedQuestion(
      id: 'g1-phys-002',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'physics',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Vật lí 12 · Khí lý tưởng] Một bình kín dung tích không đổi chứa khí lý tưởng ở nhiệt độ 27°C và áp suất 2 atm. Đun nóng bình tới 177°C thì áp suất khí trong bình bằng bao nhiêu atm?',
      reasoningPromptVi: 'Đổi nhiệt độ sang Kelvin (T = t + 273) và áp dụng đẳng tích p1/T1 = p2/T2.',
      acceptedAnswers: <String>['3', '3 atm', '3atm', 'p2=3'],
      reasoningKeywords: <String>['300', '450', 'kelvin', '273', 'p1/t1', 'đẳng tích'],
      oneStepHintVi: 'Đổi T1 = 300 K, T2 = 450 K rồi dùng phương trình đẳng tích p2 = p1 · T2 / T1.',
      gradingRubricStepsVi: <String>[
        'Bước 1: T1 = 27 + 273 = 300 K; T2 = 177 + 273 = 450 K.',
        'Bước 2: Đẳng tích: p2 = p1 × (T2 / T1) = 2 × (450 / 300) = 3 atm.',
      ],
      explanationAfterRevealVi: 'p2 = 2 × (450 K / 300 K) = 3 atm.',
    ),
    SoloApprovedQuestion(
      id: 'g1-phys-003',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'physics',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Vật lí 11 · Sóng dừng] Trên một sợi dây dài l = 1,2 m hai đầu cố định đang có sóng dừng với tất cả 4 bụng sóng. Bước sóng λ trên dây bằng bao nhiêu mét?',
      reasoningPromptVi: 'Áp dụng điều kiện sóng dừng hai đầu cố định l = k·λ/2 với k = 4.',
      acceptedAnswers: <String>['0,6', '0.6', '0,6 m', '0.6 m', '3/5'],
      reasoningKeywords: <String>['k*lambda/2', '4*λ/2', '2λ', '1,2/2', 'bụng'],
      oneStepHintVi: 'Hai đầu cố định có 4 bụng sóng => k = 4; áp dụng l = k · λ / 2.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Hai đầu cố định có k = 4 bụng sóng: l = 4 · (λ / 2) = 2λ.',
        'Bước 2: λ = 1,2 / 2 = 0,6 m.',
      ],
      explanationAfterRevealVi: 'l = 4·(λ/2) = 2λ => λ = 1,2 / 2 = 0,6 m.',
    ),
    SoloApprovedQuestion(
      id: 'g1-phys-004',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'physics',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Vật lí 12 · Nhiệt học Đúng/Sai] Đổ 200g nước ở 20°C vào bình cách nhiệt chứa 300g nước ở 70°C (bỏ qua nhiệt dung bình). Xét 4 mệnh đề: a) Nước 70°C tỏa nhiệt; b) Nhiệt lượng thu bằng nhiệt lượng tỏa; c) Nhiệt độ cân bằng là 45°C; d) Nội năng tổng hệ cô lập bảo toàn. Nhập 4 ký tự Đ/S:',
      reasoningPromptVi: 'Tính t_cb = (0,2·20 + 0,3·70)/(0,2 + 0,3) = 50°C.',
      acceptedAnswers: <String>['ĐĐSĐ', 'đđsđ', 'ddsd', 'Đ Đ S Đ'],
      reasoningKeywords: <String>['50', 'cân bằng', 'tỏa', 'thu', 'đđsđ'],
      oneStepHintVi: 't_cb = (200·20 + 300·70) / 500 = 50°C (nên ý c nói 45°C là Sai).',
      gradingRubricStepsVi: <String>[
        'Bước 1: a) Đúng; b) Đúng (Q_tỏa = Q_thu).',
        'Bước 2: c) Sai vì t_cb = (4000 + 21000)/500 = 50°C; d) Đúng => ĐĐSĐ.',
      ],
      explanationAfterRevealVi: 't_cb = 50°C nên c) Sai; các ý a, b, d Đúng -> ĐĐSĐ.',
    ),
    SoloApprovedQuestion(
      id: 'g1-phys-005',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'physics',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Vật lí 11 · Mạch nguồn có điện trở trong] Mắc điện trở R = 9 Ω vào nguồn điện có suất điện động E = 12 V và điện trở trong r = 1 Ω thành mạch kín. Hiệu điện thế U hai đầu điện trở R bằng bao nhiêu Vôn?',
      reasoningPromptVi: 'Tính dòng điện mạch kín I = E/(R + r) rồi suy ra U = I·R.',
      acceptedAnswers: <String>['10,8', '10.8', '10,8v', '10.8v'],
      reasoningKeywords: <String>['12/10', '1,2', '1.2', 'e/(r+r)', 'i*r', '10,8'],
      oneStepHintVi: 'Tính I = E / (R + r) = 12 / (9 + 1) = 1,2 A rồi nhân với R = 9 Ω.',
      gradingRubricStepsVi: <String>[
        'Bước 1: I = E / (R + r) = 12 / 10 = 1,2 A.',
        'Bước 2: U = I · R = 1,2 × 9 = 10,8 V.',
      ],
      explanationAfterRevealVi: 'I = 12 / (9 + 1) = 1,2 A => U = 1,2 × 9 = 10,8 V.',
    ),
    SoloApprovedQuestion(
      id: 'g1-phys-006',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'physics',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Vật lí 12 · Vật lí hạt nhân] Cho độ hụt khối của hạt nhân He-4 là Δm = 0,0304 amu (lấy 1 amu·c² = 931,5 MeV). Năng lượng liên kết riêng (tính trên mỗi nucleon) của He-4 bằng bao nhiêu MeV (làm tròn 1 chữ số thập phân)?',
      reasoningPromptVi: 'Tính W_lk = Δm · 931,5 rồi chia cho số khối A = 4.',
      acceptedAnswers: <String>['7,1', '7.1', '7,08', '7.08'],
      reasoningKeywords: <String>['931,5', '28,3', 'chia 4', '/ 4', 'nucleon'],
      oneStepHintVi: 'W_lk = 0,0304 × 931,5 ≈ 28,32 MeV; chia cho A = 4 nucleon của He-4.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Năng lượng liên kết W_lk = 0,0304 × 931,5 ≈ 28,3176 MeV.',
        'Bước 2: Năng lượng liên kết riêng ε = W_lk / 4 ≈ 7,1 MeV/nucleon.',
      ],
      explanationAfterRevealVi: 'ε = (0,0304 × 931,5) / 4 ≈ 7,1 MeV/nucleon.',
    ),
    SoloApprovedQuestion(
      id: 'g1-phys-007',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'physics',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Vật lí 10 · Bảo toàn cơ năng] Từ độ cao h = 20 m so với mặt đất, ném một vật thẳng đứng với tốc độ đầu v0 = 15 m/s (bỏ qua sức cản không khí, lấy g = 10 m/s²). Tốc độ của vật ngay khi chạm đất bằng bao nhiêu m/s?',
      reasoningPromptVi: 'Áp dụng bảo toàn cơ năng (1/2)mv² = (1/2)mv0² + mgh.',
      acceptedAnswers: <String>['25', '25 m/s', '25m/s', 'v=25'],
      reasoningKeywords: <String>['cơ năng', '2gh', '225', '400', '625', 'căn'],
      oneStepHintVi: 'Theo bảo toàn cơ năng: v = √(v0² + 2gh) = √(15² + 2·10·20).',
      gradingRubricStepsVi: <String>[
        'Bước 1: Bảo toàn cơ năng: v² = v0² + 2gh = 225 + 400 = 625.',
        'Bước 2: v = √625 = 25 m/s.',
      ],
      explanationAfterRevealVi: 'v = √(15² + 2·10·20) = √625 = 25 m/s.',
    ),

    // --- TIẾNG ANH THPT GDPT 2018 (english) ---
    SoloApprovedQuestion(
      id: 'g1-eng-001',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'english',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Tiếng Anh 12 · Đảo ngữ học thuật] Điền cụm 2 từ thích hợp vào chỗ trống: "Hardly ____ ____ the laboratory when the power went out." (chủ ngữ "we", động từ "enter")',
      reasoningPromptVi: 'Áp dụng cấu trúc đảo ngữ quá khứ hoàn thành: Hardly + had + S + V3/ed + when...',
      acceptedAnswers: <String>['had we', 'had we entered'],
      reasoningKeywords: <String>['hardly', 'inversion', 'đảo ngữ', 'had', 'quá khứ hoàn thành'],
      oneStepHintVi: 'Cấu trúc đảo ngữ với "Hardly ... when": Hardly + had + S + V3/ed (ở đây đã có hoặc điền had we).',
      gradingRubricStepsVi: <String>[
        'Bước 1: "Hardly" đứng đầu câu kích hoạt đảo ngữ trợ động từ Quá khứ hoàn thành.',
        'Bước 2: Cụm đúng là "had we" (đầy đủ: Hardly had we entered...).',
      ],
      explanationAfterRevealVi: 'Cấu trúc: Hardly + had + S + V3/ed + when + S + V2/ed -> had we (entered).',
    ),
    SoloApprovedQuestion(
      id: 'g1-eng-002',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'english',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Tiếng Anh 12 · Rút gọn mệnh đề phân từ] Chọn 1 từ đúng điền vào câu: "____ with rapid urbanization, many heritage towns have adopted strict green-zoning laws." (Face / Faced / Facing)',
      reasoningPromptVi: 'Xác định quan hệ chủ động hay bị động với cụm "be faced with".',
      acceptedAnswers: <String>['faced', 'Faced'],
      reasoningKeywords: <String>['faced with', 'bị động', 'past participle', 'v3', 'đối mặt'],
      oneStepHintVi: 'Cụm cố định "be faced with sth" (đối mặt với) khi rút gọn đầu câu dùng quá khứ phân từ V3/ed.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Cụm học thuật cố định là "(be) faced with something".',
        'Bước 2: Rút gọn mệnh đề cùng chủ ngữ "many heritage towns" ở dạng phân từ hoàn thành/bị động -> Faced.',
      ],
      explanationAfterRevealVi: '"(Being) faced with rapid urbanization..." -> Đáp án chuẩn: Faced.',
    ),
    SoloApprovedQuestion(
      id: 'g1-eng-003',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Chia động từ ở câu bị động hiện tại đơn: English (speak) ____ in many countries.',
      reasoningPromptVi: 'Nêu cấu trúc bị động thì hiện tại đơn (be + V3).',
      acceptedAnswers: <String>['is spoken'],
      reasoningKeywords: <String>['bị động', 'passive', 'is', 'v3', 'spoken', 'số ít'],
      oneStepHintVi: 'Câu bị động hiện tại đơn có dạng am/is/are + phân từ 2 (V3).',
      gradingRubricStepsVi: <String>[
        'Bước 1: Chủ ngữ "English" số ít ở thể bị động -> is + V3.',
        'Bước 2: Phân từ 2 của "speak" là "spoken" -> is spoken.',
      ],
      explanationAfterRevealVi: 'Bị động hiện tại đơn: English is spoken in many countries.',
    ),
    SoloApprovedQuestion(
      id: 'g1-eng-004',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Chia động từ trong ngoặc: They (visit) ____ Hue last summer.',
      reasoningPromptVi: 'Chỉ ra dấu hiệu thì quá khứ đơn trong câu.',
      acceptedAnswers: <String>['visited'],
      reasoningKeywords: <String>['last summer', 'quá khứ', 'past', 'ed', 'v2'],
      oneStepHintVi: 'Cụm "last summer" là dấu hiệu thì quá khứ đơn.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Nhận biết "last summer" -> thì quá khứ đơn.',
        'Bước 2: Động từ có quy tắc thêm -ed -> visited.',
      ],
      explanationAfterRevealVi: '"last summer" dùng quá khứ đơn -> They visited Hue last summer.',
    ),
    SoloApprovedQuestion(
      id: 'g1-eng-005',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Điền dạng đúng: I enjoy (read) ____ science books in the morning.',
      reasoningPromptVi: 'Nêu quy tắc dạng động từ theo sau "enjoy".',
      acceptedAnswers: <String>['reading'],
      reasoningKeywords: <String>['enjoy', 'v-ing', 'ving', 'gerund', 'danh động từ'],
      oneStepHintVi: 'Sau động từ "enjoy" dùng động từ đuôi -ing (V-ing).',
      gradingRubricStepsVi: <String>[
        'Bước 1: Cấu trúc enjoy + V-ing.',
        'Bước 2: read -> reading.',
      ],
      explanationAfterRevealVi: 'enjoy + V-ing -> I enjoy reading science books.',
    ),
    SoloApprovedQuestion(
      id: 'g1-eng-006',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Điền dạng so sánh hơn của tính từ: This exercise is (easy) ____ than the last one.',
      reasoningPromptVi: 'Giải thích quy tắc biến đổi tính từ 2 âm tiết tận cùng bằng "y".',
      acceptedAnswers: <String>['easier'],
      reasoningKeywords: <String>['than', 'so sánh hơn', 'ier', 'y', 'ngắn'],
      oneStepHintVi: 'Tính từ tận cùng bằng phụ âm + y đổi y thành i rồi thêm -er.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Có "than" -> dùng so sánh hơn.',
        'Bước 2: easy -> bỏ y thêm ier -> easier.',
      ],
      explanationAfterRevealVi: 'So sánh hơn của easy là easier (than).',
    ),
    SoloApprovedQuestion(
      id: 'g1-eng-007',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Điền giới từ thích hợp: Our morning class starts ____ 7:00 a.m.',
      reasoningPromptVi: 'Nêu quy tắc giới từ đứng trước mốc giờ cụ thể.',
      acceptedAnswers: <String>['at'],
      reasoningKeywords: <String>['giờ', 'time', '7:00', 'mốc giờ', 'at'],
      oneStepHintVi: 'Trước giờ cụ thể trong ngày (7:00 a.m.) dùng giới từ nào?',
      gradingRubricStepsVi: <String>[
        'Bước 1: 7:00 a.m. là mốc giờ cụ thể.',
        'Bước 2: Dùng giới từ "at" trước giờ cụ thể.',
      ],
      explanationAfterRevealVi: 'Trước giờ cụ thể dùng "at" -> starts at 7:00 a.m.',
    ),

    // --- SINH HỌC (biology) ---
    SoloApprovedQuestion(
      id: 'g1-bio-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Khi lai hai cơ thể P thuần chủng AA × aa (trội hoàn toàn), kiểu gen ở F1 là gì?',
      reasoningPromptVi: 'Viết giao tử của bố (AA) và mẹ (aa).',
      acceptedAnswers: <String>['aa', '100% aa', 'Aa', '100% Aa'],
      reasoningKeywords: <String>['giao tử', 'a', 'thuần chủng', 'tổ hợp', 'menđen', 'mendel'],
      oneStepHintVi: 'Cơ thể AA chỉ cho 1 loại giao tử A; cơ thể aa chỉ cho giao tử a.',
      gradingRubricStepsVi: <String>[
        'Bước 1: P: AA cho giao tử A; aa cho giao tử a.',
        'Bước 2: Tổ hợp ở F1 thu được 100% Aa.',
      ],
      explanationAfterRevealVi: 'AA cho A, aa cho a => F1 đồng loạt kiểu gen Aa.',
    ),
    SoloApprovedQuestion(
      id: 'g1-bio-002',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Bào quan nào là nơi diễn ra quá trình hô hấp tế bào tạo phần lớn ATP ở tế bào nhân thực?',
      reasoningPromptVi: 'Nêu ngắn vai trò năng lượng của bào quan đó.',
      acceptedAnswers: <String>['ti thể', 'ti the', 'mitochondria'],
      reasoningKeywords: <String>['atp', 'năng lượng', 'hô hấp', 'màng kép', 'nhà máy'],
      oneStepHintVi: 'Bào quan này được ví như "nhà máy năng lượng" của tế bào.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Xác định bào quan đảm nhiệm hô hấp tế bào tạo ATP.',
        'Bước 2: Kết luận là ti thể.',
      ],
      explanationAfterRevealVi: 'Ti thể thực hiện hô hấp tế bào, tổng hợp phần lớn ATP.',
    ),
    SoloApprovedQuestion(
      id: 'g1-bio-003',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Trong phân tử DNA mạch kép, theo nguyên tắc bổ sung, nuclêôtit loại A liên kết với loại nào?',
      reasoningPromptVi: 'Nêu nguyên tắc bổ sung giữa các cặp bazơ nitơ trong DNA.',
      acceptedAnswers: <String>['t', 'timin', 'thymine'],
      reasoningKeywords: <String>['bổ sung', 'hiđrô', 'hydro', 'a-t', 'a = t', 'g-x', 'g-c'],
      oneStepHintVi: 'Nhớ cặp bazơ liên kết bằng 2 liên kết hiđrô trong DNA.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Trong DNA, A liên kết bổ sung với T (2 liên kết hiđrô), G liên kết với C/X.',
        'Bước 2: Kết luận loại T (Timin).',
      ],
      explanationAfterRevealVi: 'Theo nguyên tắc bổ sung trong DNA, A liên kết với T.',
    ),
    SoloApprovedQuestion(
      id: 'g1-bio-004',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Bào quan nào ở tế bào thực vật chứa sắc tố diệp lục thực hiện quang hợp?',
      reasoningPromptVi: 'Giải thích ngắn vai trò của sắc tố diệp lục.',
      acceptedAnswers: <String>['lục lạp', 'luc lap', 'chloroplast'],
      reasoningKeywords: <String>['quang hợp', 'diệp lục', 'ánh sáng', 'thực vật'],
      oneStepHintVi: 'Bào quan có màu xanh lục hấp thụ năng lượng ánh sáng mặt trời.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Diệp lục hấp thụ ánh sáng thực hiện quang hợp.',
        'Bước 2: Bào quan chứa diệp lục là lục lạp.',
      ],
      explanationAfterRevealVi: 'Lục lạp chứa diệp lục giúp tế bào thực vật quang hợp.',
    ),
    SoloApprovedQuestion(
      id: 'g1-bio-005',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Một tế bào nguyên phân liên tiếp 3 lần tạo ra bao nhiêu tế bào con?',
      reasoningPromptVi: 'Viết công thức số tế bào con sau k lần nguyên phân.',
      acceptedAnswers: <String>['8', '8 tế bào'],
      reasoningKeywords: <String>['2^k', '2^3', '2x2x2', '2*2*2', 'lũy thừa', 'nguyên phân'],
      oneStepHintVi: 'Sau k lần nguyên phân, 1 tế bào tạo ra 2^k tế bào con.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Công thức số tế bào con = 2^k với k = 3.',
        'Bước 2: 2^3 = 8 tế bào con.',
      ],
      explanationAfterRevealVi: '1 tế bào nguyên phân 3 lần tạo 2^3 = 8 tế bào con.',
    ),
    SoloApprovedQuestion(
      id: 'g1-bio-006',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 10',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Đơn phân cấu tạo nên phân tử prôtêin là gì?',
      reasoningPromptVi: 'Nêu tên liên kết nối các đơn phân của chuỗi pôlipeptit.',
      acceptedAnswers: <String>['amino acid', 'axit amin', 'acid amin'],
      reasoningKeywords: <String>['peptit', 'peptide', 'đơn phân', 'chuỗi', 'polipeptit'],
      oneStepHintVi: 'Các đơn phân này nối với nhau bằng liên kết peptit.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Prôtêin cấu tạo theo nguyên tắc đa phân từ các đơn phân nối bằng liên kết peptit.',
        'Bước 2: Đơn phân là amino acid (axit amin).',
      ],
      explanationAfterRevealVi: 'Prôtêin được cấu tạo từ các đơn phân amino acid (axit amin).',
    ),
    // --- HÓA HỌC (chemistry) ---
    SoloApprovedQuestion(
      id: 'g1-chem-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Este etyl axetat (CH3COOC2H5) có phân tử khối bằng bao nhiêu g/mol?',
      reasoningPromptVi: 'Tính tổng khối lượng nguyên tử theo công thức C4H8O2.',
      acceptedAnswers: <String>['88', '88 g/mol', '88g/mol'],
      reasoningKeywords: <String>['12', '48', '32', 'c4h8o2', '88'],
      oneStepHintVi: 'Cộng 4*12 + 8*1 + 2*16 để ra phân tử khối.',
      gradingRubricStepsVi: <String>[
        'Bước 1: CH3COOC2H5 có công thức phân tử C4H8O2.',
        'Bước 2: M = 4*12 + 8*1 + 2*16 = 88 g/mol.',
      ],
      explanationAfterRevealVi: 'M(CH3COOC2H5) = 4*12 + 8 + 32 = 88 g/mol.',
    ),
    SoloApprovedQuestion(
      id: 'g1-chem-002',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'chemistry',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Dung dịch HCl 0,01 M có độ pH bằng bao nhiêu?',
      reasoningPromptVi: 'Nêu công thức tính pH từ nồng độ ion H+.',
      acceptedAnswers: <String>['2', 'ph=2', 'ph = 2'],
      reasoningKeywords: <String>['-lg', 'log', '0,01', '0.01', '10^-2'],
      oneStepHintVi: 'HCl là axit mạnh điện li hoàn toàn nên [H+] = 10^-2 M, áp dụng pH = -lg[H+].',
      gradingRubricStepsVi: <String>[
        'Bước 1: [H+] = 0,01 = 10^-2 M.',
        'Bước 2: pH = -lg(10^-2) = 2.',
      ],
      explanationAfterRevealVi: 'pH = -lg(0,01) = 2.',
    ),
    // --- NGỮ VĂN (literature) ---
    SoloApprovedQuestion(
      id: 'g1-lit-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Tác phẩm "Tuyên ngôn Độc lập" (2/9/1945) do ai là tác giả?',
      reasoningPromptVi: 'Nêu ngắn gọn hoàn cảnh ra đời hoặc mục đích chính của văn bản.',
      acceptedAnswers: <String>['hồ chí minh', 'ho chi minh', 'chủ tịch hồ chí minh', 'bác hồ'],
      reasoningKeywords: <String>['ba đình', '1945', 'độc lập', 'tuyên ngôn', 'bác', 'người'],
      oneStepHintVi: 'Đây là văn bản chính luận bất hủ đọc tại Quảng trường Ba Đình ngày 2/9/1945.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Văn bản đọc tại Quảng trường Ba Đình khai sinh nước Việt Nam Dân chủ Cộng hòa.',
        'Bước 2: Tác giả là Chủ tịch Hồ Chí Minh.',
      ],
      explanationAfterRevealVi: 'Tác giả bản Tuyên ngôn Độc lập (2/9/1945) là Chủ tịch Hồ Chí Minh.',
    ),
    SoloApprovedQuestion(
      id: 'g1-lit-002',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'literature',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Biện pháp tu từ so sánh gồm hai vế nối với nhau thường gặp qua từ ngữ nào phổ biến nhất?',
      reasoningPromptVi: 'Viết 1 ví dụ ngắn câu có dùng từ so sánh.',
      acceptedAnswers: <String>['như', 'tựa', 'giống như', 'là'],
      reasoningKeywords: <String>['như', 'tựa', 'ví dụ', 'đối chiếu', 'giống'],
      oneStepHintVi: 'Ví dụ: "Trẻ em ___ búp trên cành".',
      gradingRubricStepsVi: <String>[
        'Bước 1: So sánh đối chiếu hai sự vật có nét tương đồng.',
        'Bước 2: Từ so sánh tiêu biểu: "như", "tựa", "giống như", "là".',
      ],
      explanationAfterRevealVi: 'Từ so sánh phổ biến nhất là "như" (ngoài ra có "tựa", "là", "giống như").',
    ),
    // --- LỊCH SỬ (history) ---
    SoloApprovedQuestion(
      id: 'g1-his-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'history',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Chiến dịch Điện Biên Phủ kết thúc thắng lợi vào ngày, tháng, năm nào (định dạng DD/MM/YYYY)?',
      reasoningPromptVi: 'Nêu ngắn gọn ý nghĩa quyết định của chiến thắng này đối với Hiệp định Giơ-ne-vơ.',
      acceptedAnswers: <String>['07/05/1954', '7/5/1954', '7-5-1954', '07-05-1954'],
      reasoningKeywords: <String>['1954', 'giơ-ne-vơ', 'geneva', 'pháp', 'đờ cát', '56 ngày'],
      oneStepHintVi: 'Chiến dịch kéo dài 56 ngày đêm và kết thúc đầu tháng 5 năm 1954.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Chiều 07/05/1954, quân ta bắt sống tướng Đờ Cát-tơ-ri.',
        'Bước 2: Thắng lợi buộc Pháp ký Hiệp định Giơ-ne-vơ 1954.',
      ],
      explanationAfterRevealVi: 'Chiến thắng Điện Biên Phủ diễn ra ngày 07/05/1954.',
    ),
    SoloApprovedQuestion(
      id: 'g1-his-002',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'history',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'ASEAN được thành lập vào năm nào tại Băng Cốc (Thái Lan)?',
      reasoningPromptVi: 'Kể tên ít nhất 2 quốc gia sáng lập ASEAN.',
      acceptedAnswers: <String>['1967'],
      reasoningKeywords: <String>['thái lan', 'indonesia', 'malaysia', 'singapore', 'philippines', 'băng cốc'],
      oneStepHintVi: 'Tuyên bố Băng Cốc được 5 nước Đông Nam Á ký vào tháng 8 thập niên 1960.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Ngày 08/08/1967 tại Băng Cốc, 5 nước ký Tuyên bố ASEAN.',
        'Bước 2: Năm thành lập là 1967.',
      ],
      explanationAfterRevealVi: 'ASEAN thành lập ngày 08/08/1967.',
    ),
    // --- ĐỊA LÍ (geography) ---
    SoloApprovedQuestion(
      id: 'g1-geo-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'geography',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Nước ta nằm trong múi giờ thứ mấy theo giờ quốc tế GMT?',
      reasoningPromptVi: 'Giải thích vì sao múi giờ chuẩn Việt Nam sớm hơn giờ GMT 7 tiếng.',
      acceptedAnswers: <String>['7', 'gmt+7', 'múi giờ 7', 'múi giờ số 7', '+7'],
      reasoningKeywords: <String>['kinh tuyến', '105', '15', 'đông', 'gmt'],
      oneStepHintVi: 'Kinh tuyến trục 105°Đ chia cho 15° mỗi múi giờ sẽ ra số thứ tự múi giờ.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Kinh tuyến 105°Đ / 15° = múi giờ số 7.',
        'Bước 2: Việt Nam thuộc múi giờ GMT+7.',
      ],
      explanationAfterRevealVi: 'Việt Nam nằm trọn trong múi giờ số 7 (GMT+7).',
    ),
    // --- TIN HỌC (informatics) ---
    SoloApprovedQuestion(
      id: 'g1-inf-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'informatics',
      gradeBand: 'Lớp 11',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Số nhị phân 1010 đổi sang hệ thập phân bằng bao nhiêu?',
      reasoningPromptVi: 'Viết khai triển tổng các lũy thừa của 2.',
      acceptedAnswers: <String>['10'],
      reasoningKeywords: <String>['2^3', '2^1', '8 + 2', '8+2', 'lũy thừa'],
      oneStepHintVi: 'Tính 1*2^3 + 0*2^2 + 1*2^1 + 0*2^0.',
      gradingRubricStepsVi: <String>[
        'Bước 1: 1010_2 = 1*8 + 0*4 + 1*2 + 0*1.',
        'Bước 2: Kết quả bằng 10.',
      ],
      explanationAfterRevealVi: '1010 trong hệ nhị phân bằng 8 + 2 = 10 trong hệ thập phân.',
    ),
    // --- GDKT&PL / GDCD (civic_econ) ---
    SoloApprovedQuestion(
      id: 'g1-civ-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'civic_econ',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Khi cầu tăng mà cung không đổi, giá cả thị trường có xu hướng tăng hay giảm?',
      reasoningPromptVi: 'Nêu ngắn gọn mối quan hệ giữa cung - cầu và giá cả.',
      acceptedAnswers: <String>['tăng', 'tăng lên', 'giá tăng'],
      reasoningKeywords: <String>['cầu', 'lớn hơn', 'khan hiếm', 'cung', 'tăng'],
      oneStepHintVi: 'Khi lượng người mua vượt lượng hàng hóa sẵn có thì giá biến động ra sao?',
      gradingRubricStepsVi: <String>[
        'Bước 1: Cầu > Cung tạo áp lực cạnh tranh mua.',
        'Bước 2: Giá cả thị trường có xu hướng tăng.',
      ],
      explanationAfterRevealVi: 'Theo quy luật cung - cầu, khi cầu tăng mà cung giữ nguyên thì giá cả tăng.',
    ),
    // --- CÔNG NGHỆ (technology) ---
    SoloApprovedQuestion(
      id: 'g1-tech-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'technology',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Mạch điện xoay chiều 3 pha có điện áp dây 380V thì điện áp pha (tải nối sao) bằng bao nhiêu V?',
      reasoningPromptVi: 'Nêu công thức liên hệ giữa Ud và Up khi mắc hình sao.',
      acceptedAnswers: <String>['220', '220v', '220 v'],
      reasoningKeywords: <String>['căn 3', 'sqrt(3)', '1.73', '1,73', 'ud /', '380'],
      oneStepHintVi: 'Với tải nối hình sao, Ud = √3 * Up => Up = 380 / 1,732.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Up = Ud / √3 = 380 / √3.',
        'Bước 2: Up ≈ 220 V.',
      ],
      explanationAfterRevealVi: 'Up = 380 / √3 ≈ 220 V.',
    ),
    // --- BỘ CÂU DUYỆT LỚP 12 GDPT 2018 CHO ĐẤU TRƯỜNG ---
    SoloApprovedQuestion(
      id: 'g1-math12-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Cho hàm số y = x^3 - 3x + 2. Giá trị cực đại của hàm số bằng bao nhiêu?',
      reasoningPromptVi: 'Tính y\' = 0 để tìm điểm cực đại rồi suy ra y cực đại.',
      acceptedAnswers: <String>['4', 'y=4', 'y = 4'],
      reasoningKeywords: <String>['3x^2', 'x = -1', 'x=-1', 'đạo hàm', 'y\''],
      oneStepHintVi: 'Giải y\' = 3x^2 - 3 = 0 tìm nghiệm làm y\' đổi dấu từ + sang -.',
      gradingRubricStepsVi: <String>[
        'Bước 1: y\' = 3x^2 - 3 = 0 => x = -1 hoặc x = 1.',
        'Bước 2: Hàm đạt cực đại tại x = -1 => y(-1) = 4.',
      ],
      explanationAfterRevealVi: 'y\' = 3x^2 - 3; tại x = -1 hàm đạt cực đại y = (-1)^3 - 3(-1) + 2 = 4.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math12-002',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Tính tích phân I = ∫(từ 0 đến 2) 2x dx.',
      reasoningPromptVi: 'Nêu nguyên hàm của 2x và thế cận 0, 2.',
      acceptedAnswers: <String>['4', 'i=4', 'i = 4'],
      reasoningKeywords: <String>['x^2', 'nguyên hàm', '2^2', 'thế cận'],
      oneStepHintVi: 'Nguyên hàm của 2x là x^2, sau đó tính F(2) - F(0).',
      gradingRubricStepsVi: <String>[
        'Bước 1: Nguyên hàm F(x) = x^2.',
        'Bước 2: I = 2^2 - 0^2 = 4.',
      ],
      explanationAfterRevealVi: 'I = [x^2] từ 0 đến 2 = 4 - 0 = 4.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math12-003',
      revision: 2,
      rubricRevision: 2,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'gdpt2018_thpt_2025',
      prompt:
          '[Ôn tập Vận dụng] Đồ thị hàm số y = [√(x^2 + 16) - 4] / (x^2 - 3x) có tổng số đường tiệm cận đứng và tiệm cận ngang bằng bao nhiêu?',
      reasoningPromptVi: 'Nhân liên hợp khử dạng 0/0 tại x = 0 trước khi đếm tiệm cận đứng, sau đó xét lim khi x -> ±∞.',
      acceptedAnswers: <String>['2', '2 đường', 'hai'],
      reasoningKeywords: <String>['liên hợp', 'x = 3', 'y = 0', 'khử', 'x = 0'],
      oneStepHintVi: 'Nhân liên hợp tử số: √(x^2+16) - 4 = x^2 / [√(x^2+16) + 4] giúp triệt tiêu nghiệm x = 0 ở mẫu!',
      gradingRubricStepsVi: <String>[
        'Bước 1: Khi x -> ±∞, bậc tử (1) < bậc mẫu (2) nên lim y = 0 => có 1 tiệm cận ngang y = 0.',
        'Bước 2: Rút gọn y = x / [(x - 3)(√(x^2 + 16) + 4)] => x = 0 có giới hạn hữu hạn 0, chỉ có x = 3 là tiệm cận đứng. Tổng cộng 2 đường.',
      ],
      explanationAfterRevealVi: 'Có 1 TCN (y = 0) và 1 TCĐ (x = 3; nghiệm x = 0 bị triệt tiêu dạng 0/0) => Tổng cộng 2 đường tiệm cận.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math12-004',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Trong không gian Oxyz, độ dài vectơ a = (2; -1; 2) bằng bao nhiêu?',
      reasoningPromptVi: 'Áp dụng công thức căn bậc hai tổng bình phương tọa độ.',
      acceptedAnswers: <String>['3', '|a|=3', '|a| = 3'],
      reasoningKeywords: <String>['căn', 'sqrt', '4 + 1 + 4', '= 9', '=9'],
      oneStepHintVi: 'Tính √(2^2 + (-1)^2 + 2^2).',
      gradingRubricStepsVi: <String>[
        'Bước 1: |a| = √(2^2 + (-1)^2 + 2^2) = √9.',
        'Bước 2: |a| = 3.',
      ],
      explanationAfterRevealVi: '|a| = √(4 + 1 + 4) = 3.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math12-005',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Cho P(B) = 0,5 và P(AB) = 0,2. Xác suất có điều kiện P(A|B) bằng bao nhiêu?',
      reasoningPromptVi: 'Viết công thức P(A|B) = P(AB) / P(B).',
      acceptedAnswers: <String>['0,4', '0.4', '2/5', '40%'],
      reasoningKeywords: <String>['0,2', '0.2', '0,5', '0.5', 'p(ab)', 'chia'],
      oneStepHintVi: 'Dùng định nghĩa P(A|B) = P(AB) / P(B) = 0,2 / 0,5.',
      gradingRubricStepsVi: <String>[
        'Bước 1: P(A|B) = P(AB) / P(B) = 0,2 / 0,5.',
        'Bước 2: Kết quả P(A|B) = 0,4.',
      ],
      explanationAfterRevealVi: 'P(A|B) = 0,2 / 0,5 = 0,4.',
    ),
    SoloApprovedQuestion(
      id: 'g1-math12-006',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'math',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Mặt cầu (S): (x - 1)^2 + (y + 2)^2 + z^2 = 25 có bán kính R bằng bao nhiêu?',
      reasoningPromptVi: 'Đối chiếu phương trình mặt cầu chuẩn R^2 = 25.',
      acceptedAnswers: <String>['5', 'r=5', 'r = 5'],
      reasoningKeywords: <String>['r^2', '25', 'căn', 'sqrt'],
      oneStepHintVi: 'Phương trình mặt cầu có vế phải là R^2 = 25 (R > 0).',
      gradingRubricStepsVi: <String>[
        'Bước 1: Từ phương trình mặt cầu có R^2 = 25.',
        'Bước 2: Suy ra R = 5.',
      ],
      explanationAfterRevealVi: 'R = √25 = 5.',
    ),
    SoloApprovedQuestion(
      id: 'g1-phys12-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'physics',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Hạt nhân Carbon C-14 (Z = 6, A = 14) có bao nhiêu neutron?',
      reasoningPromptVi: 'Áp dụng N = A - Z.',
      acceptedAnswers: <String>['8', 'n=8', '8 hạt'],
      reasoningKeywords: <String>['14 - 6', '14-6', 'a - z'],
      oneStepHintVi: 'Số neutron N bằng số khối A trừ số hiệu nguyên tử Z.',
      gradingRubricStepsVi: <String>[
        'Bước 1: N = A - Z = 14 - 6.',
        'Bước 2: N = 8.',
      ],
      explanationAfterRevealVi: 'N = 14 - 6 = 8 neutron.',
    ),
    SoloApprovedQuestion(
      id: 'g1-eng12-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'english',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Điền giới từ đúng (Unit Green Living): We should cut down ___ plastic waste.',
      reasoningPromptVi: 'Giải thích cụm động từ cut down ___ mang nghĩa cắt giảm.',
      acceptedAnswers: <String>['on'],
      reasoningKeywords: <String>['cut down on', 'giảm', 'cụm động từ', 'phrasal'],
      oneStepHintVi: 'Cụm động từ cố định nghĩa là cắt giảm: cut down + giới từ chỉ bề mặt.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Cụm phrasal verb "cut down on sth" = giảm lượng tiêu thụ/thải ra.',
        'Bước 2: Điền "on".',
      ],
      explanationAfterRevealVi: '"Cut down on" = cắt giảm.',
    ),
    SoloApprovedQuestion(
      id: 'g1-bio12-001',
      revision: 1,
      rubricRevision: 1,
      subjectCode: 'biology',
      gradeBand: 'Lớp 12',
      curriculum: 'gdpt_2018',
      approvedBy: 'curriculum_seed_v1',
      prompt: 'Phép lai Aa × Aa (trội hoàn toàn) cho tỉ lệ kiểu hình trội ở F1 là bao nhiêu phần trăm?',
      reasoningPromptVi: 'Viết tỉ lệ phân li kiểu gen F1 (AA, Aa, aa).',
      acceptedAnswers: <String>['75%', '75', '3/4', '0,75', '0.75'],
      reasoningKeywords: <String>['1aa', '2aa', '3/4', 'aa', 'kiểu gen'],
      oneStepHintVi: 'Tỉ lệ kiểu gen F1 là 1AA : 2Aa : 1aa; tính tổng tỉ lệ mang alen A.',
      gradingRubricStepsVi: <String>[
        'Bước 1: Aa × Aa -> 1/4 AA : 2/4 Aa : 1/4 aa.',
        'Bước 2: Kiểu hình trội (A-) chiếm 3/4 = 75%.',
      ],
      explanationAfterRevealVi: 'Tỉ lệ kiểu hình trội A- = 3/4 = 75%.',
    ),
  ];

  static const List<String> supportedSubjectCodes = <String>[
    'math',
    'physics',
    'english',
    'biology',
  ];

  static String normalizeSubjectKey(String? rawCode) {
    final String c = (rawCode ?? '').trim().toLowerCase();
    switch (c) {
      case 'toan':
      case 'math':
        return 'math';
      case 'vat_ly':
      case 'vat_li':
      case 'physics':
        return 'physics';
      case 'tieng_anh':
      case 'english':
        return 'english';
      case 'sinh_hoc':
      case 'biology':
        return 'biology';
      case 'hoa_hoc':
      case 'chemistry':
        return 'chemistry';
      case 'ngu_van':
      case 'literature':
        return 'literature';
      case 'lich_su':
      case 'history':
        return 'history';
      case 'dia_ly':
      case 'dia_li':
      case 'geography':
        return 'geography';
      case 'tin_hoc':
      case 'informatics':
        return 'informatics';
      case 'gdcd':
      case 'ktpl':
      case 'civics':
      case 'civic_econ':
        return 'civic_econ';
      case 'cong_nghe':
      case 'technology':
        return 'technology';
      default:
        return c.isEmpty ? 'math' : c;
    }
  }

  static List<SoloApprovedQuestion> questionsForSubject(String subjectCode) {
    final String norm = normalizeSubjectKey(subjectCode);
    return allCachedApprovedQuestions
        .where((SoloApprovedQuestion q) => q.subjectCode == norm)
        .toList(growable: false);
  }

  static SoloApprovedQuestion? findById(String questionId) {
    for (final SoloApprovedQuestion q in allCachedApprovedQuestions) {
      if (q.id == questionId) return q;
    }
    return null;
  }

  static String normalizeGradeBand(String? raw, {String fallback = 'Lớp 12'}) {
    final String clean = (raw ?? '').trim().toLowerCase();
    if (clean.contains('10')) return 'Lớp 10';
    if (clean.contains('11')) return 'Lớp 11';
    if (clean.contains('12')) return 'Lớp 12';
    return fallback;
  }

  /// Chọn câu hỏi có sẵn đáp án & rubric trên máy cho chế độ offline/báo thức,
  /// khóa cứng đúng khối lớp (`Lớp 10`/`11`/`12`) và loại trừ các câu đã đổi (`excludeQuestionIds`).
  static SoloApprovedQuestion pickOfflineQuestion({
    String? subjectCode,
    String? gradeLevel,
    String? excludeQuestionId,
    Set<String> excludeQuestionIds = const <String>{},
    int rotationOffset = 0,
  }) {
    final String normSubject = normalizeSubjectKey(subjectCode);
    List<SoloApprovedQuestion> pool = questionsForSubject(normSubject);
    if (pool.isEmpty) {
      pool = questionsForSubject('math');
    }
    if (gradeLevel != null && gradeLevel.trim().isNotEmpty) {
      final String targetGrade = normalizeGradeBand(gradeLevel);
      final List<SoloApprovedQuestion> gradeMatches = pool
          .where((SoloApprovedQuestion q) =>
              normalizeGradeBand(q.gradeBand) == targetGrade)
          .toList(growable: false);
      if (gradeMatches.isNotEmpty) {
        pool = gradeMatches;
      } else {
        // Nếu môn hiện tại chưa có câu cho khối lớp đó, lấy câu Toán đúng khối lớp thay vì lệch lớp!
        final List<SoloApprovedQuestion> mathGradeMatches =
            questionsForSubject('math')
                .where((SoloApprovedQuestion q) =>
                    normalizeGradeBand(q.gradeBand) == targetGrade)
                .toList(growable: false);
        if (mathGradeMatches.isNotEmpty) {
          pool = mathGradeMatches;
        }
      }
    }
    final Set<String> blocked = <String>{
      ...excludeQuestionIds,
      if (excludeQuestionId != null && excludeQuestionId.isNotEmpty)
        excludeQuestionId,
    };
    if (pool.length > 1 && blocked.isNotEmpty) {
      final List<SoloApprovedQuestion> nonRepeat = pool
          .where((SoloApprovedQuestion q) => !blocked.contains(q.id))
          .toList(growable: false);
      if (nonRepeat.isNotEmpty) {
        pool = nonRepeat;
      }
    }
    final int safeIndex = (rotationOffset < 0 ? 0 : rotationOffset) % pool.length;
    return pool[safeIndex];
  }

  static bool hasApprovedCacheFor(String subjectCode) =>
      questionsForSubject(subjectCode).length >= 6;

  /// Xáo trộn câu hỏi hoàn toàn deterministic theo `seed` và ưu tiên đúng khối lớp.
  static List<SoloApprovedQuestion> selectDeterministicDeck({
    required String subjectCode,
    required int seed,
    String? gradeLevel,
  }) {
    final List<SoloApprovedQuestion> all =
        List<SoloApprovedQuestion>.from(questionsForSubject(subjectCode));
    if (all.length <= 1) return all;
    int state = seed & 0x7FFFFFFF;
    for (int i = all.length - 1; i > 0; i--) {
      state = ((state * 1103515245) + 12345) & 0x7FFFFFFF;
      final int j = state % (i + 1);
      final SoloApprovedQuestion tmp = all[i];
      all[i] = all[j];
      all[j] = tmp;
    }
    final String cleanGrade = (gradeLevel ?? '').trim();
    if (cleanGrade.isEmpty) return all;
    final List<SoloApprovedQuestion> matched = all
        .where((SoloApprovedQuestion q) => q.gradeBand.trim() == cleanGrade)
        .toList(growable: false);
    final List<SoloApprovedQuestion> others = all
        .where((SoloApprovedQuestion q) => q.gradeBand.trim() != cleanGrade)
        .toList(growable: false);
    return <SoloApprovedQuestion>[...matched, ...others];
  }

  /// Chuyển câu hỏi AI cá nhân hóa (`POST /v1/questions/personalized`, 0 XP) sang câu chơi Đấu trường.
  static SoloApprovedQuestion? fromPersonalizedQuestion(
    PersonalizedPracticeQuestion pq,
  ) {
    final String prompt = pq.prompt.trim();
    if (prompt.isEmpty || pq.acceptedAnswers.isEmpty) {
      return null;
    }
    final List<String> cleanAccepted = pq.acceptedAnswers
        .map((String e) => e.trim())
        .where((String e) => e.isNotEmpty)
        .toList(growable: false);
    if (cleanAccepted.isEmpty) return null;

    final List<String> steps = pq.steps.isNotEmpty
        ? pq.steps
        : <String>['Bước 1: Áp dụng công thức hoặc biến đổi hợp lệ để ra kết quả.'];
    final String hint = (pq.hintVi ?? '').trim().isNotEmpty
        ? pq.hintVi!.trim()
        : steps.first;
    final String normSubject = normalizeSubjectKey(pq.subjectCode);
    final Set<String> kw = <String>{'='};
    for (final String step in steps) {
      for (final String token in step.toLowerCase().split(RegExp(r'\s+'))) {
        final String clean = token.replaceAll(RegExp(r'^[.,:;()]+|[.,:;()]+$'), '');
        if (clean.length >= 3) {
          kw.add(clean);
          if (kw.length >= 10) break;
        }
      }
      if (kw.length >= 10) break;
    }

    return SoloApprovedQuestion(
      id: pq.questionId.isEmpty
          ? 'ai-${DateTime.now().millisecondsSinceEpoch}'
          : pq.questionId,
      revision: 1,
      rubricRevision: 1,
      subjectCode: normSubject,
      gradeBand: pq.gradeBand.trim().isEmpty ? 'Lớp 12' : pq.gradeBand.trim(),
      curriculum: 'gdpt_2018',
      approvedBy: pq.modelVersion,
      prompt: prompt,
      reasoningPromptVi: pq.reasoningPromptVi.trim().isEmpty
          ? 'Viết ít nhất 1 bước biến đổi hoặc lý do chọn đáp án.'
          : pq.reasoningPromptVi.trim(),
      acceptedAnswers: cleanAccepted,
      reasoningKeywords: kw.toList(growable: false),
      oneStepHintVi: hint,
      gradingRubricStepsVi: steps,
      explanationAfterRevealVi: steps.join(' '),
      isAiGenerated: !pq.fallbackUsed,
    );
  }
}

/// Bộ chấm bài luyện đơn cục bộ 3 trạng thái (`correct | incorrect | uncertain`).
///
/// - Không gọi Gemini tự quyết HP.
/// - Không lộ đáp án chuẩn trước khi nộp.
/// - `uncertain` mở đường sửa bài hoặc đổi câu khác mà không bị phạt.
SoloGradingFeedback gradeSoloTrainingSubmission({
  required SoloApprovedQuestion question,
  required String answerText,
  required String reasoningText,
}) {
  final String cleanAns = answerText.trim();
  final String cleanReason = reasoningText.trim();
  final String lowerAns = cleanAns.toLowerCase();
  final String lowerReason = cleanReason.toLowerCase();

  if (cleanAns.isEmpty) {
    return SoloGradingFeedback(
      status: SoloGradeStatus.incorrect,
      feedbackVi: 'Bạn chưa nhập đáp án. Hãy nhập đáp án kèm một bước trình bày.',
      oneStepHintVi: question.oneStepHintVi,
      canRetry: true,
      canSwapQuestion: false,
      canRevealRubric: false,
    );
  }

  if (cleanReason.length < 3) {
    return SoloGradingFeedback(
      status: SoloGradeStatus.incorrect,
      feedbackVi:
          'Cần viết ít nhất một bước trình bày lời giải để kích hoạt chiêu (chỉ khoanh đáp án không đủ).',
      oneStepHintVi: question.oneStepHintVi,
      canRetry: true,
      canSwapQuestion: false,
      canRevealRubric: false,
    );
  }

  // Nhánh uncertain: ký hiệu mơ hồ / không rõ để chấm công bằng
  const List<String> uncertainMarkers = <String>[
    '?',
    '...',
    'chưa chắc',
    'chua chac',
    'chưa rõ',
    'chua ro',
    'không rõ',
    'khong ro',
    'mờ',
  ];
  final bool hasUncertainMarker = uncertainMarkers.any(
    (String m) => lowerAns.contains(m) || lowerReason.contains(m),
  );
  if (hasUncertainMarker) {
    return const SoloGradingFeedback(
      status: SoloGradeStatus.uncertain,
      feedbackVi:
          'Bài làm có dấu hiệu chưa rõ để chấm chắc chắn. Bạn có thể sửa lại chữ trình bày hoặc đổi câu khác mà không bị phạt.',
      canRetry: true,
      canSwapQuestion: true,
      canRevealRubric: false,
    );
  }

  final bool answerCorrect = isAnswerAccepted(cleanAns, question.acceptedAnswers);

  final bool hasKeyword = question.reasoningKeywords.any(
    (String kw) => lowerReason.contains(kw.toLowerCase()),
  );
  final bool hasFormulaOrNumber = RegExp(r'[0-9=+\-*/^×÷]').hasMatch(cleanReason);
  final bool hasSubstantiveStep =
      hasKeyword || hasFormulaOrNumber || cleanReason.split(RegExp(r'\s+')).length >= 5;

  if (answerCorrect && !hasSubstantiveStep) {
    // Đáp án trùng nhưng bước trình bày quá chung chung -> uncertain (cho sửa chữ hoặc đổi câu, không xử sai oan)
    return const SoloGradingFeedback(
      status: SoloGradeStatus.uncertain,
      feedbackVi:
          'Đáp án khớp nhưng bước trình bày chưa đủ rõ để xác nhận cách làm. Hãy bổ sung phép tính/lý do ngắn hoặc đổi câu khác (không phạt).',
      canRetry: true,
      canSwapQuestion: true,
      canRevealRubric: false,
    );
  }

  if (answerCorrect && hasSubstantiveStep) {
    return const SoloGradingFeedback(
      status: SoloGradeStatus.correct,
      feedbackVi: 'Đáp án và bước trình bày hợp lệ. Chọn đòn đánh hoặc chiêu thức của bạn.',
      canRetry: false,
      canSwapQuestion: false,
      canRevealRubric: true,
    );
  }

  return SoloGradingFeedback(
    status: SoloGradeStatus.incorrect,
    feedbackVi:
        'Đáp án chưa khớp kết quả chuẩn. Bạn có thể xem gợi ý một bước để thử lại hoặc tiếp tục lượt mà không bị trừ uy tín.',
    oneStepHintVi: question.oneStepHintVi,
    canRetry: true,
    canSwapQuestion: false,
    canRevealRubric: true,
  );
}
