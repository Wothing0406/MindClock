import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../data/services/personal_api_client.dart';

/// Đặc tả một câu hỏi chiến đấu Boss (hỗ trợ cả AI sinh động theo batch & tổng hợp tham số offline).
class CafeBossQuestionSpec {
  const CafeBossQuestionSpec({
    required this.questionId,
    required this.subjectCode,
    required this.promptVi,
    required this.options,
    required this.correctIndex,
    this.scopeBadgeVi = '',
    this.isAiGenerated = false,
    this.sourceLabelVi = '',
  });

  final String questionId;
  final String subjectCode;
  final String promptVi;
  final List<String> options;
  final int correctIndex;
  final String scopeBadgeVi;
  final bool isAiGenerated;
  final String sourceLabelVi;

  static CafeBossQuestionSpec? tryFromApiJson(
    Map<String, dynamic> raw, {
    required String fallbackSubject,
    required String fallbackScopeBadge,
  }) {
    final String qid = (raw['questionId'] ?? '').toString().trim();
    final String stem = (raw['stem'] ?? '').toString().trim();
    final String passage = (raw['contextPassageVi'] ?? '').toString().trim();
    final List<dynamic> rawOpts =
        (raw['options'] as List<dynamic>?) ?? const <dynamic>[];
    if (qid.isEmpty || stem.isEmpty || rawOpts.length < 4) {
      return null;
    }
    final List<String> opts =
        rawOpts.take(4).map((dynamic e) => e.toString()).toList(growable: false);
    final int cIdx =
        int.tryParse((raw['correctIndex'] ?? 0).toString())?.clamp(0, 3) ?? 0;
    final String subj = (raw['subject'] ?? fallbackSubject)
        .toString()
        .trim()
        .toUpperCase();
    final String badge = (raw['scopeBadgeVi'] ?? '').toString().trim().isNotEmpty
        ? (raw['scopeBadgeVi'] ?? '').toString().trim()
        : fallbackScopeBadge;
    final String genSrc = (raw['generationSource'] ?? '').toString();
    final String srcLbl = (raw['sourceLabelVi'] ?? '').toString().trim();
    final String fullPrompt = passage.isNotEmpty ? '$passage\n$stem' : stem;

    return CafeBossQuestionSpec(
      questionId: qid,
      subjectCode: subj.isEmpty ? fallbackSubject : subj,
      promptVi: fullPrompt,
      options: opts,
      correctIndex: cIdx,
      scopeBadgeVi: badge,
      isAiGenerated: genSrc == 'live_gemini',
      sourceLabelVi: srcLbl,
    );
  }
}

typedef BossBatchFetcher = Future<List<CafeBossQuestionSpec>> Function({
  required String subjectCode,
  required int bossLevel,
  required List<String> excludeQuestionIds,
});

/// Bộ tổng hợp câu hỏi tham số hóa động đa môn THPT (dự phòng khi offline/test),
/// tạo hàng trăm biến thể khác nhau kèm `questionId` duy nhất — chấm dứt hoàn toàn mảng 2 câu lặp.
class BossDynamicSynthesisEngine {
  const BossDynamicSynthesisEngine._();

  static String _diffLabelForBossLevel(int bossLevel) {
    if (bossLevel >= 5) return 'Vận dụng cao';
    if (bossLevel >= 2) return 'Vận dụng';
    return 'Thông hiểu';
  }

  static List<String> _shuffleOptions({
    required math.Random rng,
    required List<String> rawOptions,
    required int rawCorrectIdx,
    bool forceFirstIndexZero = false,
  }) {
    if (forceFirstIndexZero) {
      return List<String>.from(rawOptions);
    }
    final List<int> order = <int>[0, 1, 2, 3];
    for (int i = order.length - 1; i > 0; i--) {
      final int j = rng.nextInt(i + 1);
      final int tmp = order[i];
      order[i] = order[j];
      order[j] = tmp;
    }
    return order.map((int idx) => rawOptions[idx]).toList(growable: false);
  }

  static int _findNewCorrect({
    required List<String> shuffledOptions,
    required String correctText,
  }) {
    final int idx = shuffledOptions.indexOf(correctText);
    return idx >= 0 ? idx : 0;
  }

  static List<CafeBossQuestionSpec> generateBatch({
    required String subjectCode,
    int count = 10,
    int bossLevel = 1,
    Set<String> excludeIds = const <String>{},
    int seed = 1,
    bool forceFirstQuestionIndexZero = false,
  }) {
    final String clean = subjectCode.trim().toUpperCase();
    final String diff = _diffLabelForBossLevel(bossLevel);
    final List<CafeBossQuestionSpec> out = <CafeBossQuestionSpec>[];
    final Set<String> usedIds = Set<String>.from(excludeIds);
    final Set<String> usedPrompts = <String>{};

    int attempt = 0;
    while (out.length < count && attempt < count * 12) {
      attempt += 1;
      final math.Random rng = math.Random(
        clean.hashCode ^ (seed * 7919) ^ (attempt * 104729) ^ (bossLevel * 313),
      );
      final bool keepZero = forceFirstQuestionIndexZero && out.length < 2;
      final CafeBossQuestionSpec item = _buildOne(
        subjectCode: clean,
        diffLabel: diff,
        rng: rng,
        variantIndex: out.length + attempt + seed * 37,
        keepIndexZero: keepZero,
      );
      if (usedIds.contains(item.questionId) || usedPrompts.contains(item.promptVi)) {
        continue;
      }
      usedIds.add(item.questionId);
      usedPrompts.add(item.promptVi);
      out.add(item);
    }
    return out;
  }

  static CafeBossQuestionSpec _buildOne({
    required String subjectCode,
    required String diffLabel,
    required math.Random rng,
    required int variantIndex,
    required bool keepIndexZero,
  }) {
    switch (subjectCode) {
      case 'TOAN':
        return _buildMath(rng, diffLabel, variantIndex, keepIndexZero);
      case 'VAT_LY':
        return _buildPhysics(rng, diffLabel, variantIndex, keepIndexZero);
      case 'HOA_HOC':
        return _buildChemistry(rng, diffLabel, variantIndex, keepIndexZero);
      case 'SINH_HOC':
        return _buildBiology(rng, diffLabel, variantIndex, keepIndexZero);
      case 'NGU_VAN':
        return _buildLiterature(rng, diffLabel, variantIndex, keepIndexZero);
      case 'LICH_SU':
        return _buildHistory(rng, diffLabel, variantIndex, keepIndexZero);
      case 'DIA_LY':
        return _buildGeography(rng, diffLabel, variantIndex, keepIndexZero);
      case 'TIN_HOC':
        return _buildInformatics(rng, diffLabel, variantIndex, keepIndexZero);
      case 'TIENG_ANH':
        return _buildEnglish(rng, diffLabel, variantIndex, keepIndexZero);
      default:
        return _buildGdktPl(rng, diffLabel, variantIndex, keepIndexZero);
    }
  }

  static CafeBossQuestionSpec _pack({
    required String subjectCode,
    required String chapter,
    required String diffLabel,
    required String idSuffix,
    required String prompt,
    required List<String> rawOptions,
    required math.Random rng,
    required bool keepIndexZero,
  }) {
    final String correctText = rawOptions.first;
    final List<String> opts = _shuffleOptions(
      rng: rng,
      rawOptions: rawOptions,
      rawCorrectIdx: 0,
      forceFirstIndexZero: keepIndexZero,
    );
    final int cIdx = _findNewCorrect(
      shuffledOptions: opts,
      correctText: correctText,
    );
    final String shortSubj = switch (subjectCode) {
      'TOAN' => 'Toán',
      'VAT_LY' => 'Lí',
      'HOA_HOC' => 'Hóa',
      'SINH_HOC' => 'Sinh',
      'NGU_VAN' => 'Văn',
      'LICH_SU' => 'Sử',
      'DIA_LY' => 'Địa',
      'TIN_HOC' => 'Tin',
      'TIENG_ANH' => 'Anh',
      _ => 'GDKT&PL',
    };
    final String cleanChap = chapter.replaceFirst(RegExp(r'^Chương\s+', caseSensitive: false), '').replaceAll(' - ', ' & ');
    return CafeBossQuestionSpec(
      questionId: 'dyn_${subjectCode.toLowerCase()}_$idSuffix',
      subjectCode: subjectCode,
      promptVi: prompt,
      options: opts,
      correctIndex: cIdx,
      scopeBadgeVi: '$shortSubj 12 • $cleanChap',
      isAiGenerated: false,
      sourceLabelVi: 'Bộ đề $shortSubj 12',
    );
  }

  static CafeBossQuestionSpec _buildMath(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    final int subType = variant % 4;
    if (subType == 0) {
      final int nx = rng.nextInt(3) + 1;
      final int ny = rng.nextInt(3) + 1;
      final int nz = rng.nextInt(3) + 1;
      final int mx = rng.nextInt(4) + 1;
      final int my = rng.nextInt(4) + 1;
      final int mz = rng.nextInt(4) + 1;
      final int dAbs = nx * mx + ny * my + nz * mz;
      return _pack(
        subjectCode: 'TOAN',
        chapter: 'Vectơ & Oxyz',
        diffLabel: diffLabel,
        idSuffix: 'oxyz_${nx}_${ny}_${nz}_${mx}_${my}_$variant',
        prompt:
            'Trong không gian Oxyz, mặt phẳng qua M($mx; $my; $mz) có vectơ pháp tuyến n = ($nx; $ny; $nz) có phương trình:',
        rawOptions: <String>[
          '${nx}x + ${ny}y + ${nz}z - $dAbs = 0',
          '${nx}x + ${ny}y + ${nz}z + $dAbs = 0',
          '${mx}x + ${my}y + ${mz}z - $dAbs = 0',
          '${nx}x - ${ny}y + ${nz}z - $dAbs = 0',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    } else if (subType == 1) {
      final int a = const <int>[3, 6, 9, 12][rng.nextInt(4)];
      final int b = const <int>[2, 4, 6, 8][rng.nextInt(4)];
      final int f0 = rng.nextInt(6) + 1;
      final int x = rng.nextInt(3) + 1;
      final int ans = (a ~/ 3) * x * x * x - (b ~/ 2) * x * x + f0;
      return _pack(
        subjectCode: 'TOAN',
        chapter: 'Nguyên hàm - Tích phân',
        diffLabel: diffLabel,
        idSuffix: 'int_${a}_${b}_${f0}_${x}_$variant',
        prompt:
            'Biết F(x) là nguyên hàm của f(x) = ${a}x² - ${b}x thỏa mãn F(0) = $f0. Giá trị F($x) bằng:',
        rawOptions: <String>[
          '$ans',
          '${a * x * x * x - b * x * x + f0}',
          '${(a ~/ 3) * x * x * x + (b ~/ 2) * x * x + f0}',
          '${ans - f0}',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    } else if (subType == 2) {
      final int p1 = const <int>[60, 70, 80][rng.nextInt(3)];
      final int p2 = 100 - p1;
      final int d1 = rng.nextInt(3) + 2;
      final int d2 = rng.nextInt(4) + 5;
      final double res = (p1 * d1 + p2 * d2) / 10000.0;
      return _pack(
        subjectCode: 'TOAN',
        chapter: 'Xác suất Bayes',
        diffLabel: diffLabel,
        idSuffix: 'xs_${p1}_${d1}_${d2}_$variant',
        prompt:
            'Dây chuyền I chiếm $p1% sản lượng (lỗi $d1%), dây chuyền II chiếm $p2% (lỗi $d2%). Chọn ngẫu nhiên 1 sản phẩm, xác suất gặp sản phẩm lỗi là:',
        rawOptions: <String>[
          res.toStringAsFixed(4),
          ((d1 + d2) / 100.0).toStringAsFixed(4),
          ((p1 * d1) / 10000.0).toStringAsFixed(4),
          ((d1 + d2) / 200.0).toStringAsFixed(4),
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    } else {
      final int m = rng.nextInt(4) + 2;
      final int c = rng.nextInt(7) + 1;
      final int xCt = 2 * m;
      final int yCt = xCt * xCt * xCt - 3 * m * xCt * xCt + c;
      return _pack(
        subjectCode: 'TOAN',
        chapter: 'Đạo hàm & Cực trị',
        diffLabel: diffLabel,
        idSuffix: 'ct_${m}_${c}_$variant',
        prompt:
            'Giá trị cực tiểu y_CT của hàm số bậc ba y = x³ - ${3 * m}x² + $c bằng:',
        rawOptions: <String>['$yCt', '$c', '$xCt', '${-yCt}'],
        rng: rng,
        keepIndexZero: keepZero,
      );
    }
  }

  static CafeBossQuestionSpec _buildPhysics(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    final int subType = variant % 3;
    if (subType == 0) {
      final double bT = const <double>[0.2, 0.4, 0.5, 0.8][rng.nextInt(4)];
      final int areaCm2 = const <int>[200, 400, 500, 800][rng.nextInt(4)];
      final int turns = rng.nextInt(4) * 50 + 100;
      final double fluxMwb = bT * (areaCm2 / 10000.0) * turns * 1000.0;
      return _pack(
        subjectCode: 'VAT_LY',
        chapter: 'Cảm ứng điện từ',
        diffLabel: diffLabel,
        idSuffix: 'em_${bT}_${areaCm2}_${turns}_$variant',
        prompt:
            'Khung dây gồm $turns vòng, diện tích $areaCm2 cm² đặt vuông góc từ trường B = $bT T. Từ thông qua khung bằng:',
        rawOptions: <String>[
          '${fluxMwb.toStringAsFixed(0)} mWb',
          '${(fluxMwb / 10).toStringAsFixed(0)} mWb',
          '${(fluxMwb * 10).toStringAsFixed(0)} mWb',
          '${(bT * areaCm2).toStringAsFixed(0)} mWb',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    } else if (subType == 1) {
      final int t1 = const <int>[27, 47, 77, 127][rng.nextInt(4)];
      final int t1K = t1 + 273;
      final int t2K = t1K * 2;
      final int t2C = t2K - 273;
      final double p1 = const <double>[1.2, 1.5, 2.0, 2.5][rng.nextInt(4)];
      return _pack(
        subjectCode: 'VAT_LY',
        chapter: 'Khí lý tưởng',
        diffLabel: diffLabel,
        idSuffix: 'gas_${t1}_${p1}_$variant',
        prompt:
            'Bình kín chứa khí lý tưởng ở $t1°C và áp suất $p1 atm. Đun nóng đẳng tích lên $t2C°C thì áp suất khí bằng:',
        rawOptions: <String>[
          '${(p1 * 2).toStringAsFixed(1)} atm',
          '${(p1 * (t2C / t1)).toStringAsFixed(1)} atm',
          '${p1.toStringAsFixed(1)} atm',
          '${(p1 * 4).toStringAsFixed(1)} atm',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    } else {
      final int v = const <int>[120, 180, 240, 300][rng.nextInt(4)];
      final int f = const <int>[15, 20, 30, 60][rng.nextInt(4)];
      final int lam = v ~/ f;
      return _pack(
        subjectCode: 'VAT_LY',
        chapter: 'Sóng cơ & Giao thoa',
        diffLabel: diffLabel,
        idSuffix: 'wave_${v}_${f}_$variant',
        prompt:
            'Một sóng cơ truyền với tốc độ $v cm/s và tần số f = $f Hz. Bước sóng λ bằng:',
        rawOptions: <String>[
          '$lam cm',
          '${lam * 2} cm',
          '${v + f} cm',
          '${(v / (f * 2)).toStringAsFixed(1)} cm',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    }
  }

  static CafeBossQuestionSpec _buildChemistry(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    final int subType = variant % 3;
    if (subType == 0) {
      const List<(String, double, String, double)> pairs =
          <(String, double, String, double)>[
        ('Zn²⁺/Zn', -0.76, 'Cu²⁺/Cu', 0.34),
        ('Fe²⁺/Fe', -0.44, 'Ag⁺/Ag', 0.80),
        ('Zn²⁺/Zn', -0.76, 'Ag⁺/Ag', 0.80),
        ('Mg²⁺/Mg', -2.37, 'Cu²⁺/Cu', 0.34),
        ('Al³⁺/Al', -1.66, 'Fe²⁺/Fe', -0.44),
        ('Ni²⁺/Ni', -0.26, 'Ag⁺/Ag', 0.80),
      ];
      final (String aLbl, double eA, String cLbl, double eC) =
          pairs[rng.nextInt(pairs.length)];
      final double ePin = eC - eA;
      return _pack(
        subjectCode: 'HOA_HOC',
        chapter: 'Pin điện - Điện phân',
        diffLabel: diffLabel,
        idSuffix: 'pin_${aLbl.hashCode}_${ePin.toStringAsFixed(2)}_$variant',
        prompt:
            'Ở 25°C, ghép hai điện cực chuẩn $aLbl (E° = ${eA.toStringAsFixed(2)} V) và $cLbl (E° = +${eC.toStringAsFixed(2)} V) thành pin Galvani. E°_pin bằng:',
        rawOptions: <String>[
          '${ePin.toStringAsFixed(2)} V',
          '${(eC + eA).abs().toStringAsFixed(2)} V',
          '${(-ePin).toStringAsFixed(2)} V',
          '${(ePin / 2).toStringAsFixed(2)} V',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    } else if (subType == 1) {
      final double mol = const <double>[0.1, 0.15, 0.2, 0.25, 0.3][rng.nextInt(5)];
      final double mIn = (mol * 88 * 10).round() / 10.0;
      final double mSalt = (mol * 82 * 10).round() / 10.0;
      return _pack(
        subjectCode: 'HOA_HOC',
        chapter: 'Ester - Xà phòng hóa',
        diffLabel: diffLabel,
        idSuffix: 'est_${mIn}_$variant',
        prompt:
            'Đun nóng hoàn toàn $mIn gam ethyl acetate (CH₃COOC₂H₅, M = 88) với NaOH vừa đủ, thu được lượng muối CH₃COONa (M = 82) là:',
        rawOptions: <String>[
          '${mSalt.toStringAsFixed(1)} gam',
          '${(mIn + mol * 40).toStringAsFixed(1)} gam',
          '${(mSalt / 2).toStringAsFixed(1)} gam',
          '${(mol * 60).toStringAsFixed(1)} gam',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    } else {
      final double iAmp = const <double>[2.0, 2.5, 4.0, 5.0][rng.nextInt(4)];
      final int tSec = const <int>[965, 1930, 3860, 4825][rng.nextInt(4)];
      final double mCu = (64.0 * iAmp * tSec) / (2.0 * 96500.0);
      return _pack(
        subjectCode: 'HOA_HOC',
        chapter: 'Pin điện - Điện phân',
        diffLabel: diffLabel,
        idSuffix: 'faraday_${iAmp}_${tSec}_$variant',
        prompt:
            'Điện phân dung dịch CuSO₄ dư bằng điện cực trơ với I = ${iAmp.toStringAsFixed(1)} A trong t = $tSec s (F = 96500). Khối lượng Cu (M = 64) bám lên cathode là:',
        rawOptions: <String>[
          '${mCu.toStringAsFixed(2)} gam',
          '${(mCu * 2).toStringAsFixed(2)} gam',
          '${(mCu / 2).toStringAsFixed(2)} gam',
          '${(mCu + 1.6).toStringAsFixed(2)} gam',
        ],
        rng: rng,
        keepIndexZero: keepZero,
      );
    }
  }

  static CafeBossQuestionSpec _buildBiology(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    final int nNu = const <int>[1200, 1800, 2400, 3000][rng.nextInt(4)];
    final int pctA = const <int>[20, 24, 28, 30][rng.nextInt(4)];
    final int countG = (nNu * (50 - pctA)) ~/ 100;
    return _pack(
      subjectCode: 'SINH_HOC',
      chapter: 'Di truyền phân tử',
      diffLabel: diffLabel,
      idSuffix: 'adn_${nNu}_${pctA}_$variant',
      prompt:
          'Một gen dài gồm tổng cộng $nNu nucleotit có tỷ lệ loại A = $pctA%. Số nucleotit loại G của gen đó bằng:',
      rawOptions: <String>[
        '$countG',
        '${(nNu * pctA) ~/ 100}',
        '${countG * 2}',
        '${nNu ~/ 4}',
      ],
      rng: rng,
      keepIndexZero: keepZero,
    );
  }

  static CafeBossQuestionSpec _buildLiterature(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    const List<(String, String, String)> bank = <(String, String, String)>[
      ('Ẩn dụ', 'lấy sự vật này gọi tên sự vật khác dựa trên nét tương đồng', 'Hoán dụ'),
      ('Hoán dụ', 'lấy bộ phận chỉ toàn thể hoặc vật chứa chỉ vật bị chứa (gần gũi)', 'Ẩn dụ'),
      ('Điệp ngữ', 'lặp lại từ ngữ nhằm nhấn mạnh cảm xúc và tạo nhịp điệu', 'Chơi chữ'),
      ('Nói mỉa', 'biểu đạt ngược lại hàm ý nhằm phê phán kín đáo trong văn nghị luận', 'Liệt kê'),
    ];
    final (String ans, String defVi, String d1) = bank[variant % bank.length];
    return _pack(
      subjectCode: 'NGU_VAN',
      chapter: 'Đọc hiểu & Biện pháp tu từ',
      diffLabel: diffLabel,
      idSuffix: 'van_${variant}_${rng.nextInt(999)}',
      prompt:
          '[Câu #$variant] Biện pháp tu từ nào dùng cơ chế "$defVi" để tăng sức gợi hình trong văn bản nghị luận?',
      rawOptions: <String>[ans, d1, 'Nhân hóa', 'So sánh ngang bằng'],
      rng: rng,
      keepIndexZero: keepZero,
    );
  }

  static CafeBossQuestionSpec _buildHistory(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    const List<(String, String, String)> bank = <(String, String, String)>[
      ('1973 (Hiệp định Paris)', 'buộc Mỹ rút quân viễn chinh khỏi miền Nam Việt Nam', '1954 (Hiệp định Giơ-ne-vơ)'),
      ('1975 (Chiến dịch Hồ Chí Minh)', 'giải phóng hoàn toàn miền Nam, thống nhất đất nước', '1968 (Tổng tiến công Mậu Thân)'),
      ('1986 (Đại hội VI)', 'khởi xướng đường lối Đổi mới toàn diện đất nước', '1976 (Đại hội IV)'),
      ('1995', 'Việt Nam chính thức gia nhập ASEAN và bình thường hóa quan hệ với Hoa Kỳ', '1991'),
    ];
    final (String ans, String ev, String d1) = bank[variant % bank.length];
    return _pack(
      subjectCode: 'LICH_SU',
      chapter: 'Lịch sử Việt Nam hiện đại',
      diffLabel: diffLabel,
      idSuffix: 'su_${variant}_${rng.nextInt(999)}',
      prompt: '[Tư liệu #$variant] Sự kiện nào gắn trực tiếp với bước ngoặt "$ev"?',
      rawOptions: <String>[ans, d1, '1945 (Cách mạng tháng Tám)', '2007 (Gia nhập WTO)'],
      rng: rng,
      keepIndexZero: keepZero,
    );
  }

  static CafeBossQuestionSpec _buildGeography(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    final int p2020 = rng.nextInt(200) + 300;
    final int p2025 = p2020 + rng.nextInt(120) + 60;
    final double growthPct = ((p2025 - p2020) / p2020) * 100.0;
    return _pack(
      subjectCode: 'DIA_LY',
      chapter: 'Kinh tế vùng & Bảng số liệu',
      diffLabel: diffLabel,
      idSuffix: 'dia_${p2020}_${p2025}_$variant',
      prompt:
          'Sản lượng điện của một vùng kinh tế tăng từ $p2020 tỷ kWh lên $p2025 tỷ kWh. Tốc độ tăng trưởng giai đoạn này là:',
      rawOptions: <String>[
        '+${growthPct.toStringAsFixed(1)}%',
        '+${(growthPct * 0.5).toStringAsFixed(1)}%',
        '+${((p2025 / p2020) * 100).toStringAsFixed(1)}%',
        '+${(p2025 - p2020)}%',
      ],
      rng: rng,
      keepIndexZero: keepZero,
    );
  }

  static CafeBossQuestionSpec _buildInformatics(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    final int powN = rng.nextInt(7) + 8; // 8..14
    final int size = 1 << powN;
    return _pack(
      subjectCode: 'TIN_HOC',
      chapter: 'Thuật toán & CSDL SQL',
      diffLabel: diffLabel,
      idSuffix: 'tin_${powN}_$variant',
      prompt:
          'Tìm kiếm nhị phân trên mảng đã sắp xếp gồm $size phần tử cần tối đa khoảng bao nhiêu phép so sánh?',
      rawOptions: <String>[
        '${powN + 1}',
        '$size',
        '${size ~/ 2}',
        '${powN * 10}',
      ],
      rng: rng,
      keepIndexZero: keepZero,
    );
  }

  static CafeBossQuestionSpec _buildEnglish(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    const List<(String, String, String, String, String)> bank =
        <(String, String, String, String, String)>[
      ('Hardly had', '____ the bell rung when the students rushed into the science lab.', 'Hardly did', 'No sooner had', 'Scarcely the'),
      ('despite', 'She stayed focused on solving the calculus problem ____ the noisy cafe.', 'although', 'because', 'even though'),
      ('which', 'He mastered the Faraday law, ____ helped him defeat the Physics Boss quickly.', 'that', 'what', 'who'),
      ('having completed', '____ all ten revision modules, Minh earned the highest streak badge.', 'have completed', 'to completing', 'was completed'),
    ];
    final (String ans, String sent, String d1, String d2, String d3) =
        bank[variant % bank.length];
    return _pack(
      subjectCode: 'TIENG_ANH',
      chapter: 'Ngữ pháp & Đọc hiểu',
      diffLabel: diffLabel,
      idSuffix: 'en_${variant}_${rng.nextInt(999)}',
      prompt: 'Choose the best option (#$variant): $sent',
      rawOptions: <String>[ans, d1, d2, d3],
      rng: rng,
      keepIndexZero: keepZero,
    );
  }

  static CafeBossQuestionSpec _buildGdktPl(
    math.Random rng,
    String diffLabel,
    int variant,
    bool keepZero,
  ) {
    final int pct = const <int>[10, 15, 20, 25][rng.nextInt(4)];
    final int salary = const <int>[12, 16, 20, 24][rng.nextInt(4)];
    final double saved = salary * pct / 100.0;
    return _pack(
      subjectCode: 'GDKT_PL',
      chapter: 'Kinh tế thị trường & Pháp luật',
      diffLabel: diffLabel,
      idSuffix: 'pl_${salary}_${pct}_$variant',
      prompt:
          'Một hộ gia đình thu nhập $salary triệu đồng/tháng và trích quỹ dự phòng $pct%. Khoản dự phòng mỗi tháng là:',
      rawOptions: <String>[
        '${saved.toStringAsFixed(1)} triệu',
        '${(saved * 2).toStringAsFixed(1)} triệu',
        '${(salary - saved).toStringAsFixed(1)} triệu',
        '${(saved * 0.5).toStringAsFixed(1)} triệu',
      ],
      rng: rng,
      keepIndexZero: keepZero,
    );
  }
}

/// Bộ gọi Backend `/v1/exams/generate-practice` sinh batch 10 câu hỏi AI thời gian thực.
class BossRemoteApiService {
  const BossRemoteApiService._();

  static Future<List<CafeBossQuestionSpec>> fetchRemoteBatch({
    required String subjectCode,
    required int bossLevel,
    required List<String> excludeQuestionIds,
    String gradeLevel = 'Lớp 12',
    int questionCount = 10,
  }) async {
    if (kIsWeb) {
      return <CafeBossQuestionSpec>[];
    }
    final String base = PersonalApiClient.effectiveBaseUrlString.trim();
    if (base.isEmpty) {
      return <CafeBossQuestionSpec>[];
    }
    final Uri uri = Uri.parse(base).resolve('/v1/exams/generate-practice');
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      req.add(
        utf8.encode(
          jsonEncode(<String, dynamic>{
            'subjectCode': subjectCode.trim().toUpperCase(),
            'gradeLevel': gradeLevel,
            'bossLevel': bossLevel,
            'questionCount': questionCount,
            'excludeQuestionIds': excludeQuestionIds,
            'mcqOnly': true,
            'includeSolutionForPractice': true,
          }),
        ),
      );
      final HttpClientResponse resp =
          await req.close().timeout(const Duration(seconds: 12));
      final String bodyStr = await resp.transform(utf8.decoder).join();
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        return <CafeBossQuestionSpec>[];
      }
      final Object? decoded = jsonDecode(bodyStr);
      if (decoded is! Map<String, dynamic>) {
        return <CafeBossQuestionSpec>[];
      }
      final String bundleScope = (decoded['scopeBadgeVi'] ??
              decoded['data']?['scopeBadgeVi'] ??
              '')
          .toString()
          .trim();
      final List<dynamic> rawQs = (decoded['questions'] as List<dynamic>?) ??
          (decoded['data']?['questions'] as List<dynamic>?) ??
          const <dynamic>[];
      final List<CafeBossQuestionSpec> parsed = <CafeBossQuestionSpec>[];
      for (final dynamic item in rawQs) {
        if (item is! Map) continue;
        final CafeBossQuestionSpec? spec = CafeBossQuestionSpec.tryFromApiJson(
          item.cast<String, dynamic>(),
          fallbackSubject: subjectCode,
          fallbackScopeBadge: bundleScope,
        );
        if (spec != null && !excludeQuestionIds.contains(spec.questionId)) {
          parsed.add(spec);
        }
      }
      return parsed;
    } catch (_) {
      return <CafeBossQuestionSpec>[];
    } finally {
      client.close(force: true);
    }
  }
}

/// Quản lý kho câu hỏi trận Boss không lặp (`askedQuestionIds`) + tự động prefetch batch 10 câu khi `< 3` câu.
class BossQuestionPoolController {
  BossQuestionPoolController({
    required String subjectCode,
    int bossLevel = 1,
    BossBatchFetcher? batchFetcher,
    this.forceFirstIndexZeroForTest = false,
  })  : _subjectCode = subjectCode.trim().toUpperCase(),
        _bossLevel = bossLevel,
        _batchFetcher = batchFetcher ?? _defaultBatchFetcher;

  String _subjectCode;
  int _bossLevel;
  final BossBatchFetcher _batchFetcher;
  final bool forceFirstIndexZeroForTest;

  final Set<String> askedQuestionIds = <String>{};
  final List<CafeBossQuestionSpec> _pool = <CafeBossQuestionSpec>[];
  CafeBossQuestionSpec? _current;
  bool isPrefetching = false;
  int prefetchCallCount = 0;
  int _batchSeed = 1;
  bool _initialRemoteRequested = false;

  static Future<List<CafeBossQuestionSpec>> _defaultBatchFetcher({
    required String subjectCode,
    required int bossLevel,
    required List<String> excludeQuestionIds,
  }) =>
      BossRemoteApiService.fetchRemoteBatch(
        subjectCode: subjectCode,
        bossLevel: bossLevel,
        excludeQuestionIds: excludeQuestionIds,
        questionCount: 10,
      );

  String get subjectCode => _subjectCode;

  List<CafeBossQuestionSpec> get unaskedPool => _pool
      .where((CafeBossQuestionSpec q) => !askedQuestionIds.contains(q.questionId))
      .toList(growable: false);

  int get remainingUnaskedCount => unaskedPool.length;

  CafeBossQuestionSpec get currentQuestion {
    if (_current == null) {
      if (unaskedPool.isEmpty) {
        _ensurePoolHasAtLeast(10);
      }
      _current = unaskedPool.first;
    }
    return _current!;
  }

  void ensureInitialRemoteLoad({VoidCallback? onUpdated}) {
    if (_initialRemoteRequested) return;
    _initialRemoteRequested = true;
    unawaited(_prefetchBatch10(onBatchArrived: onUpdated));
  }

  void _ensurePoolHasAtLeast(int minUnasked) {
    final List<CafeBossQuestionSpec> curUnasked = unaskedPool;
    if (curUnasked.length >= minUnasked) return;
    final Set<String> existing = <String>{
      ...askedQuestionIds,
      ..._pool.map((CafeBossQuestionSpec q) => q.questionId),
    };
    final List<CafeBossQuestionSpec> generated =
        BossDynamicSynthesisEngine.generateBatch(
      subjectCode: _subjectCode,
      count: 10,
      bossLevel: _bossLevel,
      excludeIds: existing,
      seed: ++_batchSeed,
      forceFirstQuestionIndexZero: forceFirstIndexZeroForTest && _pool.isEmpty,
    );
    _pool.addAll(generated);
  }

  void switchSubject(
    String nextSubjectCode, {
    int? bossLevel,
    VoidCallback? onBatchArrived,
  }) {
    final String clean = nextSubjectCode.trim().toUpperCase();
    _subjectCode = clean;
    if (bossLevel != null) _bossLevel = bossLevel;
    _pool.removeWhere((CafeBossQuestionSpec q) => q.subjectCode != clean);
    _initialRemoteRequested = false;
    if (unaskedPool.isEmpty) {
      _ensurePoolHasAtLeast(10);
    }
    _current = unaskedPool.first;
    ensureInitialRemoteLoad(onUpdated: onBatchArrived);
  }

  CafeBossQuestionSpec advanceToNextQuestion({VoidCallback? onBatchArrived}) {
    final CafeBossQuestionSpec cur = currentQuestion;
    askedQuestionIds.add(cur.questionId);
    _pool.removeWhere(
      (CafeBossQuestionSpec q) => askedQuestionIds.contains(q.questionId),
    );

    // Nếu số câu chưa hỏi còn < 3, gọi ngầm API sinh thêm batch 10 câu ngay lập tức!
    if (remainingUnaskedCount < 3) {
      unawaited(_prefetchBatch10(onBatchArrived: onBatchArrived));
    }
    // Luôn bảo đảm UI tức thời có câu mới khác ID ngay cả khi API đang chạy ngầm
    if (remainingUnaskedCount == 0) {
      _ensurePoolHasAtLeast(10);
    }
    _current = unaskedPool.first;
    return _current!;
  }

  Future<void> _prefetchBatch10({VoidCallback? onBatchArrived}) async {
    if (isPrefetching) return;
    isPrefetching = true;
    prefetchCallCount += 1;
    final String requestedSubject = _subjectCode;
    try {
      final List<CafeBossQuestionSpec> incoming = await _batchFetcher(
        subjectCode: requestedSubject,
        bossLevel: _bossLevel,
        excludeQuestionIds: askedQuestionIds.toList(growable: false),
      );
      if (_subjectCode != requestedSubject || incoming.isEmpty) {
        return;
      }
      final Set<String> knownIds = <String>{
        ...askedQuestionIds,
        ..._pool
            .where((CafeBossQuestionSpec q) => q.isAiGenerated)
            .map((CafeBossQuestionSpec q) => q.questionId),
      };
      final List<CafeBossQuestionSpec> fresh = incoming
          .where((CafeBossQuestionSpec q) => !knownIds.contains(q.questionId))
          .toList(growable: false);
      if (fresh.isNotEmpty) {
        // Thay thế kho dự phòng offline bằng batch AI thật (hoặc nối tiếp sau các câu AI chưa hỏi),
        // giúp đếm remainingUnaskedCount < 3 chính xác theo lô AI vừa nạp!
        final List<CafeBossQuestionSpec> existingAi = _pool
            .where((CafeBossQuestionSpec q) =>
                q.isAiGenerated && !askedQuestionIds.contains(q.questionId))
            .toList(growable: false);
        _pool
          ..clear()
          ..addAll(existingAi)
          ..addAll(fresh);
        if (_current == null || !_current!.isAiGenerated) {
          _current = unaskedPool.first;
        }
        onBatchArrived?.call();
      }
    } catch (_) {
      // Nếu mất mạng: bộ tổng hợp động đã có sẵn trong _pool
    } finally {
      isPrefetching = false;
    }
  }
}
