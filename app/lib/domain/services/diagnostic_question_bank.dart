import '../game/solo_training_question_bank.dart';

/// Câu hỏi rèn luyện chuẩn THPT GDPT 2018 có Chẩn đoán Lỗi sai (`optionMisconceptionsVi`)
/// và Hướng dẫn sửa lỗi 3 bước (`stepByStepFixVi`) — trọng tâm sư phạm `T133`.
class DiagnosticQuestion {
  const DiagnosticQuestion({
    required this.id,
    required this.subjectCode,
    required this.subjectLabelVi,
    required this.gradeBand,
    required this.topicId,
    required this.topicTitleVi,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.optionMisconceptionsVi,
    required this.stepByStepFixVi,
    required this.keyFormulaVi,
    this.difficultyBand = 1,
    this.difficultyLabelVi = 'Bậc 1/4 · Nhận biết',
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

  /// Giải thích đích danh lỗi nhầm lẫn ứng với từng phương án `0..3`.
  final List<String> optionMisconceptionsVi;
  final String stepByStepFixVi;
  final String keyFormulaVi;
  final int difficultyBand;
  final String difficultyLabelVi;

  String get correctOptionText => options[correctIndex];

  factory DiagnosticQuestion.fromMorningDeckJson(Map<String, dynamic> json) {
    final String subj = DiagnosticQuestionBank.normalizeSubjectCode(
      (json['subjectCode'] as String? ?? 'TOAN'),
    );
    final List<String> opts = (json['options'] as List<dynamic>? ?? const <dynamic>[])
        .map((dynamic e) => e.toString())
        .toList(growable: false);
    final List<String> whys =
        (json['optionMisconceptionsVi'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(growable: false);
    final int band = ((json['difficultyBand'] as num?)?.toInt() ?? 1).clamp(1, 4);
    return DiagnosticQuestion(
      id: (json['questionId'] as String? ?? 'mdeck_item').trim(),
      subjectCode: subj,
      subjectLabelVi: DiagnosticQuestionBank.subjectLabelOf(subj),
      gradeBand: (json['gradeBand'] as String? ?? 'Lớp 12').trim(),
      topicId: (json['topicId'] as String? ?? 'general').trim(),
      topicTitleVi: (json['topicTitleVi'] as String? ?? 'Chuyên đề THPT').trim(),
      prompt: (json['prompt'] as String? ?? '').trim(),
      options: opts.length >= 4 ? opts : const <String>['A', 'B', 'C', 'D'],
      correctIndex: ((json['correctOptionIndex'] as num?)?.toInt() ?? 0).clamp(0, 3),
      optionMisconceptionsVi: whys.length >= 4
          ? whys
          : List<String>.filled(4, 'Đối chiếu lại công thức gốc SGK GDPT 2018.'),
      stepByStepFixVi: (json['stepByStepFixVi'] as String? ?? '').trim(),
      keyFormulaVi: (json['keyFormulaVi'] as String? ?? '').trim(),
      difficultyBand: band,
      difficultyLabelVi: (json['difficultyLabelVi'] as String? ??
              DiagnosticQuestionBank.bandLabelVi(band))
          .trim(),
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
  });

  final bool isCorrect;
  final String chosenOptionText;
  final String correctOptionText;
  final String misconceptionVi;
  final String stepByStepFixVi;
  final String keyFormulaVi;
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

  static String bandLabelVi(int band) => switch (band.clamp(1, 4)) {
        1 => 'Bậc 1/4 · Nhận biết',
        2 => 'Bậc 2/4 · Thông hiểu',
        3 => 'Bậc 3/4 · Vận dụng',
        _ => 'Bậc 4/4 · Vận dụng cao',
      };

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

  static const List<DiagnosticQuestion> catalog = <DiagnosticQuestion>[
    // ==================== LỚP 12 ====================
    DiagnosticQuestion(
      id: 'diag_toan12_tiem_can_01',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_tiem_can',
      topicTitleVi: 'Tiệm cận của đồ thị hàm phân thức',
      prompt: 'Đồ thị hàm số y = (2x - 1)/(x + 3) có đường tiệm cận ngang là:',
      options: <String>['y = 2', 'x = -3', 'y = -3', 'y = -1/3'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: lấy tỉ số hệ số bậc cao nhất của tử và mẫu (2/1 = 2).',
        'Lỗi nhầm khái niệm: x = -3 là tiệm cận ĐỨNG (nghiệm mẫu số), không phải tiệm cận ngang.',
        'Lỗi nhầm công thức: bạn đã lấy nghiệm mẫu số (-3) nhưng lại gán nhầm sang tung độ y.',
        'Lỗi nhầm hệ số tự do: bạn lấy tỉ số hệ số tự do (-1/3 = giá trị tại x = 0) thay vì xét giới hạn khi x → ±∞.',
      ],
      stepByStepFixVi:
          'Bước 1: Xác định tiệm cận ngang luôn có dạng đường nằm ngang y = b.\n'
          'Bước 2: Tính lim(x→±∞) (2x - 1)/(x + 3) = lim (2 - 1/x)/(1 + 3/x) = 2/1 = 2.\n'
          'Bước 3: Kết luận tiệm cận ngang là y = 2 (còn x = -3 là tiệm cận đứng).',
      keyFormulaVi: 'Hàm y = (ax + b)/(cx + d) có TCN y = a/c và TCĐ x = -d/c.',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_oxyz_02',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_oxyz',
      topicTitleVi: 'Khoảng cách & Vectơ trong Oxyz',
      prompt:
          'Trong không gian Oxyz, cho hai điểm A(1; 2; 2) và B(3; 5; 8). Độ dài đoạn thẳng AB bằng:',
      options: <String>['7', '49', '11', '5'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: AB = √[(3-1)² + (5-2)² + (8-2)²] = √(4 + 9 + 36) = √49 = 7.',
        'Lỗi quên khai căn bậc hai: bạn đã tính đúng AB² = 4 + 9 + 36 = 49 nhưng quên lấy √49 = 7.',
        'Lỗi cộng trực tiếp độ chênh lệch: bạn đã lấy |3-1| + |5-2| + |8-2| = 2 + 3 + 6 = 11 thay vì bình phương từng tọa độ.',
        'Lỗi bỏ sót cao độ z: bạn chỉ tính phẳng √(2² + 3²) ≈ 3,6 hoặc nhẩm sai bộ số Pytago.',
      ],
      stepByStepFixVi:
          'Bước 1: Tính tọa độ vectơ AB = (3 - 1; 5 - 2; 8 - 2) = (2; 3; 6).\n'
          'Bước 2: Tính tổng bình phương AB² = 2² + 3² + 6² = 4 + 9 + 36 = 49.\n'
          'Bước 3: Khai căn bậc hai AB = √49 = 7.',
      keyFormulaVi: 'AB = √[(xB - xA)² + (yB - yA)² + (zB - zA)²] (nhớ lấy căn!).',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_bayes_03',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_xac_suat_dk',
      topicTitleVi: 'Xác suất có điều kiện & Công thức nhân',
      prompt:
          'Cho hai biến cố A, B với P(B) = 0,4 và P(A ∩ B) = 0,12. Xác suất có điều kiện P(A | B) bằng:',
      options: <String>['0,3', '0,048', '0,52', '0,28'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: P(A | B) = P(A ∩ B) / P(B) = 0,12 / 0,4 = 0,3.',
        'Lỗi nhân nhầm công thức: bạn đã lấy 0,12 × 0,4 = 0,048 (nhầm sang tính xác suất giao khi hai biến cố độc lập).',
        'Lỗi cộng xác suất: bạn đã lấy 0,4 + 0,12 = 0,52 thay vì chia cho xác suất điều kiện P(B).',
        'Lỗi trừ xác suất: bạn đã lấy 0,4 - 0,12 = 0,28 (đây là P(A ngang ∩ B), không phải P(A | B)).',
      ],
      stepByStepFixVi:
          'Bước 1: Xác định biến cố đã xảy ra làm điều kiện (đứng sau dấu |) là B với P(B) = 0,4 > 0.\n'
          'Bước 2: Áp dụng định nghĩa P(A | B) = P(A ∩ B) / P(B).\n'
          'Bước 3: Thay số 0,12 / 0,4 = 0,3.',
      keyFormulaVi: 'P(A | B) = P(A ∩ B) / P(B) (chia cho biến cố đứng sau dấu |).',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_tich_phan_04',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_nguyen_ham_tich_phan',
      topicTitleVi: 'Tích phân chuyển động (Vận tốc – Quãng đường)',
      prompt:
          'Một vật chuyển động thẳng với vận tốc v(t) = 2t + 1 (m/s). Quãng đường vật đi được từ t = 0 đến t = 3 (giây) là:',
      options: <String>['12 m', '7 m', '9 m', '6 m'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: S = ∫(0→3) (2t + 1)dt = (t² + t)|₀³ = 9 + 3 = 12 m.',
        'Lỗi tính giá trị tức thời thay vì tích phân: bạn chỉ thay t = 3 vào v(3) = 2(3) + 1 = 7 m/s (đây là vận tốc lúc 3s, không phải quãng đường!).',
        'Lỗi quên nguyên hàm của hằng số 1: bạn chỉ lấy t²|₀³ = 9 mà bỏ sót +t|₀³ = 3.',
        'Lỗi tính đạo hàm thay vì nguyên hàm: bạn nhân 2×3 = 6 thay vì lấy nguyên hàm.',
      ],
      stepByStepFixVi:
          'Bước 1: Trên [0; 3], v(t) = 2t + 1 > 0 nên vật không đổi chiều.\n'
          'Bước 2: Tìm nguyên hàm F(t) = ∫(2t + 1)dt = t² + t.\n'
          'Bước 3: Thế cận F(3) - F(0) = (3² + 3) - 0 = 12 m.',
      keyFormulaVi: 'Quãng đường S = ∫|v(t)|dt; đạo hàm của v(t) mới là gia tốc a(t).',
    ),
    DiagnosticQuestion(
      id: 'diag_ly12_khi_ly_tuong_01',
      subjectCode: 'VAT_LY',
      subjectLabelVi: 'Vật lí',
      gradeBand: 'Lớp 12',
      topicId: 'ly12_khi_ly_tuong',
      topicTitleVi: 'Định luật Khí lý tưởng & Nhiệt độ tuyệt đối Kelvin',
      prompt:
          'Một lượng khí lý tưởng biến đổi đẳng tích từ nhiệt độ 27°C (áp suất p₁ = 2 atm) lên 177°C. Áp suất p₂ lúc sau là:',
      options: <String>['3 atm', '13,1 atm', '2,5 atm', '1,33 atm'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: T₁ = 27 + 273 = 300 K, T₂ = 177 + 273 = 450 K → p₂ = 2 × (450/300) = 3 atm.',
        'Lỗi kinh điển quên đổi °C sang Kelvin: bạn lấy thẳng 2 × (177 / 27) ≈ 13,1 atm!',
        'Lỗi cộng nhầm độ tăng nhiệt: bạn ước lượng sai tỉ số nhiệt độ tuyệt đối.',
        'Lỗi nghịch đảo tỉ lệ: đẳng tích thì p tỉ lệ THUẬN với T, bạn lại lấy 2 × (300/450) = 1,33 atm.',
      ],
      stepByStepFixVi:
          'Bước 1: Đổi ngay nhiệt độ Celsius sang Kelvin: T₁ = 27 + 273 = 300 K; T₂ = 177 + 273 = 450 K.\n'
          'Bước 2: Quá trình đẳng tích (V = const): áp dụng p₁ / T₁ = p₂ / T₂.\n'
          'Bước 3: Tính p₂ = p₁ × (T₂ / T₁) = 2 × (450 / 300) = 3 atm.',
      keyFormulaVi: 'Luôn đổi T(K) = t(°C) + 273 trước mọi phép tính Khí lý tưởng!',
    ),
    DiagnosticQuestion(
      id: 'diag_ly12_tu_thong_02',
      subjectCode: 'VAT_LY',
      subjectLabelVi: 'Vật lí',
      gradeBand: 'Lớp 12',
      topicId: 'ly12_cam_ung_dien_tu',
      topicTitleVi: 'Từ thông & Góc hợp với vectơ pháp tuyến',
      prompt:
          'Khung dây phẳng diện tích S = 0,02 m² đặt trong từ trường đều B = 0,5 T. Biết vectơ B hợp với MẶT PHẲNG khung dây góc 30°. Từ thông qua khung là:',
      options: <String>['0,005 Wb', '0,0087 Wb', '0,01 Wb', '0 Wb'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: góc giữa B và pháp tuyến n là α = 90° - 30° = 60° → Φ = B.S.cos(60°) = 0,5 × 0,02 × 0,5 = 0,005 Wb.',
        'Lỗi sập bẫy góc 30°: bạn đã thay thẳng cos(30°) = √3/2 vào công thức mà quên 30° là góc hợp với MẶT PHẲNG khung, không phải pháp tuyến!',
        'Lỗi bỏ quên hệ số cos(α): bạn chỉ nhân B × S = 0,5 × 0,02 = 0,01 Wb.',
        'Lỗi nhầm vuông góc: khi B song song mặt phẳng khung (góc 0°) từ thông mới bằng 0.',
      ],
      stepByStepFixVi:
          'Bước 1: Góc α trong Φ = B.S.cos(α) là góc giữa B và vectơ PHÁP TUYẾN n (vuông góc mặt khung).\n'
          'Bước 2: Đề cho góc với mặt phẳng khung là 30° ⇒ α = 90° - 30° = 60°.\n'
          'Bước 3: Thay số Φ = 0,5 × 0,02 × cos(60°) = 0,005 Wb.',
      keyFormulaVi: 'Đề cho góc β hợp với mặt phẳng khung ⇒ phải lấy α = 90° - β.',
    ),
    DiagnosticQuestion(
      id: 'diag_hoa12_este_01',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 12',
      topicId: 'hoa12_este_lipit',
      topicTitleVi: 'Phản ứng Xà phòng hóa Este trong kiềm',
      prompt:
          'Thủy phân hoàn toàn 0,1 mol etyl axetat (CH₃COOC₂H₅) trong dung dịch NaOH dư đun nóng, khối lượng muối khan thu được là:',
      options: <String>['8,2 gam', '6,8 gam', '4,6 gam', '8,8 gam'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: tạo 0,1 mol muối CH₃COONa (M = 82) → m = 0,1 × 82 = 8,2 gam.',
        'Lỗi cắt nhầm gốc este: bạn tính theo muối HCOONa (M = 68) thay vì CH₃COONa (M = 82).',
        'Lỗi tính nhầm khối lượng ancol: 4,6 gam là khối lượng ancol C₂H₅OH (M = 46), trong khi đề hỏi khối lượng MUỐI!',
        'Lỗi không phản ứng: 8,8 gam là khối lượng este ban đầu (M = 88).',
      ],
      stepByStepFixVi:
          'Bước 1: Viết phương trình CH₃COOC₂H₅ + NaOH →(t°) CH₃COONa + C₂H₅OH.\n'
          'Bước 2: Xác định muối thu được là natri axetat CH₃COONa có M = 15 + 44 + 23 = 82 g/mol.\n'
          'Bước 3: Tính m(muối) = 0,1 × 82 = 8,2 gam.',
      keyFormulaVi: 'RCOOR\' + NaOH → RCOONa (muối) + R\'OH; nhớ M(CH₃COONa) = 82.',
    ),
    DiagnosticQuestion(
      id: 'diag_anh12_dao_ngu_01',
      subjectCode: 'TIENG_ANH',
      subjectLabelVi: 'Tiếng Anh',
      gradeBand: 'Lớp 12',
      topicId: 'anh12_inversion',
      topicTitleVi: 'Đảo ngữ với trạng từ phủ định (Hardly...when)',
      prompt: 'Choose the correct answer: Hardly ____ the classroom when the bell rang.',
      options: <String>[
        'had we entered',
        'we had entered',
        'did we entered',
        'had we enter',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Hardly đứng đầu câu bắt buộc đảo trợ động từ quá khứ hoàn thành "had + S + V3/ed".',
        'Lỗi quên đảo ngữ: khi "Hardly" đứng đầu câu, không được giữ trật tự xuôi "S + had + V3/ed".',
        'Lỗi chia sai sau trợ động từ & sai thì: sau "did" động từ phải nguyên mẫu, hơn nữa cấu trúc Hardly...when đi với Quá khứ hoàn thành (had + V3).',
        'Lỗi quên phân từ II: sau trợ động từ "had" động từ bắt buộc chia V3/ed ("entered"), không để nguyên mẫu "enter".',
      ],
      stepByStepFixVi:
          'Bước 1: Nhận diện "Hardly" đứng đầu câu nối với "when" → cấu trúc vừa mới... thì đã...\n'
          'Bước 2: Áp dụng đảo ngữ Quá khứ hoàn thành: Hardly + had + S + V3/ed + when + S + V2/ed.\n'
          'Bước 3: Chọn "had we entered".',
      keyFormulaVi: 'Hardly/Scarcely + had + S + V3/ed + when + S + V2/ed.',
    ),
    DiagnosticQuestion(
      id: 'diag_sinh12_phien_ma_01',
      subjectCode: 'SINH_HOC',
      subjectLabelVi: 'Sinh học',
      gradeBand: 'Lớp 12',
      topicId: 'sinh12_phien_ma',
      topicTitleVi: 'Cơ chế Phiên mã ADN sang mARN',
      prompt:
          'Một đoạn mạch gốc của gen có trình tự 3\' - A T G X - 5\'. Đoạn phân tử mARN được tổng hợp từ mạch này có trình tự:',
      options: <String>[
        '5\' - U A X G - 3\'',
        '5\' - T A X G - 3\'',
        '3\' - U A X G - 5\'',
        '5\' - A U G X - 3\'',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: mạch gốc 3\'→5\' tổng hợp mARN chiều 5\'→3\' theo NTBS: A-U, T-A, G-X, X-G.',
        'Lỗi nhầm sang Nhân đôi ADN: phân tử ARN KHÔNG có bazơ Timin (T), A trên mạch gốc phải bắt cặp với Uraxin (U)!',
        'Lỗi ngược chiều phân tử: mARN luôn được tổng hợp theo chiều 5\' → 3\' đối song song với mạch gốc 3\' → 5\'.',
        'Lỗi giữ nguyên trình tự mạch gốc thay vì bắt cặp bổ sung.',
      ],
      stepByStepFixVi:
          'Bước 1: Kiểm tra chiều mạch gốc đề cho đã đúng chiều 3\' → 5\' chưa (đã đúng).\n'
          'Bước 2: Viết chiều đối song song cho mARN là 5\' → 3\'.\n'
          'Bước 3: Ghép bổ sung từng nu: A→U, T→A, G→X, X→G ⇒ 5\' - U A X G - 3\'.',
      keyFormulaVi: 'Phiên mã: mạch gốc 3\'→5\' tạo mARN 5\'→3\' với A_gốc – U_mARN.',
    ),
    DiagnosticQuestion(
      id: 'diag_van12_doc_hieu_01',
      subjectCode: 'NGU_VAN',
      subjectLabelVi: 'Ngữ văn',
      gradeBand: 'Lớp 12',
      topicId: 'van12_bien_phap_tu_tu',
      topicTitleVi: 'Đọc hiểu: Phân biệt Ẩn dụ & Hoán dụ',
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

    // ==================== LỚP 11 ====================
    DiagnosticQuestion(
      id: 'diag_toan11_csc_01',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 11',
      topicId: 'toan11_cap_so_cong',
      topicTitleVi: 'Cấp số cộng & Số hạng tổng quát',
      prompt:
          'Cho cấp số cộng (uₙ) có số hạng đầu u₁ = 3 và công sai d = 2. Giá trị của số hạng thứ 5 (u₅) bằng:',
      options: <String>['11', '13', '48', '10'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: u₅ = u₁ + (5 - 1)d = 3 + 4 × 2 = 11.',
        'Lỗi quên trừ 1 ở chỉ số n: bạn đã tính u₁ + 5d = 3 + 10 = 13 thay vì u₁ + (n - 1)d!',
        'Lỗi nhầm sang Cấp số nhân: bạn đã lấy u₁ × d⁴ = 3 × 16 = 48.',
        'Lỗi nhân trực tiếp 5 × 2 = 10 và bỏ quên số hạng đầu u₁.',
      ],
      stepByStepFixVi:
          'Bước 1: Viết công thức số hạng tổng quát cấp số cộng: uₙ = u₁ + (n - 1)d.\n'
          'Bước 2: Thay n = 5, u₁ = 3, d = 2: u₅ = 3 + (5 - 1) × 2.\n'
          'Bước 3: Tính 3 + 8 = 11.',
      keyFormulaVi: 'Cấp số cộng: uₙ = u₁ + (n - 1)d (nhớ hệ số là n - 1!).',
    ),
    DiagnosticQuestion(
      id: 'diag_ly11_song_co_01',
      subjectCode: 'VAT_LY',
      subjectLabelVi: 'Vật lí',
      gradeBand: 'Lớp 11',
      topicId: 'ly11_song_co',
      topicTitleVi: 'Bước sóng, Vận tốc và Tần số sóng',
      prompt:
          'Một sóng cơ lan truyền với tốc độ v = 12 m/s và tần số f = 4 Hz. Bước sóng λ của sóng này bằng:',
      options: <String>['3 m', '48 m', '0,33 m', '8 m'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: λ = v / f = 12 / 4 = 3 m.',
        'Lỗi nhân nhầm tần số: bạn đã nhầm công thức λ = v.T thành v.f = 12 × 4 = 48 m!',
        'Lỗi chia ngược f / v = 4 / 12 = 0,33.',
        'Lỗi lấy hiệu số 12 - 4 = 8 không có ý nghĩa vật lí.',
      ],
      stepByStepFixVi:
          'Bước 1: Nhớ bước sóng là quãng đường sóng truyền trong 1 chu kỳ: λ = v.T = v / f.\n'
          'Bước 2: Kiểm tra đơn vị SI: v = 12 m/s, f = 4 Hz (chuẩn).\n'
          'Bước 3: Tính λ = 12 / 4 = 3 m.',
      keyFormulaVi: 'λ = v · T = v / f (nhân với chu kỳ T, chia cho tần số f).',
    ),
    DiagnosticQuestion(
      id: 'diag_hoa11_ph_01',
      subjectCode: 'HOA_HOC',
      subjectLabelVi: 'Hóa học',
      gradeBand: 'Lớp 11',
      topicId: 'hoa11_can_bang_ph',
      topicTitleVi: 'Điện li & Tính pH dung dịch axit mạnh',
      prompt: 'Dung dịch HCl nồng độ 0,01 M ở 25°C có giá trị pH bằng:',
      options: <String>['2', '1', '12', '0,01'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: [H⁺] = 0,01 = 10⁻² M ⇒ pH = -lg(10⁻²) = 2.',
        'Lỗi đếm nhầm số chữ số thập phân: 0,01 = 10⁻² (không phải 10⁻¹!).',
        'Lỗi nhầm sang môi trường bazơ: bạn đã lấy 14 - 2 = 12 (áp dụng cho NaOH 0,01 M chứ không phải HCl!).',
        'Lỗi chưa lấy -log₁₀ nồng độ H⁺.',
      ],
      stepByStepFixVi:
          'Bước 1: HCl phân li hoàn toàn ⇒ [H⁺] = 0,01 M = 10⁻² M.\n'
          'Bước 2: Áp dụng công thức pH = -log₁₀[H⁺] = -log₁₀(10⁻²).\n'
          'Bước 3: Thu được pH = 2 (môi trường axit < 7).',
      keyFormulaVi: 'Axit: pH = -lg[H⁺]; Bazơ: pOH = -lg[OH⁻] rồi lấy pH = 14 - pOH.',
    ),
    DiagnosticQuestion(
      id: 'diag_anh11_participle_01',
      subjectCode: 'TIENG_ANH',
      subjectLabelVi: 'Tiếng Anh',
      gradeBand: 'Lớp 11',
      topicId: 'anh11_participle_clause',
      topicTitleVi: 'Rút gọn mệnh đề quan hệ (V-ing vs V3/ed)',
      prompt: 'The book ____ by Nam Cao in 1941 is still famous today.',
      options: <String>['written', 'writing', 'wrote', 'to writing'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: "The book" ĐƯỢC viết bởi Nam Cao (bị động: which was written) → rút gọn thành V3/ed "written".',
        'Lỗi nhầm chủ động – bị động: "writing" (V-ing) chỉ dùng khi danh từ tự thực hiện hành động, còn cuốn sách bị viết phải dùng V3/ed!',
        'Lỗi chia động từ chính thứ hai: câu đã có động từ chính "is", không được chia thêm động từ quá khứ "wrote" trực tiếp.',
        'Lỗi cấu trúc: sau giới từ/to-V không có dạng "to writing" ở đây.',
      ],
      stepByStepFixVi:
          'Bước 1: Tìm động từ chính của câu ("is still famous") → chỗ trống cần dạng rút gọn mệnh đề quan hệ.\n'
          'Bước 2: Xét "The book ... by Nam Cao" mang nghĩa BỊ ĐỘNG (được viết).\n'
          'Bước 3: Rút gọn bị động dùng quá khứ phân từ V3/ed → chọn "written".',
      keyFormulaVi: 'Rút gọn MĐQH: Chủ động → V-ing; Bị động ("by...") → V3/ed.',
    ),

    // ==================== LỚP 10 ====================
    DiagnosticQuestion(
      id: 'diag_toan10_vecto_01',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 10',
      topicId: 'toan10_toa_do_oxy',
      topicTitleVi: 'Tọa độ vectơ & Độ dài trên mặt phẳng Oxy',
      prompt:
          'Trong mặt phẳng Oxy, cho A(1; -2) và B(4; 2). Độ dài đoạn thẳng AB bằng:',
      options: <String>['5', '25', '7', '3'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: vectơ AB = (3; 4) ⇒ AB = √(3² + 4²) = 5.',
        'Lỗi quên lấy căn bậc hai: 3² + 4² = 25 là AB², phải khai căn ra 5.',
        'Lỗi cộng trị tuyệt đối 3 + 4 = 7 thay vì dùng Pytago.',
        'Lỗi nhầm dấu tung độ: 2 - (-2) = 4 chứ không phải 2 - 2 = 0 (nếu tính ra 0 bạn sẽ ra AB = 3!).',
      ],
      stepByStepFixVi:
          'Bước 1: Tính tọa độ vectơ AB = (4 - 1; 2 - (-2)) = (3; 4) (chú ý trừ số âm thành cộng!).\n'
          'Bước 2: Áp dụng AB = √(3² + 4²) = √25.\n'
          'Bước 3: Kết quả AB = 5.',
      keyFormulaVi: 'Cẩn thận dấu khi trừ tọa độ âm: yB - (-2) = yB + 2!',
    ),
    DiagnosticQuestion(
      id: 'diag_ly10_dong_ nang_01',
      subjectCode: 'VAT_LY',
      subjectLabelVi: 'Vật lí',
      gradeBand: 'Lớp 10',
      topicId: 'ly10_dong_nang',
      topicTitleVi: 'Động năng & Đổi đơn vị khối lượng SI',
      prompt:
          'Một vật khối lượng m = 500 g chuyển động với tốc độ v = 4 m/s. Động năng của vật là:',
      options: <String>['4 J', '4000 J', '2 J', '1 J'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: m = 500 g = 0,5 kg ⇒ Wđ = ½ × 0,5 × 4² = 4 J.',
        'Lỗi quên đổi gam sang kilôgam: bạn thay thẳng m = 500 vào ½ × 500 × 16 = 4000 J!',
        'Lỗi quên bình phương vận tốc: bạn tính ½ × 0,5 × 4 × 2 hoặc lấy m.v = 0,5 × 4 = 2.',
        'Lỗi bỏ sót vận tốc bình phương: ½ × 0,5 × 4 = 1 J.',
      ],
      stepByStepFixVi:
          'Bước 1: Đổi khối lượng về chuẩn SI: m = 500 g = 0,5 kg.\n'
          'Bước 2: Áp dụng công thức động năng Wđ = ½ m v².\n'
          'Bước 3: Thay số Wđ = 0,5 × 0,5 × 4² = 0,25 × 16 = 4 J.',
      keyFormulaVi: 'Wđ = ½·m·v² (m bắt buộc tính bằng kg, v tính bằng m/s).',
    ),
  ];

  /// Rút danh sách câu hỏi đúng khối lớp (`Lớp 10 / 11 / 12`) và môn học.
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
          if (q.id == qid && !result.any((DiagnosticQuestion x) => x.id == q.id)) {
            result.add(q);
          }
        }
      }
    }

    Iterable<DiagnosticQuestion> pool = catalog.where(
      (DiagnosticQuestion q) =>
          q.gradeBand == normalizedGrade &&
          (cleanSubj == null || q.subjectCode == cleanSubj),
    );
    if (pool.isEmpty) {
      pool = catalog.where(
        (DiagnosticQuestion q) => q.gradeBand == normalizedGrade,
      );
    }
    if (pool.isEmpty) {
      pool = catalog;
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
    );
  }

  /// Phân tích lỗi sai thông minh cho cả câu tự điền ở Báo thức Sáng.
  static ({String misconceptionVi, String stepByStepFixVi}) diagnoseFreeForm({
    required String subjectCode,
    required String prompt,
    required String studentAnswer,
    String? hintVi,
  }) {
    final String lp = prompt.toLowerCase();
    final String subj = normalizeSubjectCode(subjectCode);
    if (lp.contains('°c') || lp.contains('đẳng tích') || lp.contains('khí lý tưởng')) {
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
            'Coi chừng nhầm giữa Tiệm cận ngang (y = tỉ số hệ số x) và Tiệm cận đứng (x = nghiệm mẫu số).',
        stepByStepFixVi:
            hintVi ?? 'Xét lim(x→±∞) cho TCN và nghiệm mẫu số cho TCĐ.',
      );
    }
    if (lp.contains('oxyz') || lp.contains('khoảng cách') || lp.contains('độ dài')) {
      return (
        misconceptionVi:
            'Kiểm tra xem bạn đã khai căn bậc hai tổng bình phương tọa độ (√(Δx² + Δy² + Δz²)) và xử lý đúng dấu trừ tọa độ âm chưa.',
        stepByStepFixVi:
            hintVi ?? 'Tính vectơ AB rồi lấy căn bậc hai tổng bình phương 3 tọa độ.',
      );
    }
    if (lp.contains('cấp số cộng')) {
      return (
        misconceptionVi:
            'Kiểm tra công thức uₙ = u₁ + (n - 1)d — rất dễ nhầm thành u₁ + n·d!',
        stepByStepFixVi:
            hintVi ?? 'Áp dụng đúng hệ số (n - 1) nhân công sai d rồi cộng u₁.',
      );
    }
    if (subj == 'TIENG_ANH') {
      return (
        misconceptionVi:
            'Đáp án "$studentAnswer" chưa khớp cấu trúc chia thì hoặc đảo ngữ của mệnh đề chính.',
        stepByStepFixVi:
            hintVi ?? 'Gạch chân dấu hiệu thời gian / từ phủ định đầu câu rồi chia trợ động từ phù hợp.',
      );
    }
    if (subj == 'HOA_HOC') {
      return (
        misconceptionVi:
            'Kiểm tra lại tỉ lệ mol phản ứng và khối lượng phân tử M của chất đề bài hỏi (muối hay ancol).',
        stepByStepFixVi:
            hintVi ?? 'Viết sơ đồ phản ứng, tính số mol chất hết rồi nhân đúng phân tử khối M.',
      );
    }
    return (
      misconceptionVi:
          'Kết quả "$studentAnswer" lệch ở bước biến đổi trung gian hoặc quên kiểm tra điều kiện/đơn vị chuẩn.',
      stepByStepFixVi:
          hintVi ?? 'Viết lại công thức gốc ra nháp, kiểm tra đơn vị chuẩn và tính lại từng bước một.',
    );
  }
}
