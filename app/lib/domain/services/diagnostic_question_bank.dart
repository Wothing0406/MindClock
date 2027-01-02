import 'dart:math';

import '../game/solo_training_question_bank.dart';
import '../models/learning_progress_models.dart';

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
    this.difficultyLabelVi = '',
    this.examPart = 1,
    this.examPartLabelVi = 'PHẦN I · Trắc nghiệm 4 phương án',
    this.questionFormat = 'mcq',
    this.isReviewTopic = false,
    this.statements = const <DiagnosticStatement>[],
    this.shortAnswerCanonical = '',
    this.acceptedAnswers = const <String>[],
    this.shortAnswerUnitHintVi = '',
    this.numericTrapsVi = const <String, String>{},
    this.contextPassageVi = '',
    this.howToFixApproachVi = '',
    this.sourceLabelVi = '',
    this.hasSolutionRevealed = true,
    this.diagramKind,
    this.diagramTitleVi,
    this.diagramParams,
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

  final List<String> optionMisconceptionsVi;
  final String stepByStepFixVi;
  final String keyFormulaVi;
  final int difficultyBand;
  final String difficultyLabelVi;

  final int examPart;
  final String examPartLabelVi;
  final String questionFormat; // 'mcq' | 'true_false_4' | 'short_answer'
  final bool isReviewTopic;

  final List<DiagnosticStatement> statements;

  final String shortAnswerCanonical;
  final List<String> acceptedAnswers;
  final String shortAnswerUnitHintVi;
  final Map<String, String> numericTrapsVi;

  final String contextPassageVi;

  final String howToFixApproachVi;

  final String sourceLabelVi;

  final bool hasSolutionRevealed;
  final String? diagramKind;
  final String? diagramTitleVi;
  final Map<String, dynamic>? diagramParams;

  static String cleanStudentUiText(String raw) {
    String txt = raw.trim();
    if (txt.isEmpty) return '';
    final List<RegExp> patterns = <RegExp>[
      RegExp(r'Nguồn\s*:[^·\n]+', caseSensitive: false),
      RegExp(r'Gemini[^·\n)]*', caseSensitive: false),
      RegExp(r'Khuôn\s*mẫu[^·\n)]*', caseSensitive: false),
      RegExp(r'VNHSGE[-A-Za-z0-9_]*', caseSensitive: false),
      RegExp(
          r'(?:Chuẩn\s*)?(?:QĐ\s*764|764/QĐ(?:-BGDĐT)?|GDPT\s*2018|Chuẩn\s*Đề\s*Mới)',
          caseSensitive: false),
      RegExp(
          r'\b(?:MULTIPLE_CHOICE|MULTIPLE CHOICE|TRUE_FALSE_4|TRUE_FALSE|SHORT_ANSWER)\b',
          caseSensitive: false),
      RegExp(r'Bậc\s*\d\s*/\s*\d\s*[·:-]?\s*', caseSensitive: false),
      RegExp(r'\bLv\.?\s*\d+\b', caseSensitive: false),
      RegExp(r'\bBoss\s*(?:Cấp\s*\d+)?\b', caseSensitive: false),
      RegExp(
          r'^\s*\[[^\]]*(?:thực\s*tiễn|ôn\s*tập|điểm|cấp\s*độ|lv\.)[^\]]*\]\s*',
          caseSensitive: false),
      RegExp(
          r'\(?\s*(?:viết\s*gọn\s*)?(?:tối\s*đa|<=|≤)\s*4\s*ký\s*tự\s*\)?',
          caseSensitive: false),
      RegExp(
          r'\b(?:Nhận\s*biết|Thông\s*hiểu|Vận\s*dụng\s*cao|Vận\s*dụng)\b(?:\s*[–-]\s*(?:Nhận\s*biết|Thông\s*hiểu|Vận\s*dụng\s*cao|Vận\s*dụng))?',
          caseSensitive: false),
    ];
    for (final RegExp pat in patterns) {
      txt = txt.replaceAll(pat, '');
    }
    for (int i = 0; i < 4; i++) {
      txt = txt.replaceAll(
        RegExp(
          r'\s*\([^()]*(?:điểm|bám sát|tuần học|phần\s+[i123]|gemini|vnhsge|khuôn\s*mẫu)[^()]*\)',
          caseSensitive: false,
        ),
        '',
      );
      txt = txt.replaceAll(RegExp(r'\(\s*[·,–-]?\s*\)'), '');
    }
    txt = txt.replaceAll(RegExp(r'(?:\s*[·•–-]\s*){2,}'), ' · ');
    txt = txt.replaceAll(RegExp(r'^[ ·•–,-]+|[ ·•–,-]+$'), '');
    txt = txt.replaceAll(RegExp(r'[^\S\n]{2,}'), ' ');
    return txt.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  String get cleanPartHeaderVi {
    if (questionFormat == 'true_false_4' || examPart == 2) {
      return 'PHẦN II · ĐÚNG / SAI 4 Ý';
    }
    if (questionFormat == 'short_answer' || examPart == 3) {
      return 'PHẦN III · ĐIỀN ĐÁP SỐ';
    }
    return 'PHẦN I · CHỌN 1 ĐÁP ÁN';
  }

  String get cleanTopicHeaderVi {
    String clean = cleanStudentUiText(topicTitleVi);
    clean = clean.replaceFirst(
      RegExp(r'^Chuyên\s*đề\s*:\s*', caseSensitive: false),
      '',
    );
    return clean.isEmpty ? 'Bài tập trọng tâm' : clean;
  }

  static String _toPureTex(String raw) {
    String txt = raw.trim();
    if (txt.isEmpty) return '';
    if (txt.startsWith(r'$') && txt.endsWith(r'$') && txt.length >= 2) {
      txt = txt.substring(1, txt.length - 1).trim();
    }
    txt = txt
        .replaceAllMapped(
          RegExp(r'(\d+(?:[.,]\d+)?)\s*√\s*\(([^)]+)\)'),
          (Match m) => '${m.group(1)}\\sqrt{${m.group(2)}}',
        )
        .replaceAllMapped(
          RegExp(r'([a-zA-Z0-9]*)\s*√\s*([a-zA-Z0-9]+)'),
          (Match m) => '${m.group(1)}\\sqrt{${m.group(2)}}',
        )
        .replaceAll('π', r'\pi ')
        .replaceAll('²', '^2')
        .replaceAll('³', '^3')
        .replaceAll('₀', '_0')
        .replaceAll('₁', '_1')
        .replaceAll('₂', '_2')
        .replaceAll('₃', '_3')
        .replaceAll('⊥', r'\perp ')
        .replaceAll('∞', r'\infty')
        .replaceAll('ω', r'\omega ')
        .replaceAll(';', r';\,');
    txt = txt.replaceAllMapped(
      RegExp(r'\s*(m\^2|cm\^2|m\^3|cm\^3|m|cm|dm|rad/s)\b'),
      (Match m) {
        final String u = m.group(1)!;
        if (u.contains('^')) {
          final List<String> sp = u.split('^');
          return '\\text{ ${sp[0]}}^${sp[1]}';
        }
        return '\\text{ $u}';
      },
    );
    return txt.trim();
  }

  static const Set<String> _physicsOnlyDiagrams = <String>{
    'pv_diagram',
    'heating_curve',
    'magnetic_loop',
    'wave_circuit',
    'harmonic_wave',
    'rlc_vector_diagram',
    'dc_circuit',
  };

  static const Set<String> _chemOnlyDiagrams = <String>{
    'electrochem_cell',
    'chem_reaction_card',
  };

  static const Set<String> _mathOnlyDiagrams = <String>{
    'cylinder_cone',
    'space_pyramid',
    'space_oxyz',
    'function_graph',
    'variation_table',
    'integral_area',
    'shaded_region',
    'solid_cross_section',
  };

  static const Set<String> _supportedDiagrams = <String>{
    ..._physicsOnlyDiagrams,
    ..._chemOnlyDiagrams,
    ..._mathOnlyDiagrams,
    'three_phase_circuit',
    'ph_scale_bar',
    'bar_chart',
  };

  static bool isDiagramAllowedForSubject(String kind, String subjectCode) {
    if (!_supportedDiagrams.contains(kind)) return false;
    final String subj = DiagnosticQuestionBank.normalizeSubjectCode(subjectCode);
    if (subj.isEmpty) return true;
    if (_physicsOnlyDiagrams.contains(kind)) return subj == 'VAT_LY';
    if (_chemOnlyDiagrams.contains(kind)) return subj == 'HOA_HOC';
    if (_mathOnlyDiagrams.contains(kind)) return subj == 'TOAN';
    if (kind == 'three_phase_circuit') {
      return subj == 'CONG_NGHE_CN' || subj == 'VAT_LY';
    }
    if (kind == 'ph_scale_bar') {
      return subj == 'CONG_NGHE_NN' || subj == 'HOA_HOC' || subj == 'SINH_HOC';
    }
    if (kind == 'bar_chart') {
      return const <String>{
        'TOAN',
        'DIA_LY',
        'LICH_SU',
        'GDKT_PL',
        'SINH_HOC',
        'CONG_NGHE_NN',
        'CONG_NGHE_CN',
      }.contains(subj);
    }
    return false;
  }

  static String _stripTrailingPunct(String raw) =>
      raw.trim().replaceAll(RegExp(r'[,.;:!?]+$'), '').trim();

  static double _parseCoeffValue(String? raw, {bool defaultOne = false}) {
    if (raw == null) return defaultOne ? 1.0 : 0.0;
    final String s = raw
        .trim()
        .replaceAll(' ', '')
        .replaceAll('−', '-')
        .replaceAll(',', '.')
        .replaceAll(r'\dfrac', r'\frac');
    if (s.isEmpty || s == '+') return defaultOne ? 1.0 : 0.0;
    if (s == '-') return defaultOne ? -1.0 : 0.0;
    final RegExpMatch? fracM = RegExp(
      r'^([-+]?)\\frac\{([-+]?\d+(?:\.\d+)?)\}\{([-+]?\d+(?:\.\d+)?)\}$',
    ).firstMatch(s);
    if (fracM != null) {
      final double sign = fracM.group(1) == '-' ? -1.0 : 1.0;
      final double? numV = double.tryParse(fracM.group(2)!);
      final double? denV = double.tryParse(fracM.group(3)!);
      if (numV != null && denV != null && denV.abs() > 1e-9) {
        return sign * (numV / denV);
      }
    }
    final RegExpMatch? slashM =
        RegExp(r'^([-+]?\d+(?:\.\d+)?)/([-+]?\d+(?:\.\d+)?)$').firstMatch(s);
    if (slashM != null) {
      final double? numV = double.tryParse(slashM.group(1)!);
      final double? denV = double.tryParse(slashM.group(2)!);
      if (numV != null && denV != null && denV.abs() > 1e-9) {
        return numV / denV;
      }
    }
    return double.tryParse(s) ?? (defaultOne ? 1.0 : 0.0);
  }

  static String _fmtNumClean(double v) {
    final double r = (v * 100).round() / 100.0;
    if (r == r.roundToDouble()) return r.toInt().toString();
    return r.toString();
  }

  static ({double phaseRad, String phaseTex}) _parsePhaseRadians(String argRaw) {
    final String compact = argRaw
        .replaceAll(' ', '')
        .replaceAll(r'$', '')
        .replaceAll('−', '-')
        .replaceAll(r'\dfrac', r'\frac')
        .replaceAll('π', r'\pi');
    final RegExpMatch? afterT =
        RegExp(r't([+-].+)$', caseSensitive: false).firstMatch(compact);
    if (afterT == null) return (phaseRad: 0.0, phaseTex: '');
    final String p = afterT.group(1)!;
    final RegExpMatch? fPi =
        RegExp(r'^([-+])\\frac\{(\d*(?:\.\d+)?)\\pi\}\{(\d+(?:\.\d+)?)\}$')
            .firstMatch(p);
    if (fPi != null) {
      final double sign = fPi.group(1) == '-' ? -1.0 : 1.0;
      final double numV = (fPi.group(2) ?? '').isNotEmpty
          ? (double.tryParse(fPi.group(2)!) ?? 1.0)
          : 1.0;
      final double denV = double.tryParse(fPi.group(3)!) ?? 1.0;
      if (denV > 0) {
        final String kStr = numV == 1.0 ? '' : _fmtNumClean(numV);
        return (
          phaseRad: sign * (numV / denV) * pi,
          phaseTex: '${sign < 0 ? '-' : ''}\\frac{$kStr\\pi}{${_fmtNumClean(denV)}}',
        );
      }
    }
    final RegExpMatch? sPi =
        RegExp(r'^([-+])(\d*(?:\.\d+)?)\\pi(?:/(\d+(?:\.\d+)?))?$').firstMatch(p);
    if (sPi != null) {
      final double sign = sPi.group(1) == '-' ? -1.0 : 1.0;
      final double numV = (sPi.group(2) ?? '').isNotEmpty
          ? (double.tryParse(sPi.group(2)!) ?? 1.0)
          : 1.0;
      final double denV = (sPi.group(3) ?? '').isNotEmpty
          ? (double.tryParse(sPi.group(3)!) ?? 1.0)
          : 1.0;
      if (denV > 0) {
        final String kStr = numV == 1.0 ? '' : _fmtNumClean(numV);
        final String tex = denV == 1.0
            ? '${sign < 0 ? '-' : ''}$kStr\\pi'
            : '${sign < 0 ? '-' : ''}\\frac{$kStr\\pi}{${_fmtNumClean(denV)}}';
        return (phaseRad: sign * (numV / denV) * pi, phaseTex: tex);
      }
    }
    return (phaseRad: 0.0, phaseTex: '');
  }

  static List<({String metal, double potential})> _parseElectrochemPairs(String raw) {
    final String cleaned = raw
        .replaceAll('−', '-')
        .replaceAll('{,}', '.')
        .replaceAllMapped(RegExp(r'\\text\{([^}]*)\}'), (Match m) => m.group(1) ?? '')
        .replaceAllMapped(RegExp(r'\\mathrm\{([^}]*)\}'), (Match m) => m.group(1) ?? '')
        .replaceAll(RegExp(r'\^\{\s*\\circ\s*\}|\^\\circ|°'), '°')
        .replaceAll(r'$', '');
    final List<({String metal, double potential})> out = <({String metal, double potential})>[];
    final Set<String> seen = <String>{};
    void addPair(String metal, String valRaw) {
      final double? pot = double.tryParse(valRaw.replaceAll(',', '.'));
      if (pot == null || seen.contains(metal)) return;
      seen.add(metal);
      out.add((metal: metal, potential: pot));
    }
    for (final RegExpMatch m in RegExp(
      r'E°?\s*\(\s*([A-Z][a-z]?)[^)]*/\s*[A-Z][a-z]?\s*\)\s*=\s*([+\-]?\d+(?:[.,]\d+)?)\s*V',
    ).allMatches(cleaned)) {
      addPair(m.group(1)!, m.group(2)!);
    }
    for (final RegExpMatch m in RegExp(
      r'E°?\s*_\{?\s*([A-Z][a-z]?)(?:\^?\{?\d*[+⁺]?\}?)?\s*/\s*[A-Z][a-z]?\s*\}?\s*=\s*([+\-]?\d+(?:[.,]\d+)?)\s*V',
    ).allMatches(cleaned)) {
      addPair(m.group(1)!, m.group(2)!);
    }
    return out;
  }

  String? get effectiveDiagramKind {
    final String subj = DiagnosticQuestionBank.normalizeSubjectCode(subjectCode);
    if (diagramKind != null &&
        diagramKind!.trim().isNotEmpty &&
        diagramParams != null &&
        diagramParams!.isNotEmpty) {
      final String explicitKind = diagramKind!.trim();
      if (isDiagramAllowedForSubject(explicitKind, subj)) {
        return explicitKind;
      }
      if (subj == 'HOA_HOC' && _physicsOnlyDiagrams.contains(explicitKind)) {
        return null;
      }
    }
    final String rawBlob = '$contextPassageVi $prompt'.trim();
    if (rawBlob.isEmpty) return null;
    final String pLow = rawBlob.toLowerCase();

    if (subj == 'TOAN') {
      if (pLow.contains('hình trụ') ||
          pLow.contains('khối trụ') ||
          pLow.contains('hình nón') ||
          pLow.contains('khối nón')) {
        return 'cylinder_cone';
      }
      if (pLow.contains('hình chóp') ||
          pLow.contains('khối chóp') ||
          pLow.contains('tứ diện')) {
        return 'space_pyramid';
      }
      final bool has3dPoint = RegExp(
        r'\b[A-Z]\s*\(\s*-?\d+(?:[.,]\d+)?\s*[;,]\s*-?\d+(?:[.,]\d+)?\s*[;,]\s*-?\d+(?:[.,]\d+)?\s*\)',
      ).hasMatch(rawBlob);
      final String normSph = rawBlob.replaceAll('²', '^2').replaceAll('−', '-');
      final bool hasSphereEq = pLow.contains('mặt cầu') &&
          RegExp(r'\(\s*x\s*[+-]\s*\d+\s*\)\^2\s*\+\s*\(\s*y\s*[+-]\s*\d+\s*\)\^2\s*\+\s*\(\s*z\s*[+-]\s*\d+\s*\)\^2\s*=\s*\d+')
              .hasMatch(normSph);
      if (pLow.contains('oxyz') && (has3dPoint || hasSphereEq)) {
        return 'space_oxyz';
      }
      final String compact = rawBlob
          .replaceAll(' ', '')
          .replaceAll(r'$', '')
          .replaceAll('−', '-')
          .replaceAll(r'\dfrac', r'\frac')
          .replaceAll('³', '^3')
          .replaceAll('²', '^2');
      final bool wantsBBT = pLow.contains('bảng biến thiên') ||
          pLow.contains('cực trị') ||
          pLow.contains('đơn điệu') ||
          pLow.contains('đồng biến') ||
          pLow.contains('nghịch biến');
      final bool wantsGraph = pLow.contains('đồ thị') ||
          pLow.contains('tiệm cận') ||
          pLow.contains('parabol');
      final bool hasRat = RegExp(
        r'y=(?:\\frac\{[-+]?\d*x[+-]\d+\}\{[-+]?\d*x[+-]\d+\}|\(?[-+]?\d*x[+-]\d+\)?/\([-+]?\d*x[+-]\d+\))',
      ).hasMatch(compact);
      const String coefTok = r'(?:[-+]?\\frac\{[-+]?\d+(?:[.,]\d+)?\}\{[-+]?\d+(?:[.,]\d+)?\}|[-+]?\d+(?:[.,]\d+)?/\d+(?:[.,]\d+)?|[-+]?\d*(?:[.,]\d+)?)';
      final bool hasCub = RegExp('y=($coefTok)x\\^3').hasMatch(compact);
      final bool hasQuad = !compact.contains('x^3') && RegExp('y=($coefTok)x\\^2').hasMatch(compact);

      if (hasRat && wantsBBT && !pLow.contains('đồ thị')) {
        return 'variation_table';
      }
      if (hasCub && wantsBBT) {
        return 'variation_table';
      }
      if (wantsGraph && (hasRat || hasCub || hasQuad)) {
        return 'function_graph';
      }
    } else if (subj == 'VAT_LY') {
      if ((pLow.contains('3 pha') || pLow.contains('ba pha')) &&
          (pLow.contains('sao') || pLow.contains('tam giác') || pLow.contains('điện áp dây') || pLow.contains('điện áp pha'))) {
        return 'three_phase_circuit';
      }
      if (pLow.contains('từ thông') &&
          pLow.contains('khung') &&
          (RegExp(r'\bB\s*=\s*\d', caseSensitive: false).hasMatch(rawBlob) ||
              RegExp(r'\bS\s*=\s*\d', caseSensitive: false).hasMatch(rawBlob) ||
              RegExp(r'\d+\s*°').hasMatch(rawBlob))) {
        return 'magnetic_loop';
      }
      if ((pLow.contains('đẳng nhiệt') ||
              pLow.contains('đẳng tích') ||
              pLow.contains('đẳng áp') ||
              pLow.contains('boyle') ||
              pLow.contains('charles')) &&
          (pLow.contains('khí') || pLow.contains('áp suất') || pLow.contains('thể tích'))) {
        final int pCnt = RegExp(r'(\d+(?:[.,]\d+)?)\s*(atm|kPa|MPa|Pa)\b', caseSensitive: false).allMatches(rawBlob).length;
        final int vCnt = RegExp(r'(\d+(?:[.,]\d+)?)\s*(L|lít|m³|m3)\b', caseSensitive: false).allMatches(rawBlob).length;
        final int tCnt = RegExp(r'(-?\d+(?:[.,]\d+)?)\s*(?:°\s*C|K\b)').allMatches(rawBlob).length;
        if ((pCnt > 0 && vCnt > 0) || pCnt >= 2 || vCnt >= 2 || tCnt >= 2) {
          return 'pv_diagram';
        }
      }
      if (pLow.contains('nhiệt dung riêng') ||
          pLow.contains('nhiệt nóng chảy') ||
          pLow.contains('nhiệt hóa hơi') ||
          ((pLow.contains('đun nóng') ||
                  pLow.contains('hóa hơi') ||
                  pLow.contains('nóng chảy')) &&
              RegExp(r'°\s*C', caseSensitive: false).hasMatch(rawBlob))) {
        final int tCnt = RegExp(r'(-?\d+(?:[.,]\d+)?)\s*°\s*C').allMatches(rawBlob).length;
        if (tCnt >= 2 || (tCnt >= 1 && (pLow.contains('hóa hơi') || pLow.contains('sôi')))) {
          return 'heating_curve';
        }
      }
      final String normH = rawBlob
          .replaceAll(RegExp(r'\\cos', caseSensitive: false), 'cos')
          .replaceAll(RegExp(r'\\sin', caseSensitive: false), 'sin')
          .replaceAll(r'$', '');
      if ((pLow.contains('dao động điều hòa') ||
              pLow.contains('phương trình li độ') ||
              pLow.contains('sóng hình sin')) &&
          RegExp(r'\bx\s*=\s*\d+(?:[.,]\d+)?\s*(cos|sin)\s*\(', caseSensitive: false).hasMatch(normH)) {
        return 'harmonic_wave';
      }
      final bool hasZlZc = RegExp(r'Z_?\{?[LC]\}?\s*=\s*\d', caseSensitive: false).hasMatch(rawBlob);
      final bool hasR = RegExp(r'\bR\s*=\s*\d', caseSensitive: false).hasMatch(rawBlob);
      if ((pLow.contains('giản đồ vectơ') || pLow.contains('giản đồ véc tơ') || pLow.contains('fresnel') ||
              (hasZlZc && (pLow.contains('tổng trở') || pLow.contains('độ lệch pha') || pLow.contains('rlc')))) &&
          (hasR || hasZlZc)) {
        return 'rlc_vector_diagram';
      }
      if (!pLow.contains('xoay chiều') &&
          !pLow.contains('rlc') &&
          !pLow.contains('3 pha') &&
          (pLow.contains('mạch điện một chiều') ||
              pLow.contains('mạch một chiều') ||
              pLow.contains('nguồn điện một chiều') ||
              (pLow.contains('suất điện động') && pLow.contains('điện trở trong')) ||
              ((pLow.contains('điện trở tương đương') || pLow.contains('mắc nối tiếp') || pLow.contains('mắc song song')) &&
                  RegExp(r'R_?\{?[12]\}?\s*=', caseSensitive: false).hasMatch(rawBlob))) &&
          (RegExp(r'(?:\\mathcal\{E\}|ℰ|E|suất điện động)\s*(?:=|là|bằng)?\s*\d', caseSensitive: false).hasMatch(rawBlob) ||
              RegExp(r'\b[rR]_?\{?[12]?\}?\s*=\s*\d', caseSensitive: false).hasMatch(rawBlob))) {
        return 'dc_circuit';
      }
      if (pLow.contains('mạch rlc') ||
          pLow.contains('rlc nối tiếp') ||
          (pLow.contains('điện áp xoay chiều') && (pLow.contains('cuộn cảm') || pLow.contains('tụ điện')))) {
        return 'wave_circuit';
      }
    } else if (subj == 'HOA_HOC') {
      if ((pLow.contains('pin điện') ||
              pLow.contains('suất điện động') ||
              pLow.contains('điện cực chuẩn')) &&
          _parseElectrochemPairs(rawBlob).length >= 2) {
        return 'electrochem_cell';
      }
      final RegExpMatch? phM = RegExp(r'\bpH\s*(?:=|≈|khoảng|là|ở\s*mức)?\s*(\d+(?:[.,]\d+)?)', caseSensitive: false).firstMatch(rawBlob);
      if (phM != null &&
          (pLow.contains('dung dịch') || pLow.contains('axit') || pLow.contains('acid') || pLow.contains('bazơ') || pLow.contains('base') || pLow.contains('chuẩn độ') || pLow.contains('thang ph'))) {
        final double? phVal = double.tryParse(phM.group(1)!.replaceAll(',', '.'));
        if (phVal != null && phVal >= 0 && phVal <= 14) return 'ph_scale_bar';
      }
    } else if (subj == 'CONG_NGHE_CN') {
      if ((pLow.contains('3 pha') || pLow.contains('ba pha')) &&
          (pLow.contains('sao') || pLow.contains('tam giác') || pLow.contains('điện áp dây') || pLow.contains('điện áp pha') || RegExp(r'\bu_?[dp]\b', caseSensitive: false).hasMatch(rawBlob))) {
        return 'three_phase_circuit';
      }
    } else if (subj == 'CONG_NGHE_NN' || subj == 'SINH_HOC') {
      final RegExpMatch? phM = RegExp(r'\bpH\s*(?:=|≈|khoảng|là|ở\s*mức)?\s*(\d+(?:[.,]\d+)?)', caseSensitive: false).firstMatch(rawBlob);
      if (phM != null &&
          (pLow.contains('đất') || pLow.contains('chua') || pLow.contains('ao nuôi') || pLow.contains('thủy sản') || pLow.contains('vôi') || pLow.contains('môi trường') || pLow.contains('thang ph'))) {
        final double? phVal = double.tryParse(phM.group(1)!.replaceAll(',', '.'));
        if (phVal != null && phVal >= 0 && phVal <= 14) return 'ph_scale_bar';
      }
    }

    if (const <String>{'TOAN', 'DIA_LY', 'LICH_SU', 'GDKT_PL', 'SINH_HOC', 'CONG_NGHE_NN', 'CONG_NGHE_CN'}.contains(subj) &&
        (pLow.contains('biểu đồ') || pLow.contains('ghép nhóm') || pLow.contains('bảng số liệu'))) {
      final int rangeCnt = RegExp(r'\[\s*\d+\s*;\s*\d+\s*\)\s*:\s*\d').allMatches(rawBlob).length;
      final int yearCnt = RegExp(r'\b20\d{2}\s*[:\-–]\s*\d').allMatches(rawBlob).length;
      if (rangeCnt >= 3 || yearCnt >= 3) {
        return 'bar_chart';
      }
    }

    return null;
  }

  Map<String, dynamic> get effectiveDiagramParams {
    final String subj = DiagnosticQuestionBank.normalizeSubjectCode(subjectCode);
    if (diagramKind != null &&
        diagramParams != null &&
        diagramParams!.isNotEmpty &&
        isDiagramAllowedForSubject(diagramKind!.trim(), subj)) {
      return diagramParams!;
    }
    final String rawBlob = '$contextPassageVi $prompt'.trim();
    final String pLow = rawBlob.toLowerCase();
    final String? k = effectiveDiagramKind;
    if (k == null) return const <String, dynamic>{};
    if (k == 'cylinder_cone') {
      final bool hasCyl =
          pLow.contains('hình trụ') || pLow.contains('khối trụ');
      final bool hasCone =
          pLow.contains('hình nón') || pLow.contains('khối nón');
      final RegExpMatch? rM = RegExp(
        r'bán\s+kính(?:\s+đáy)?\s*(?:là|bằng)?\s*([rR](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)?|\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)',
        caseSensitive: false,
      ).firstMatch(rawBlob);
      final RegExpMatch? hM = RegExp(
        r'chiều\s+cao(?:\s+phần\s+hình\s+trụ)?\s*(?:là|bằng)?\s*([hH](?:\s*=\s*\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)?|\d+(?:[.,]\d+)?\s*(?:m|cm|dm)?)',
        caseSensitive: false,
      ).firstMatch(rawBlob);
      final RegExpMatch? cM = RegExp(
        r'(\d+\s*π\s*(?:m²|cm²|mét\s*vuông)|[HhSsVv]\s*=\s*\d+(?:[.,]\d+)?\s*π?\s*(?:m²|m³|m|cm²|cm³)?)',
        caseSensitive: false,
      ).firstMatch(rawBlob);
      final String rLbl = rM != null ? _stripTrailingPunct(rM.group(1)!) : 'r';
      final String hLbl = hM != null ? _stripTrailingPunct(hM.group(1)!) : 'h';
      final String cLbl = cM != null
          ? _stripTrailingPunct(
              cM.group(1)!.replaceAll(RegExp(r'mét\s*vuông', caseSensitive: false), 'm²'),
            )
          : '';
      return <String, dynamic>{
        'hasCylinder': hasCyl,
        'hasCone': hasCone,
        'radiusTex': _toPureTex(rLbl),
        'cylinderHeightTex': _toPureTex(hLbl),
        'coneHeightTex': pLow.contains('cao bằng r') ? 'r' : 'h_1',
        'constraintTex': _toPureTex(cLbl),
      };
    }
    if (k == 'space_pyramid') {
      final RegExpMatch? pyrM = RegExp(r'\b([A-Z])\.([A-Z]{3,4})\b').firstMatch(rawBlob);
      final String apex = pyrM != null ? pyrM.group(1)! : 'S';
      final String baseStr = pyrM != null
          ? pyrM.group(2)!
          : (pLow.contains('abcd') ? 'ABCD' : 'ABC');
      String perp = 'A';
      final RegExpMatch? perpM = RegExp('\\b$apex([A-Z])\\s*(?:⊥|\\\\perp|vuông\\s+góc)', caseSensitive: false).firstMatch(rawBlob);
      if (pLow.contains('chóp đều') ||
          pLow.contains('chóp tứ giác đều') ||
          RegExp('\\b${apex}O\\s*(?:⊥|\\\\perp|vuông\\s+góc)', caseSensitive: false).hasMatch(rawBlob)) {
        perp = 'O';
      } else if (perpM != null) {
        final String cand = perpM.group(1)!.toUpperCase();
        if (cand == 'O' || cand == 'H' || baseStr.contains(cand)) {
          perp = cand;
        }
      }
      final RegExpMatch? altM = RegExp('\\b($apex$perp\\s*=\\s*[0-9a-zA-Z√.,]+)').firstMatch(rawBlob) ??
          RegExp(r'\b(S[ABCDHO]\s*=\s*[0-9a-zA-Z√.,]+)').firstMatch(rawBlob);
      final String altLbl = _stripTrailingPunct(altM != null ? altM.group(1)! : '$apex$perp');
      return <String, dynamic>{
        'apex': apex,
        'baseVertices': baseStr.split(''),
        'perpTarget': perp,
        'altitudeLabel': altLbl,
        'altitudeTex': _toPureTex(altLbl),
      };
    }
    if (k == 'space_oxyz') {
      final List<Map<String, dynamic>> pts = <Map<String, dynamic>>[];
      for (final RegExpMatch m in RegExp(
        r'\b([A-Z])\s*\(\s*([-+]?\d+(?:[.,]\d+)?)\s*[;,]\s*([-+]?\d+(?:[.,]\d+)?)\s*[;,]\s*([-+]?\d+(?:[.,]\d+)?)\s*\)',
      ).allMatches(rawBlob)) {
        final String name = m.group(1)!;
        if (pts.any((Map<String, dynamic> p) => p['name'] == name)) continue;
        pts.add(<String, dynamic>{
          'name': name,
          'x': double.tryParse(m.group(2)!.replaceAll(',', '.')) ?? 0.0,
          'y': double.tryParse(m.group(3)!.replaceAll(',', '.')) ?? 0.0,
          'z': double.tryParse(m.group(4)!.replaceAll(',', '.')) ?? 0.0,
          'tex': '$name(${m.group(2)};\\,${m.group(3)};\\,${m.group(4)})',
        });
        if (pts.length >= 3) break;
      }
      double? sphereR;
      if (pLow.contains('mặt cầu')) {
        final String normSph = rawBlob.replaceAll('²', '^2').replaceAll('−', '-');
        final RegExpMatch? sph = RegExp(
          r'\(\s*x\s*([+-]\s*\d+)\s*\)\^2\s*\+\s*\(\s*y\s*([+-]\s*\d+)\s*\)\^2\s*\+\s*\(\s*z\s*([+-]\s*\d+)\s*\)\^2\s*=\s*(\d+)',
        ).firstMatch(normSph);
        if (sph != null) {
          final int ix = -int.parse(sph.group(1)!.replaceAll(' ', ''));
          final int iy = -int.parse(sph.group(2)!.replaceAll(' ', ''));
          final int iz = -int.parse(sph.group(3)!.replaceAll(' ', ''));
          final int rSq = int.parse(sph.group(4)!);
          sphereR = double.parse((sqrt(rSq)).toStringAsFixed(2));
          if (!pts.any((Map<String, dynamic> p) => p['name'] == 'I')) {
            pts.insert(0, <String, dynamic>{
              'name': 'I',
              'x': ix.toDouble(),
              'y': iy.toDouble(),
              'z': iz.toDouble(),
              'tex': 'I($ix;\\,$iy;\\,$iz)',
            });
          }
        }
      }
      return <String, dynamic>{
        'points': pts,
        if (sphereR != null) 'sphereRadius': sphereR,
      };
    }
    if (k == 'variation_table') {
      final String compact = rawBlob
          .replaceAll(' ', '')
          .replaceAll(r'$', '')
          .replaceAll('−', '-')
          .replaceAll(r'\dfrac', r'\frac')
          .replaceAll('³', '^3')
          .replaceAll('²', '^2');
      final RegExpMatch? ratM = RegExp(
        r'y=(?:\\frac\{([-+]?\d*)x([+-]\d+)\}\{([-+]?\d*)x([+-]\d+)\}|\(?([-+]?\d*)x([+-]\d+)\)?/\(([-+]?\d*)x([+-]\d+)\))',
      ).firstMatch(compact);
      if (ratM != null) {
        final double a = _parseCoeffValue(ratM.group(1) ?? ratM.group(5), defaultOne: true);
        final double b = _parseCoeffValue(ratM.group(2) ?? ratM.group(6));
        final double c = _parseCoeffValue(ratM.group(3) ?? ratM.group(7), defaultOne: true);
        final double d = _parseCoeffValue(ratM.group(4) ?? ratM.group(8));
        if (c.abs() > 1e-6 && (a * d - b * c).abs() > 1e-6) {
          final double xAsym = double.parse((-d / c).toStringAsFixed(2));
          final double yAsym = double.parse((a / c).toStringAsFixed(2));
          final int adSign = (a * d - b * c) > 0 ? 1 : -1;
          return <String, dynamic>{
            'tableType': 'rational',
            'hasAsymptote': true,
            'xAsym': xAsym, 'yAsym': yAsym,
            'xAsymTex': 'x = ${_fmtNumClean(xAsym)}',
            'yAsymTex': 'y = ${_fmtNumClean(yAsym)}',
            'adSign': adSign, 'aSign': adSign,
          };
        }
      }
      const String coefTok = r'(?:[-+]?\\frac\{[-+]?\d+(?:[.,]\d+)?\}\{[-+]?\d+(?:[.,]\d+)?\}|[-+]?\d+(?:[.,]\d+)?/\d+(?:[.,]\d+)?|[-+]?\d*(?:[.,]\d+)?)';
      final RegExpMatch? cubM = RegExp(
        'y=($coefTok)x\\^3(${coefTok}x\\^2)?(${coefTok}x)?([-+]\\d+(?:[.,]\\d+)?)?',
      ).firstMatch(compact);
      if (cubM != null) {
        final double a3 = _parseCoeffValue(cubM.group(1), defaultOne: true);
        final double b3 = cubM.group(2) != null ? _parseCoeffValue(cubM.group(2)!.replaceFirst(RegExp(r'x\^2$'), ''), defaultOne: true) : 0.0;
        final double c3 = cubM.group(3) != null ? _parseCoeffValue(cubM.group(3)!.replaceFirst(RegExp(r'x$'), ''), defaultOne: true) : 0.0;
        final double d3 = cubM.group(4) != null ? _parseCoeffValue(cubM.group(4)) : 0.0;
        final double disc = b3 * b3 - 3.0 * a3 * c3;
        if (a3.abs() > 1e-9 && disc > 1e-9) {
          final double sd = sqrt(disc);
          final double rA = (-b3 - sd) / (3.0 * a3);
          final double rB = (-b3 + sd) / (3.0 * a3);
          final double x1 = double.parse((rA < rB ? rA : rB).toStringAsFixed(2));
          final double x2 = double.parse((rA < rB ? rB : rA).toStringAsFixed(2));
          final double y1 = double.parse((a3 * x1 * x1 * x1 + b3 * x1 * x1 + c3 * x1 + d3).toStringAsFixed(2));
          final double y2 = double.parse((a3 * x2 * x2 * x2 + b3 * x2 * x2 + c3 * x2 + d3).toStringAsFixed(2));
          return <String, dynamic>{
            'tableType': 'cubic',
            'aSign': a3 > 0 ? 1 : -1,
            'x1': _fmtNumClean(x1), 'x2': _fmtNumClean(x2),
            'y1': _fmtNumClean(y1), 'y2': _fmtNumClean(y2),
            'x1Tex': _fmtNumClean(x1), 'x2Tex': _fmtNumClean(x2),
            'y1Tex': _fmtNumClean(y1), 'y2Tex': _fmtNumClean(y2),
          };
        }
      }
    }
    if (k == 'function_graph') {
      final String compact = rawBlob
          .replaceAll(' ', '')
          .replaceAll(r'$', '')
          .replaceAll('−', '-')
          .replaceAll(r'\dfrac', r'\frac')
          .replaceAll('³', '^3')
          .replaceAll('²', '^2');
      final RegExpMatch? ratM = RegExp(
        r'y=(?:\\frac\{([-+]?\d*)x([+-]\d+)\}\{([-+]?\d*)x([+-]\d+)\}|\(?([-+]?\d*)x([+-]\d+)\)?/\(([-+]?\d*)x([+-]\d+)\))',
      ).firstMatch(compact);
      if (ratM != null) {
        final double a = _parseCoeffValue(ratM.group(1) ?? ratM.group(5), defaultOne: true);
        final double b = _parseCoeffValue(ratM.group(2) ?? ratM.group(6));
        final double c = _parseCoeffValue(ratM.group(3) ?? ratM.group(7), defaultOne: true);
        final double d = _parseCoeffValue(ratM.group(4) ?? ratM.group(8));
        if (c.abs() > 1e-6 && (a * d - b * c).abs() > 1e-6) {
          return <String, dynamic>{
            'graphType': 'rational',
            'a': a, 'b': b, 'c': c, 'd': d,
            'xAsym': double.parse((-d / c).toStringAsFixed(2)),
            'yAsym': double.parse((a / c).toStringAsFixed(2)),
          };
        }
      }
      const String coefTok = r'(?:[-+]?\\frac\{[-+]?\d+(?:[.,]\d+)?\}\{[-+]?\d+(?:[.,]\d+)?\}|[-+]?\d+(?:[.,]\d+)?/\d+(?:[.,]\d+)?|[-+]?\d*(?:[.,]\d+)?)';
      final RegExpMatch? cubM = RegExp(
        'y=($coefTok)x\\^3(${coefTok}x\\^2)?(${coefTok}x)?([-+]\\d+(?:[.,]\\d+)?)?',
      ).firstMatch(compact);
      if (cubM != null) {
        final double a3 = _parseCoeffValue(cubM.group(1), defaultOne: true);
        final double b3 = cubM.group(2) != null ? _parseCoeffValue(cubM.group(2)!.replaceFirst(RegExp(r'x\^2$'), ''), defaultOne: true) : 0.0;
        final double c3 = cubM.group(3) != null ? _parseCoeffValue(cubM.group(3)!.replaceFirst(RegExp(r'x$'), ''), defaultOne: true) : 0.0;
        final double d3 = cubM.group(4) != null ? _parseCoeffValue(cubM.group(4)) : 0.0;
        final double disc = b3 * b3 - 3.0 * a3 * c3;
        final double vx = disc > 0 ? -b3 / (3.0 * a3) : 0.0;
        final double vy = a3 * vx * vx * vx + b3 * vx * vx + c3 * vx + d3;
        return <String, dynamic>{
          'graphType': 'polynomial',
          'coeffs': <double>[a3, b3, c3, d3],
          'vertexX': double.parse(vx.toStringAsFixed(2)),
          'vertexY': double.parse(vy.toStringAsFixed(2)),
        };
      }
      final RegExpMatch? quadM = !compact.contains('x^3')
          ? RegExp('y=($coefTok)x\\^2(${coefTok}x)?([-+]\\d+(?:[.,]\\d+)?)?').firstMatch(compact)
          : null;
      if (quadM != null) {
        final double qa = _parseCoeffValue(quadM.group(1), defaultOne: true);
        final double qb = quadM.group(2) != null ? _parseCoeffValue(quadM.group(2)!.replaceFirst(RegExp(r'x$'), ''), defaultOne: true) : 0.0;
        final double qc = quadM.group(3) != null ? _parseCoeffValue(quadM.group(3)) : 0.0;
        if (qa.abs() > 1e-9) {
          final double xv = double.parse((-qb / (2.0 * qa)).toStringAsFixed(2));
          final double yv = double.parse((qa * xv * xv + qb * xv + qc).toStringAsFixed(2));
          return <String, dynamic>{
            'graphType': 'polynomial',
            'coeffs': <double>[0.0, qa, qb, qc],
            'vertexX': xv,
            'vertexY': yv,
            'vertexTex': 'I(${_fmtNumClean(xv)};\\,${_fmtNumClean(yv)})',
          };
        }
      }
    }
    if (k == 'harmonic_wave') {
      final String normH = rawBlob
          .replaceAll(RegExp(r'\\cos', caseSensitive: false), 'cos')
          .replaceAll(RegExp(r'\\sin', caseSensitive: false), 'sin')
          .replaceAll(r'\pi', 'π')
          .replaceAll('−', '-')
          .replaceAll(r'$', '');
      final RegExpMatch? hm = RegExp(
        r'\bx\s*=\s*(\d+(?:[.,]\d+)?)\s*(cos|sin)\s*\(\s*([^)]+)\)',
        caseSensitive: false,
      ).firstMatch(normH);
      if (hm != null) {
        final double amp = double.tryParse(hm.group(1)!.replaceAll(',', '.')) ?? 0.0;
        final String trigFn = hm.group(2)!.toLowerCase();
        final String argRaw = hm.group(3)!.trim();
        final ({double phaseRad, String phaseTex}) ph = _parsePhaseRadians(argRaw);
        final double effPhase = trigFn == 'sin' ? ph.phaseRad - pi / 2.0 : ph.phaseRad;
        final String argTex = argRaw.replaceAll('π', r'\pi ');
        final RegExpMatch? uM = RegExp(r'\(\s*(cm|mm|m)\s*\)', caseSensitive: false).firstMatch(rawBlob);
        final String unit = uM?.group(1) ?? 'cm';
        return <String, dynamic>{
          'amplitudeNum': amp,
          'posAmpTex': '+${hm.group(1)}\\text{ $unit}',
          'negAmpTex': '-${hm.group(1)}\\text{ $unit}',
          'formulaTex': 'x = ${hm.group(1)}\\$trigFn($argTex)',
          'phaseRad': effPhase,
          'phaseTex': ph.phaseTex.isNotEmpty ? '\\varphi = ${ph.phaseTex}' : r'\varphi = 0',
        };
      }
    }
    if (k == 'three_phase_circuit') {
      final String conn = (pLow.contains('tam giác') && !pLow.contains('nối sao')) ? 'delta' : 'star';
      final RegExpMatch? uM = RegExp(r'(?:U_?d|điện áp dây)\s*(?:=|bằng|là)?\s*(\d+(?:[.,]\d+)?)\s*V', caseSensitive: false).firstMatch(rawBlob);
      final String uVal = uM != null ? uM.group(1)!.replaceAll(',', '.') : '';
      return <String, dynamic>{
        'connection': conn,
        'lineVoltageTex': uVal.isNotEmpty ? 'U_d = $uVal\\text{ V}' : r'U_d',
        'phaseVoltageTex': conn == 'delta' ? r'U_p = U_d' : r'U_p = U_d / \sqrt{3}',
      };
    }
    if (k == 'ph_scale_bar') {
      final RegExpMatch? phM = RegExp(r'\bpH\s*(?:=|≈|khoảng|là|ở\s*mức)?\s*(\d+(?:[.,]\d+)?)', caseSensitive: false).firstMatch(rawBlob);
      if (phM != null) {
        final double? phVal = double.tryParse(phM.group(1)!.replaceAll(',', '.'));
        if (phVal != null && phVal >= 0 && phVal <= 14) {
          return <String, dynamic>{
            'phValue': phVal,
            'zoneLabelVi': phVal < 5.5 ? 'Chua' : (phVal <= 7.5 ? 'Trung tính' : 'Kiềm'),
            'markerTex': '\\text{pH} = ${_fmtNumClean(phVal)}',
          };
        }
      }
    }
    if (k == 'electrochem_cell') {
      final List<({String metal, double potential})> pairs = _parseElectrochemPairs(rawBlob);
      if (pairs.length >= 2) {
        final bool firstLower = pairs[0].potential <= pairs[1].potential;
        final ({String metal, double potential}) anode = firstLower ? pairs[0] : pairs[1];
        final ({String metal, double potential}) cathode = firstLower ? pairs[1] : pairs[0];
        return <String, dynamic>{
          'anodeMetal': anode.metal,
          'anodePot': anode.potential,
          'cathodeMetal': cathode.metal,
          'cathodePot': cathode.potential,
          'hideEmf': pLow.contains('bằng:') || pLow.contains('bao nhiêu v') || pLow.contains('tính suất điện động') || pLow.contains('e°_pin'),
          'hidePolarity': pLow.contains('cực dương') || pLow.contains('cực âm'),
        };
      }
    }
    if (k == 'bar_chart') {
      final List<Map<String, dynamic>> bars = <Map<String, dynamic>>[];
      for (final RegExpMatch bm in RegExp(
        r'(\[\s*\d+\s*;\s*\d+\s*\))\s*:\s*(\d+(?:[.,]\d+)?)',
      ).allMatches(rawBlob)) {
        bars.add(<String, dynamic>{
          'label': bm.group(1)!.replaceAll(' ', ''),
          'value': double.tryParse(bm.group(2)!.replaceAll(',', '.')) ?? 0.0,
        });
      }
      if (bars.length < 3) {
        bars.clear();
        for (final RegExpMatch ym in RegExp(r'\b(20\d{2})\s*[:\-–]\s*(\d+(?:[.,]\d+)?)').allMatches(rawBlob)) {
          bars.add(<String, dynamic>{
            'label': ym.group(1)!,
            'value': double.tryParse(ym.group(2)!.replaceAll(',', '.')) ?? 0.0,
          });
        }
      }
      if (bars.length >= 3) {
        return <String, dynamic>{'bars': bars.take(5).toList()};
      }
    }
    return const <String, dynamic>{};
  }

  DiagnosticQuestion copyWith({
    String? stepByStepFixVi,
    String? keyFormulaVi,
    String? howToFixApproachVi,
    bool? hasSolutionRevealed,
  }) {
    return DiagnosticQuestion(
      id: id,
      subjectCode: subjectCode,
      subjectLabelVi: subjectLabelVi,
      gradeBand: gradeBand,
      topicId: topicId,
      topicTitleVi: topicTitleVi,
      prompt: prompt,
      options: options,
      correctIndex: correctIndex,
      optionMisconceptionsVi: optionMisconceptionsVi,
      stepByStepFixVi: stepByStepFixVi ?? this.stepByStepFixVi,
      keyFormulaVi: keyFormulaVi ?? this.keyFormulaVi,
      difficultyBand: difficultyBand,
      difficultyLabelVi: difficultyLabelVi,
      examPart: examPart,
      examPartLabelVi: examPartLabelVi,
      questionFormat: questionFormat,
      isReviewTopic: isReviewTopic,
      statements: statements,
      shortAnswerCanonical: shortAnswerCanonical,
      acceptedAnswers: acceptedAnswers,
      shortAnswerUnitHintVi: shortAnswerUnitHintVi,
      numericTrapsVi: numericTrapsVi,
      contextPassageVi: contextPassageVi,
      howToFixApproachVi: howToFixApproachVi ?? this.howToFixApproachVi,
      sourceLabelVi: sourceLabelVi,
      hasSolutionRevealed: hasSolutionRevealed ?? this.hasSolutionRevealed,
      diagramKind: diagramKind,
      diagramTitleVi: diagramTitleVi,
      diagramParams: diagramParams,
    );
  }

  String get correctOptionText {
    if (questionFormat == 'true_false_4' && statements.isNotEmpty) {
      return statements
          .map((DiagnosticStatement s) =>
              '${s.key}) ${s.isTrue ? "Đúng" : "Sai"}')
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
    final String shortCanonical = (json['shortAnswerText'] as String? ??
            (accepted.isNotEmpty ? accepted.first : ''))
        .trim();

    return DiagnosticQuestion(
      id: (json['questionId'] as String? ?? 'mdeck_item').trim(),
      subjectCode: subj,
      subjectLabelVi: DiagnosticQuestionBank.subjectLabelOf(subj),
      gradeBand: (json['gradeBand'] as String? ?? 'Lớp 12').trim(),
      topicId: (json['topicId'] as String? ?? 'general').trim(),
      topicTitleVi: DiagnosticQuestion.cleanStudentUiText(
        (json['topicTitleVi'] as String? ?? 'Bài tập trọng tâm'),
      ),
      prompt: DiagnosticQuestion.cleanStudentUiText(
        (json['prompt'] as String? ?? ''),
      ),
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
                  'Đối chiếu lại công thức gốc trong bài học.',
                ))
          : whys,
      stepByStepFixVi: (json['stepByStepFixVi'] as String? ?? '').trim(),
      keyFormulaVi: (json['keyFormulaVi'] as String? ?? '').trim(),
      difficultyBand: band,
      difficultyLabelVi: DiagnosticQuestion.cleanStudentUiText(
        (json['difficultyLabelVi'] as String? ?? ''),
      ),
      examPart: part,
      examPartLabelVi: DiagnosticQuestionBank.examPartLabelOf(part),
      questionFormat: qFormat,
      isReviewTopic: json['isReviewTopic'] == true,
      statements: stmts,
      shortAnswerCanonical: shortCanonical,
      acceptedAnswers: accepted,
      shortAnswerUnitHintVi: DiagnosticQuestion.cleanStudentUiText(
        (json['shortAnswerUnitHintVi'] as String? ?? ''),
      ),
      contextPassageVi: (json['contextPassageVi'] as String? ?? '').trim(),
      howToFixApproachVi: (json['howToFixApproachVi'] as String? ?? '').trim(),
      sourceLabelVi: '',
    );
  }

  factory DiagnosticQuestion.fromQd764Json(Map<String, dynamic> json) {
    final String subj = DiagnosticQuestionBank.normalizeSubjectCode(
      (json['subject'] as String? ?? json['subjectCode'] as String? ?? 'TOAN'),
    );
    final String rawFmt =
        (json['questionFormat'] as String? ?? 'MULTIPLE_CHOICE').toUpperCase();
    final String mappedFormat = rawFmt == 'TRUE_FALSE'
        ? 'true_false_4'
        : (rawFmt == 'SHORT_ANSWER' ? 'short_answer' : 'mcq');
    final int part = ((json['examPart'] as num?)?.toInt() ??
            (mappedFormat == 'true_false_4'
                ? 2
                : (mappedFormat == 'short_answer' ? 3 : 1)))
        .clamp(1, 3);

    final List<String> opts =
        (json['options'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(growable: false);
    final List<String> diags =
        (json['optionDiagnosticsVi'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(growable: false);
    final List<dynamic> rawStmtList =
        (json['statements'] as List<dynamic>? ?? const <dynamic>[]);
    final List<DiagnosticStatement> stmts = rawStmtList
        .whereType<Map<dynamic, dynamic>>()
        .map((Map<dynamic, dynamic> s) =>
            DiagnosticStatement.fromJson(s.cast<String, dynamic>()))
        .toList(growable: false);

    final bool mcqStripped =
        mappedFormat == 'mcq' && json['correctIndex'] == null;
    final bool tfStripped = mappedFormat == 'true_false_4' &&
        (rawStmtList.isEmpty ||
            rawStmtList.any(
              (dynamic s) => s is! Map || s['isTrue'] == null,
            ));
    final bool saStripped = mappedFormat == 'short_answer' &&
        json['shortAnswer'] == null &&
        json['shortAnswerCanonical'] == null;
    final bool solutionRevealed = !(mcqStripped || tfStripped || saStripped);

    final Map<String, dynamic> sa = json['shortAnswer'] is Map<String, dynamic>
        ? json['shortAnswer'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final Map<String, dynamic> saRule =
        json['shortAnswerRule'] is Map<String, dynamic>
            ? json['shortAnswerRule'] as Map<String, dynamic>
            : const <String, dynamic>{};
    final Map<String, dynamic> sol = json['solution'] is Map<String, dynamic>
        ? json['solution'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final Object? rawStepsObj = sol['stepByStepVi'] ??
        sol['stepByStepSolutionVi'] ??
        json['stepByStepSolutionVi'] ??
        json['explanationVi'];
    final List<String> steps = <String>[];
    if (rawStepsObj is List<dynamic>) {
      for (final dynamic e in rawStepsObj) {
        final String s = e.toString().trim();
        if (s.isNotEmpty) steps.add(s);
      }
    } else if (rawStepsObj is String && rawStepsObj.trim().isNotEmpty) {
      final String normalizedSteps = rawStepsObj
          .trim()
          .replaceAllMapped(
            RegExp(r'([.!?;])\s*,?\s*(?=Bước\s*\d+\s*[:.)])', caseSensitive: false),
            (Match m) => '${m.group(1)}\n',
          )
          .replaceAll(RegExp(r'\s+\|\s+'), '\n');
      for (final String ln in normalizedSteps.split('\n')) {
        final String c = ln.trim();
        if (c.isNotEmpty) steps.add(c);
      }
    }
    final Map<String, String> traps = <String, String>{};
    if (sa['numericTrapsVi'] is Map<String, dynamic>) {
      (sa['numericTrapsVi'] as Map<String, dynamic>)
          .forEach((String k, dynamic v) {
        traps[k] = v.toString();
      });
    }

    final String gradeNum = (json['grade'] as String? ?? '12').trim();
    final String gradeLabel =
        gradeNum.startsWith('Lớp') ? gradeNum : 'Lớp $gradeNum';
    final bool isReview =
        (json['pacingState'] as String? ?? '') == 'REVIEW_STUDIED';

    final Map<String, dynamic> diagSpec =
        json['diagramSpec'] is Map<String, dynamic>
            ? json['diagramSpec'] as Map<String, dynamic>
            : const <String, dynamic>{};

    return DiagnosticQuestion(
      id: (json['questionId'] as String? ?? 'gq_item').trim(),
      subjectCode: subj,
      subjectLabelVi: DiagnosticQuestionBank.subjectLabelOf(subj),
      gradeBand: gradeLabel,
      topicId: (json['topic'] as String? ?? 'general').trim(),
      topicTitleVi: DiagnosticQuestion.cleanStudentUiText(
        (json['topicTitleVi'] as String? ?? 'Bài tập trọng tâm'),
      ),
      prompt: DiagnosticQuestion.cleanStudentUiText(
        (json['stem'] as String? ?? json['prompt'] as String? ?? ''),
      ),
      options: mappedFormat == 'mcq'
          ? (opts.length >= 4 ? opts : const <String>['A', 'B', 'C', 'D'])
          : opts,
      correctIndex: ((json['correctIndex'] as num?)?.toInt() ?? 0).clamp(0, 3),
      optionMisconceptionsVi: mappedFormat == 'mcq'
          ? (diags.length >= 4
              ? diags
              : List<String>.filled(
                  4,
                  (sol['commonMistakeVi'] as String? ??
                      'Đối chiếu lại công thức gốc trong bài học.'),
                ))
          : diags,
      stepByStepFixVi: steps.isNotEmpty
          ? steps.join('\n')
          : (sol['coreMethodVi'] as String? ?? '').trim(),
      keyFormulaVi: (sol['keyFormulaVi'] as String? ?? '').trim(),
      difficultyBand: isReview ? 4 : 3,
      difficultyLabelVi: DiagnosticQuestion.cleanStudentUiText(
        (json['difficultyLabelVi'] as String? ?? ''),
      ),
      examPart: part,
      examPartLabelVi: DiagnosticQuestionBank.examPartLabelOf(part),
      questionFormat: mappedFormat,
      isReviewTopic: isReview,
      statements: stmts,
      shortAnswerCanonical: (sa['canonical'] as String? ?? '').trim(),
      acceptedAnswers:
          (sa['acceptedVariants'] as List<dynamic>? ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
      shortAnswerUnitHintVi: DiagnosticQuestion.cleanStudentUiText(
        (sa['roundingRuleVi'] as String? ??
            saRule['roundingRuleVi'] as String? ??
            'Điền đáp số ngắn gọn (gồm chữ số, dấu - và dấu ,).'),
      ),
      numericTrapsVi: traps,
      contextPassageVi: (json['contextPassageVi'] as String? ?? '').trim(),
      howToFixApproachVi: (sol['howToFixVi'] as String? ?? '').trim(),
      sourceLabelVi: '',
      hasSolutionRevealed: solutionRevealed,
      diagramKind: (diagSpec['kind'] as String?)?.trim(),
      diagramTitleVi: (diagSpec['titleVi'] as String?)?.trim(),
      diagramParams: diagSpec['params'] is Map<String, dynamic>
          ? diagSpec['params'] as Map<String, dynamic>
          : (diagSpec['params'] is Map
              ? Map<String, dynamic>.from(diagSpec['params'] as Map<dynamic, dynamic>)
              : null),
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
    this.maxPoints = 0.25,
    this.scoreLabelVi = '',
    this.matchedStatementsCount = 0,
    this.howToFixApproachVi = '',
  });

  final bool isCorrect;
  final String chosenOptionText;
  final String correctOptionText;
  final String misconceptionVi;
  final String stepByStepFixVi;
  final String keyFormulaVi;
  final double scorePoints;
  final double maxPoints;
  final String scoreLabelVi;
  final int matchedStatementsCount;
  final String howToFixApproachVi;
}

class DiagnosticQuestionBank {
  const DiagnosticQuestionBank._();

  static const Map<String, String> subjectNamesVi = <String, String>{
    'TOAN': 'Toán',
    'VAT_LY': 'Vật lí',
    'VAT_LI': 'Vật lí',
    'HOA_HOC': 'Hóa học',
    'SINH_HOC': 'Sinh học',
    'TIN_HOC': 'Tin học',
    'CONG_NGHE_CN': 'Công nghệ (Công nghiệp)',
    'CONG_NGHE_NN': 'Công nghệ (Nông nghiệp)',
    'LICH_SU': 'Lịch sử',
    'DIA_LY': 'Địa lí',
    'GDKT_PL': 'GDKT & PL',
    'TIENG_ANH': 'Tiếng Anh',
    'NGU_VAN': 'Ngữ văn',
  };

  static List<int> allowedExamPartsForSubject(String subjectCode) {
    final String u = normalizeSubjectCode(subjectCode);
    if (u == 'LICH_SU' || u == 'DIA_LY' || u == 'GDKT_PL' || u == 'NGU_VAN') {
      return const <int>[1, 2];
    }
    if (u == 'TIENG_ANH') {
      return const <int>[1];
    }
    return const <int>[1, 2, 3];
  }

  static int targetExamYear({DateTime? now}) {
    final DateTime d = now ?? DateTime.now();
    return d.month >= 9 ? d.year + 1 : d.year;
  }

  static String subjectLabelOf(String code) {
    final String upper = normalizeSubjectCode(code);
    return subjectNamesVi[upper] ?? 'Tổng hợp';
  }

  static const int fastGuessThresholdMs = 2500;

  static const Map<String, int> qd764FullDurationMinutes = <String, int>{
    'TOAN': 90,
    'NGU_VAN': 120,
    'VAT_LY': 50,
    'HOA_HOC': 50,
    'SINH_HOC': 50,
    'TIN_HOC': 50,
    'CONG_NGHE_CN': 50,
    'CONG_NGHE_NN': 50,
    'LICH_SU': 50,
    'DIA_LY': 50,
    'GDKT_PL': 50,
    'TIENG_ANH': 50,
  };

  static const Map<String, int> qd764FullQuestionCounts = <String, int>{
    'TOAN': 22,
    'NGU_VAN': 7,
    'TIENG_ANH': 40,
    'VAT_LY': 28,
    'HOA_HOC': 28,
    'SINH_HOC': 28,
    'TIN_HOC': 28,
    'CONG_NGHE_CN': 28,
    'CONG_NGHE_NN': 28,
    'LICH_SU': 28,
    'DIA_LY': 28,
    'GDKT_PL': 28,
  };

  static ({
    int examDurationMinutes,
    int fullExamDurationMinutes,
    int fullQuestionCount,
  }) computeQd764ExamDuration(
    String subjectCode, {
    int? questionCount,
  }) {
    final String subj = normalizeSubjectCode(subjectCode);
    final int fullMins = qd764FullDurationMinutes[subj] ?? 50;
    final int fullQ = qd764FullQuestionCounts[subj] ?? 28;
    final int scaled =
        (questionCount != null && questionCount > 0 && questionCount < fullQ)
            ? max(5, (fullMins * questionCount / fullQ).round())
            : fullMins;
    return (
      examDurationMinutes: scaled,
      fullExamDurationMinutes: fullMins,
      fullQuestionCount: fullQ,
    );
  }

  static ({
    List<DiagnosticQuestion> questions,
    TransitionExamMeta meta,
  }) buildTransitionExamSet({
    required String gradeBand,
    required String subjectCode,
    required SubjectLearningProfile profile,
    int limit = 3,
    bool timedExam = false,
  }) {
    final String normSubj = normalizeSubjectCode(subjectCode);
    final List<DiagnosticQuestion> base = questionsFor(
      gradeBand: gradeBand,
      subjectCode: normSubj,
      limit: limit,
    );
    final List<DiagnosticQuestion> prioritized = <DiagnosticQuestion>[];
    final Set<String> weakSet = profile.weakTopics.toSet();
    final Set<String> strongSet = profile.strongTopics.toSet();
    final Set<String> npcSet = profile.npcAskedTopics
        .map((NpcAskedTopicSignal n) => n.topicId)
        .toSet();

    for (final DiagnosticQuestion q in base) {
      if (weakSet.contains(q.topicId) || npcSet.contains(q.topicId)) {
        prioritized.add(q);
      }
    }
    for (final DiagnosticQuestion q in base) {
      if (!prioritized.any((DiagnosticQuestion x) => x.id == q.id)) {
        prioritized.add(q);
      }
    }

    final List<DiagnosticQuestion> finalQs =
        prioritized.take(limit).toList(growable: false);
    final ({
      int examDurationMinutes,
      int fullExamDurationMinutes,
      int fullQuestionCount,
    }) dur = computeQd764ExamDuration(
      normSubj,
      questionCount: finalQs.length,
    );
    int weakCount = 0;
    for (final DiagnosticQuestion q in finalQs) {
      if (weakSet.contains(q.topicId) || npcSet.contains(q.topicId)) {
        weakCount += 1;
      }
    }
    final int strongCount = max(0, finalQs.length - weakCount);

    return (
      questions: finalQs,
      meta: TransitionExamMeta(
        adaptiveMode: 'transition',
        timedExam: timedExam,
        examDurationMinutes: dur.examDurationMinutes,
        fullExamDurationMinutes: dur.fullExamDurationMinutes,
        questionCount: finalQs.length,
        targetDifficultyBoost:
            (weakSet.isNotEmpty || strongSet.isNotEmpty || npcSet.isNotEmpty)
                ? '+0.5..+1.0'
                : '+0.0',
        weakOrNpcCount: weakCount,
        strongOrCurrentCount: strongCount,
        weakTopicIds: profile.weakTopics.take(6).toList(growable: false),
        npcTopicIds: npcSet.take(6).toList(growable: false),
        strongTopicIds: profile.strongTopics.take(6).toList(growable: false),
        recommendedTransitionFocus: profile.recommendedTransitionFocus,
      ),
    );
  }

  static String examPartLabelOf(int examPart) => switch (examPart.clamp(1, 3)) {
        1 => 'PHẦN I · Trắc nghiệm 4 phương án',
        2 => 'PHẦN II · Đúng / Sai (4 mệnh đề a, b, c, d)',
        _ => 'PHẦN III · Trả lời ngắn (Tự điền đáp số)',
      };

  static String bandLabelVi(int band) => switch (band.clamp(1, 4)) {
        1 => 'Cơ bản',
        2 => 'Trọng tâm trên lớp',
        3 => 'Thực chiến',
        _ => 'Nâng cao',
      };

  static String currentCurriculumBannerVi(String? gradeBand, {int? month}) {
    final int m = month ?? DateTime.now().month;
    final String grade = SoloTrainingQuestionBank.normalizeGradeBand(gradeBand);
    if (grade == 'Lớp 12') {
      if (m == 11 || m == 12 || m == 1) {
        return 'Tháng $m · Bài đang học trên lớp: Vectơ không gian, Tọa độ Oxyz & Thống kê ghép nhóm';
      }
      if (m >= 2 && m <= 4) {
        return 'Tháng $m · Bài học kỳ 2: Nguyên hàm - Tích phân, Mặt phẳng - Đường thẳng - Mặt cầu Oxyz & Xác suất';
      }
      if (m >= 5 && m <= 8) {
        return 'Tháng $m · Tổng ôn nước rút đủ 3 phần: Chọn 1 đáp án · Đúng/Sai · Điền đáp số';
      }
      return 'Tháng $m · Đầu học kỳ 1: Khảo sát đồ thị hàm số & Vectơ trong không gian';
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
    if (u == 'INFORMATICS' || u == 'TIN_HOC') return 'TIN_HOC';
    if (u == 'TECHNOLOGY_IND' || u == 'CONG_NGHE_CN' || u == 'TECHNOLOGY' || u == 'CONG_NGHE') return 'CONG_NGHE_CN';
    if (u == 'TECHNOLOGY_AGRI' || u == 'CONG_NGHE_NN') return 'CONG_NGHE_NN';
    if (u == 'HISTORY' || u == 'LICH_SU') return 'LICH_SU';
    if (u == 'GEOGRAPHY' || u == 'DIA_LY') return 'DIA_LY';
    if (u == 'GDCD' || u == 'GDKT&PL' || u == 'GDKT_PL') return 'GDKT_PL';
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
      keyFormulaVi:
          'Hình hộp ABCD.A\'B\'C\'D\': C\' = B + D + A\' - 2A (nhớ hệ số -2A!).',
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
          textVi:
              'Sau t = 2 giây kể từ lúc ở M, UAV bay tới vị trí N(4; 5; 1).',
          isTrue: true,
          explanationVi:
              'a) Đúng: r(2) = M + 2v = (2 + 2; 1 + 4; 3 - 2) = (4; 5; 1).',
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
      keyFormulaVi:
          'd(M, Oz) = √(xM² + yM²); còn d(M, (Oxy)) = |zM| — tuyệt đối không nhầm!',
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
      shortAnswerUnitHintVi:
          'Điền số nguyên hoặc số thập phân (chấp nhận cả dấu phẩy "," và dấu chấm ".").',
      numericTrapsVi: <String, String>{
        '8':
            'Lỗi bỏ quên hệ số tổng tâm tỉ cự k = 1 + 2 = 3: bạn đã lấy MI_min = 5 thay vì |MA + 2MB|_min = 3 × MI_min = 15 (nên tính ra 3 + 0 + 5 = 8 thay vì 18)!',
        '15':
            'Bạn mới tính đúng |MA + 2MB|_min = 15 nhưng quên cộng hoành độ a = 3 và tung độ b = 0 của điểm M(3; 0; 0) vào biểu thức T!',
        '3':
            'Bạn mới tìm được a + b = 3 của điểm hình chiếu M(3; 0; 0), chưa cộng giá trị nhỏ nhất |MA + 2MB|_min = 15!',
      },
      stepByStepFixVi:
          'Bước 1: Gọi điểm tâm tỉ cự I thỏa vectơ IA + 2·vectơ IB = 0 ⇒ I = (A + 2B)/3 = ((1+8)/3; (2-2)/3; (3+12)/3) = (3; 0; 5).\n'
          'Bước 2: Thu gọn |MA + 2MB| = |3·MI| = 3·MI. Vì M ∈ (Oxy) nên MI nhỏ nhất khi M là hình chiếu vuông góc của I lên (Oxy) ⇒ M(3; 0; 0) (a = 3, b = 0) và MI_min = |zI| = 5.\n'
          'Bước 3: Suy ra |MA + 2MB|_min = 3 × 5 = 15 ⇒ T = 3 + 0 + 15 = 18.',
      keyFormulaVi:
          'Tâm tỉ cự: k₁·MA + k₂·MB = (k₁ + k₂)·MI với I = (k₁A + k₂B)/(k₁ + k₂).',
    ),
    DiagnosticQuestion(
      id: 'diag_toan12_tiem_can_review_b3',
      subjectCode: 'TOAN',
      subjectLabelVi: 'Toán',
      gradeBand: 'Lớp 12',
      topicId: 'toan12_tiem_can_nang_cao',
      topicTitleVi: 'Khử dạng 0/0 khi tìm đường tiệm cận',
      examPart: 1,
      examPartLabelVi: 'Phần 1 · Chọn 1 đáp án',
      questionFormat: 'mcq',
      isReviewTopic: true,
      difficultyBand: 3,
      difficultyLabelVi: 'Luyện tập tổng hợp',
      prompt:
          'Tổng số đường tiệm cận đứng và tiệm cận ngang của đồ thị hàm số y = [√(x² + 9) - 3] / (x² - 4x) là:',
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
      keyFormulaVi:
          'Khi ôn Tiệm cận nâng cao: nghiệm mẫu làm tử = 0 phải nhân liên hợp kiểm tra khử dạng 0/0!',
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
        '40':
            'Lỗi lấy đầu mút khoảng (60 và 20 hoặc 80 và 40) trừ nhau mà chưa áp dụng công thức nội suy tứ phân vị mẫu ghép nhóm!',
        '68':
            'Đó là giá trị Q₃ = 68, bạn quên trừ Q₁ = 40 để ra khoảng tứ phân vị ΔQ = Q₃ - Q₁ = 28!',
      },
      stepByStepFixVi:
          'Bước 1: Cỡ mẫu n = 20 ⇒ n/4 = 5 (rơi đúng ranh giới nhóm 1 và nhóm 2) ⇒ Q₁ = 40.\n'
          'Bước 2: 3n/4 = 15; tần số tích lũy hai nhóm đầu là 5 + 8 = 13 < 15 nên Q₃ thuộc nhóm [60; 80) (tần số 5): Q₃ = 60 + [(15 - 13)/5] × 20 = 68.\n'
          'Bước 3: Khoảng tứ phân vị ΔQ = Q₃ - Q₁ = 68 - 40 = 28.',
      keyFormulaVi:
          'Qk = u_m + [(k·n/4 - C) / n_m] · (u_{m+1} - u_m); ΔQ = Q₃ - Q₁.',
    ),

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
      keyFormulaVi:
          'Đề cho góc β hợp với MẶT PHẲNG khung ⇒ góc pháp tuyến α = 90° - β; 1 cm² = 10⁻⁴ m².',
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
          explanationVi:
              'b) Đúng: F = B·I·L·sin30° = 0,2 × 4 × 0,5 × 0,5 = 0,2 N.',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi:
              'Khi xoay dây song song với các đường sức từ (α = 0°), lực từ đạt cực đại 0,4 N.',
          isTrue: false,
          explanationVi:
              'c) Sai: Khi α = 0° thì sin0° = 0 ⇒ lực từ F = 0 N (cực đại khi dây vuông góc đường sức α = 90°!).',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi:
              'Phương của lực từ luôn nằm trong mặt phẳng chứa đoạn dây và vectơ cảm ứng từ B.',
          isTrue: false,
          explanationVi:
              'd) Sai: Theo quy tắc bàn tay trái, lực từ F vuông góc với mặt phẳng chứa dòng điện và vectơ B!',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Áp dụng F = B·I·L·sinα = 0,2 × 4 × 0,5 × sin30° = 0,2 N (a, b Đúng).\n'
          'Bước 2: Xét α = 0° ⇒ sin0° = 0 ⇒ F = 0 (c Sai).\n'
          'Bước 3: Vectơ F vuông góc với cả dây dẫn và vectơ B (d Sai).',
      keyFormulaVi:
          'Lực từ F = B·I·L·sinα vuông góc mặt phẳng (I, B); dây song song từ trường thì F = 0.',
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
        '11.8':
            'Lỗi kinh điển quên đổi °C sang Kelvin: bạn đã lấy 1,8 × (177/27) = 11,8 atm thay vì đổi T₁ = 300 K và T₂ = 450 K!',
        '11,8':
            'Lỗi kinh điển quên đổi °C sang Kelvin: bạn đã lấy 1,8 × (177/27) = 11,8 atm thay vì đổi T₁ = 300 K và T₂ = 450 K!',
        '1.2':
            'Lỗi nghịch đảo tỉ số nhiệt độ: đẳng tích thì p tỉ lệ THUẬN với T, không phải tỉ lệ nghịch!',
      },
      stepByStepFixVi:
          'Bước 1: Đổi nhiệt độ sang Kelvin: T₁ = 27 + 273 = 300 K; T₂ = 177 + 273 = 450 K.\n'
          'Bước 2: Bình kín dung tích không đổi (đẳng tích): p₂ / p₁ = T₂ / T₁.\n'
          'Bước 3: p₂ = 1,8 × (450 / 300) = 1,8 × 1,5 = 2,7 atm.',
      keyFormulaVi:
          'Mọi bài Khí lý tưởng: luôn đổi T(K) = t(°C) + 273 trước tiên!',
    ),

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
      keyFormulaVi:
          '1 mắt xích C₆H₁₀O₅ (M = 162) → 2 C₂H₅OH (M = 46); tính sản phẩm nhớ nhân H%.',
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
          textVi:
              'Phenyl axetat phản ứng với NaOH theo tỉ lệ mol tối đa 1 : 2 tạo hai muối và nước.',
          isTrue: true,
          explanationVi:
              'a) Đúng: CH₃COOC₆H₅ + 2NaOH → CH₃COONa + C₆H₅ONa + H₂O.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi: 'Phản ứng sinh ra ancol benzylic C₆H₅CH₂OH.',
          isTrue: false,
          explanationVi:
              'b) Sai: Đây là este của phenol (gốc -C₆H₅ gắn trực tiếp vào O), không sinh ra ancol!',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi: 'Số mol NaOH còn dư sau phản ứng là 0,05 mol.',
          isTrue: true,
          explanationVi:
              'c) Đúng: n(NaOH phản ứng) = 2 × 0,1 = 0,20 mol ⇒ n(NaOH dư) = 0,25 - 0,20 = 0,05 mol.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi:
              'Khối lượng chất rắn khan thu được sau khi cô cạn là 19,8 gam.',
          isTrue: false,
          explanationVi:
              'd) Sai: m(rắn khan) gồm hai muối (0,1×82 + 0,1×116 = 19,8 g) CỘNG thêm 0,05 mol NaOH dư (2,0 g) = 21,8 gam!',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Viết phương trình CH₃COOC₆H₅ + 2NaOH → CH₃COONa + C₆H₅ONa + H₂O (a Đúng, b Sai).\n'
          'Bước 2: Tính NaOH dư = 0,25 - 0,20 = 0,05 mol (c Đúng).\n'
          'Bước 3: Bảo toàn khối lượng m(rắn) = m(este) + m(NaOH ban đầu) - m(H₂O) = 13,6 + 10,0 - 1,8 = 21,8 gam (d Sai).',
      keyFormulaVi:
          'Cô cạn dung dịch kiềm dư: m(rắn khan) = m(các muối) + m(kiềm còn dư)!',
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
        '30,4':
            'Lỗi quên hệ số 3 gốc axit béo trong chất béo: 1 mol triolein tạo ra 3 mol muối C₁₇H₃₃COONa!',
        '30.4':
            'Lỗi quên hệ số 3 gốc axit béo trong chất béo: 1 mol triolein tạo ra 3 mol muối C₁₇H₃₃COONa!',
      },
      stepByStepFixVi: 'Bước 1: n(triolein) = 88,4 / 884 = 0,1 mol.\n'
          'Bước 2: 1 phân tử chất béo thủy phân tạo 3 phân tử muối ⇒ n(muối) = 3 × 0,1 = 0,3 mol.\n'
          'Bước 3: m(C₁₇H₃₃COONa) = 0,3 × 304 = 91,2 gam.',
      keyFormulaVi: '(RCOO)₃C₃H₅ + 3NaOH → 3RCOONa + C₃H₅(OH)₃.',
    ),

    DiagnosticQuestion(
      id: 'diag_anh12_leaflet_p1',
      subjectCode: 'TIENG_ANH',
      subjectLabelVi: 'Tiếng Anh',
      gradeBand: 'Lớp 12',
      topicId: 'anh12_leaflet_cloze',
      topicTitleVi: 'Điền khuyết Tờ rơi Sống Xanh',
      examPart: 1,
      examPartLabelVi: 'MULTIPLE CHOICE · Green Campus Leaflet Cloze',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Chuẩn Đề Mới)',
      contextPassageVi:
          'GREEN CAMPUS INITIATIVE — SMALL HABITS, LASTING IMPACT!\n'
          'Every week, thousands of single-use plastic cups are thrown away after morning classes. '
          'Join our student-led campaign to (1) ____ unnecessary plastic waste! '
          'Students bringing reusable bottles to the campus cafe will receive a 15% discount, '
          '____ (2) encourages everyone to build sustainable daily routines.',
      prompt:
          'Choose the option that best fits BOTH blanks (1) and (2) in the leaflet above:',
      options: <String>[
        '(1) cut down on  |  (2) which',
        '(1) put up with  |  (2) that',
        '(1) look forward to  |  (2) who',
        '(1) run out of  |  (2) what',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: "cut down on" = cắt giảm lượng rác thải nhựa; sau dấu phẩy thay cho cả mệnh đề phía trước bắt buộc dùng "which".',
        'Lỗi đôi: "put up with" nghĩa là chịu đựng, và sau dấu phẩy TUYỆT ĐỐI KHÔNG dùng đại từ quan hệ "that"!',
        'Lỗi nghĩa & đại từ: "look forward to" = mong đợi; "who" không thay thế cho sự việc phía trước.',
        'Lỗi ngữ pháp: "what" không dùng làm đại từ quan hệ nối tiếp sau dấu phẩy.',
      ],
      stepByStepFixVi:
          'Bước 1: Chỗ trống (1) đi với "plastic waste" trong tờ rơi sống xanh ⇒ chọn phrasal verb cắt giảm "cut down on".\n'
          'Bước 2: Chỗ trống (2) đứng ngay sau dấu phẩy bổ sung ý cho cả mệnh đề phía trước.\n'
          'Bước 3: Chọn "which" (loại "that", "who", "what").',
      howToFixApproachVi:
          'Gặp cấu trúc `[Mệnh đề hoàn chỉnh], ____ + V_số_ít`: khoanh ngay `which`, gạch bỏ `that` và `what`!',
      keyFormulaVi:
          'cut down on sth = reduce sth; `Clause, which + V(singular)`.',
    ),
    DiagnosticQuestion(
      id: 'diag_anh12_arrangement_p1',
      subjectCode: 'TIENG_ANH',
      subjectLabelVi: 'Tiếng Anh',
      gradeBand: 'Lớp 12',
      topicId: 'anh12_paragraph_arrangement',
      topicTitleVi: 'Sắp xếp Đoạn văn Học thuật a–b–c–d–e',
      examPart: 1,
      examPartLabelVi: 'MULTIPLE CHOICE · Paragraph Arrangement (a–e)',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng (Chuẩn Đề Mới)',
      contextPassageVi:
          'a. Moreover, digital flashcards space out reviews automatically based on how well you recall each concept.\n'
          'b. Consequently, students retain complex formulas far longer without exhausting late-night cramming.\n'
          'c. Active recall has proven significantly more effective than passively re-reading textbook chapters.\n'
          'd. Instead of highlighting whole pages, learners test themselves on key questions right after class.\n'
          'e. Combined with a consistent morning study routine, this method builds lasting exam confidence.',
      prompt: 'Choose the correct logical sequence of sentences (a–e):',
      options: <String>[
        'c - d - a - b - e',
        'c - a - b - d - e',
        'd - c - b - a - e',
        'a - c - d - e - b',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: c (câu chủ đề) → d (triển khai "Instead of...") → a (bổ sung "Moreover...") → b (hệ quả "Consequently...") → e (kết đoạn).',
        'Lỗi đứt mạch: đặt "Moreover" (a) và "Consequently" (b) trước cả câu giải thích cách thực hiện (d).',
        'Lỗi thiếu tiền đề: câu d mở đầu bằng "Instead of..." cần câu chủ đề c đứng trước.',
        'Lỗi mở đoạn bằng liên từ bổ sung "Moreover" (a).',
      ],
      stepByStepFixVi:
          'Bước 1: Tìm câu chủ đề không chứa từ nối phụ thuộc ⇒ câu c đứng đầu.\n'
          'Bước 2: Câu d ("Instead of highlighting...") đối chiếu trực tiếp với "passively re-reading" ở cuối câu c ⇒ c - d.\n'
          'Bước 3: Nối tiếp bổ sung a ("Moreover") → hệ quả b ("Consequently") → kết luận e ⇒ c - d - a - b - e.',
      howToFixApproachVi:
          'Khoanh từ nối đầu mỗi câu (`Instead of`, `Moreover`, `Consequently`) trước khi dịch chi tiết!',
      keyFormulaVi:
          'Topic Sentence → Contrast/Detail → Addition (Moreover) → Result (Consequently).',
    ),
    DiagnosticQuestion(
      id: 'diag_su12_hiep_dinh_p1',
      subjectCode: 'LICH_SU',
      subjectLabelVi: 'Lịch sử',
      gradeBand: 'Lớp 12',
      topicId: 'su12_ngoai_giao_khang_chien',
      topicTitleVi: 'So sánh Hiệp định Giơ-ne-vơ 1954 & Hiệp định Pa-ri 1973',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 đáp án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Điểm tương đồng có tính nguyên tắc giữa Hiệp định Giơ-ne-vơ năm 1954 về Đông Dương và Hiệp định Pa-ri năm 1973 về Việt Nam là các nước tham dự đều cam kết:',
      options: <String>[
        'Tôn trọng các quyền dân tộc cơ bản: độc lập, chủ quyền, thống nhất và toàn vẹn lãnh thổ của Việt Nam',
        'Rút toàn bộ quân đội nước ngoài và lực lượng vũ trang cách mạng ra khỏi miền Nam',
        'Lấy vĩ tuyến 17 làm biên giới quốc gia lâu dài giữa hai nhà nước riêng biệt',
        'Giao quyền tổ chức tổng tuyển cử cho Hội đồng Bảo an Liên hợp quốc',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Cả hai văn kiện pháp lý quốc tế đều ghi nhận 4 quyền dân tộc cơ bản của Việt Nam.',
        'Lỗi đánh đồng bố trí lực lượng: năm 1973 quân Mỹ rút về nước nhưng lực lượng vũ trang cách mạng ta giữ nguyên vị trí ở miền Nam!',
        'Lỗi sai bản chất: vĩ tuyến 17 chỉ là giới tuyến quân sự tạm thời, không phải biên giới quốc gia.',
        'Lỗi sai chủ thể tổ chức tổng tuyển cử.',
      ],
      stepByStepFixVi:
          'Bước 1: Đối chiếu điều khoản pháp lý mở đầu của cả Giơ-ne-vơ 1954 và Pa-ri 1973 ⇒ cùng công nhận 4 quyền dân tộc cơ bản.\n'
          'Bước 2: Loại phương án B vì Pa-ri 1973 không chuyển quân tập kết hai miền như 1954.\n'
          'Bước 3: Loại C vì vĩ tuyến 17 chỉ là giới tuyến tạm thời.',
      howToFixApproachVi:
          'Khi so sánh 1954 và 1973: Điểm giống = Quyền dân tộc cơ bản; Điểm khác then chốt = 1973 quân ta ở lại miền Nam.',
      keyFormulaVi:
          'Điểm chung 1954 & 1973: Công nhận Độc lập – Chủ quyền – Thống nhất – Toàn vẹn lãnh thổ.',
    ),
    DiagnosticQuestion(
      id: 'diag_su12_doi_moi_p2',
      subjectCode: 'LICH_SU',
      subjectLabelVi: 'Lịch sử',
      gradeBand: 'Lớp 12',
      topicId: 'su12_cong_cuoc_doi_moi',
      topicTitleVi: 'Đường lối Đổi mới đất nước từ tháng 12-1986 (Có Tư liệu)',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai có Đoạn tư liệu',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      contextPassageVi: 'ĐOẠN TƯ LIỆU:\n'
          '"Đại hội đại biểu toàn quốc lần thứ VI của Đảng (tháng 12-1986) khẳng định: Đổi mới không phải là thay đổi mục tiêu chủ nghĩa xã hội '
          'mà làm cho mục tiêu ấy được thực hiện có hiệu quả bằng những quan niệm đúng đắn về chủ nghĩa xã hội, những hình thức, bước đi và biện pháp thích hợp; '
          'lấy đổi mới kinh tế làm trọng tâm, đồng thời từng bước đổi mới chính trị."',
      prompt:
          'Đọc đoạn tư liệu trên và xét tính Đúng / Sai của 4 nhận định lịch sử:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi:
              'Công cuộc Đổi mới từ năm 1986 kiên định mục tiêu chủ nghĩa xã hội trên cơ sở bước đi và biện pháp phù hợp thực tiễn.',
          isTrue: true,
          explanationVi:
              'a) Đúng: Khớp trực tiếp luận điểm mở đầu trong đoạn tư liệu.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi:
              'Đường lối Đổi mới xác định lấy cải tổ triệt để hệ thống chính trị làm điều kiện tiên quyết đi trước đổi mới kinh tế.',
          isTrue: false,
          explanationVi:
              'b) Sai: Tư liệu khẳng định "lấy đổi mới kinh tế làm trọng tâm, đồng thời từng bước đổi mới chính trị"!',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi:
              'Về kinh tế, Việt Nam xóa bỏ cơ chế tập trung quan liêu bao cấp, phát triển kinh tế hàng hóa nhiều thành phần.',
          isTrue: true,
          explanationVi:
              'c) Đúng: Đây là nội dung cốt lõi của trọng tâm đổi mới kinh tế Đại hội VI.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi:
              'Công cuộc Đổi mới chỉ bắt nguồn từ sức ép bên ngoài chứ không xuất phát từ khủng hoảng kinh tế – xã hội trong nước.',
          isTrue: false,
          explanationVi:
              'd) Sai: Yêu cầu khắc phục khủng hoảng kinh tế – xã hội trong nước là nguyên nhân khách quan quyết định.',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Đối chiếu câu 1 tư liệu ("không phải thay đổi mục tiêu CNXH") ⇒ a) Đúng.\n'
          'Bước 2: Đối chiếu cụm "lấy đổi mới kinh tế làm trọng tâm" ⇒ b) đảo ngược thành chính trị đi trước nên Sai.\n'
          'Bước 3: Liên hệ nội dung xóa bỏ bao cấp (c Đúng) và nguyên nhân nội tại quyết định (d Sai).',
      howToFixApproachVi:
          'Với câu Đúng/Sai Lịch sử có tư liệu: kiểm tra các từ chỉ thứ tự ưu tiên ("trọng tâm", "đi trước", "duy nhất") rất hay cài bẫy đảo vế!',
      keyFormulaVi:
          'Đổi mới 1986: Giữ vững mục tiêu CNXH + Trọng tâm là Đổi mới Kinh tế.',
    ),
    DiagnosticQuestion(
      id: 'diag_dia12_dbscl_p1',
      subjectCode: 'DIA_LY',
      subjectLabelVi: 'Địa lí',
      gradeBand: 'Lớp 12',
      topicId: 'dia12_vung_kinh_te',
      topicTitleVi: 'Phát triển nông nghiệp bền vững vùng ĐBSCL',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 đáp án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Giải pháp trọng tâm nhằm nâng cao giá trị gia tăng và thích ứng biến đổi khí hậu cho nông nghiệp vùng Đồng bằng sông Cửu Long hiện nay là:',
      options: <String>[
        'Chuyển đổi cơ cấu cây trồng – vật nuôi gắn với chế biến sâu và nông nghiệp phát thải thấp',
        'Mở rộng tối đa diện tích độc canh lúa 3 vụ trên toàn bộ vùng ven biển',
        'Khai thác rừng ngập mặn tự nhiên để mở rộng diện tích cây công nghiệp',
        'Chỉ sản xuất nông sản thô tiêu thụ nội vùng, hạn chế xuất khẩu',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Chuyển đổi thuận thiên kết hợp chế biến sâu vừa thích ứng xâm nhập mặn vừa nâng cao giá trị xuất khẩu.',
        'Lỗi chạy theo diện tích thô: độc canh lúa 3 vụ ven biển gặp rủi ro lớn khi hạn mặn.',
        'Lỗi vi phạm bảo vệ sinh thái rừng ngập mặn ven biển.',
        'Lỗi ngược xu thế nông nghiệp hàng hóa hội nhập.',
      ],
      stepByStepFixVi:
          'Bước 1: Xác định hai mục tiêu đề hỏi: "nâng cao giá trị gia tăng" và "thích ứng biến đổi khí hậu".\n'
          'Bước 2: "Giá trị gia tăng" gắn với công nghiệp chế biến sâu; "thích ứng BĐKH" gắn với chuyển đổi cơ cấu cây trồng – thủy sản.\n'
          'Bước 3: Chọn phương án A.',
      howToFixApproachVi:
          'Gạch chân cụm "nâng cao giá trị gia tăng" ⇒ luôn đi liền từ khóa "chế biến sâu / công nghệ cao / chuỗi giá trị".',
      keyFormulaVi:
          'ĐBSCL bền vững = Chuyển đổi cơ cấu thuận thiên + Chế biến sâu.',
    ),
    DiagnosticQuestion(
      id: 'diag_dia12_bang_so_lieu_p2',
      subjectCode: 'DIA_LY',
      subjectLabelVi: 'Địa lí',
      gradeBand: 'Lớp 12',
      topicId: 'dia12_cong_nghiep_nang_luong',
      topicTitleVi: 'Phân tích Bảng số liệu cơ cấu nguồn điện Việt Nam',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai có Bảng số liệu',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      contextPassageVi:
          'BẢNG SỐ LIỆU CƠ CẤU SẢN LƯỢNG ĐIỆN PHÁT RA CỦA VIỆT NAM (Đơn vị: %)\n'
          '• Năm 2015: Thủy điện 37,2% | Nhiệt điện 60,4% | Năng lượng tái tạo (gió, mặt trời) 0,4% | Khác 2,0%.\n'
          '• Năm 2024: Thủy điện 28,5% | Nhiệt điện 55,0% | Năng lượng tái tạo (gió, mặt trời) 14,8% | Khác 1,7%.',
      prompt:
          'Căn cứ vào bảng số liệu trên, xét tính Đúng / Sai của 4 nhận định sau:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi:
              'Tỉ trọng năng lượng tái tạo tăng thêm 14,4 điểm phần trăm giai đoạn 2015–2024.',
          isTrue: true,
          explanationVi: 'a) Đúng: 14,8% - 0,4% = +14,4 điểm phần trăm.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi:
              'Sản lượng thủy điện thực tế (tỉ kWh) năm 2024 chắc chắn thấp hơn năm 2015 do tỉ trọng giảm từ 37,2% xuống 28,5%.',
          isTrue: false,
          explanationVi:
              'b) Sai: Bảng chỉ cho TỈ TRỌNG (%), không cho quy mô tổng từng năm nên không được suy ra sản lượng tuyệt đối giảm!',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi:
              'Cơ cấu nguồn điện chuyển dịch theo hướng tăng năng lượng sạch, phù hợp mục tiêu giảm phát thải ròng.',
          isTrue: true,
          explanationVi: 'c) Đúng: Tỉ trọng điện gió và mặt trời tăng nhanh.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi:
              'Biểu đồ thích hợp nhất thể hiện cơ cấu nguồn điện qua 2 mốc năm 2015 và 2024 là biểu đồ đường.',
          isTrue: false,
          explanationVi:
              'd) Sai: Thể hiện cơ cấu (%) của 2 năm phải chọn biểu đồ TRÒN hoặc CỘT CHỒNG, không dùng biểu đồ đường!',
        ),
      ],
      stepByStepFixVi: 'Bước 1: Lấy 14,8% - 0,4% = 14,4 điểm % ⇒ a) Đúng.\n'
          'Bước 2: Đơn vị bảng là `%` (không có tổng số tỉ kWh) ⇒ kết luận sản lượng tuyệt đối giảm ở b) là Sai.\n'
          'Bước 3: Xu hướng năng lượng sạch (c Đúng); cơ cấu 2 năm dùng biểu đồ tròn (d Sai).',
      howToFixApproachVi:
          'Luôn nhìn ĐƠN VỊ góc phải bảng số liệu đầu tiên: nếu là `%`, bác bỏ ngay mọi ý khẳng định số lượng tuyệt đối tăng/giảm!',
      keyFormulaVi:
          'Bảng `%` không có tổng quy mô ⇒ Không suy diễn lượng tuyệt đối; Cơ cấu 2 năm ⇒ Biểu đồ Tròn.',
    ),
    DiagnosticQuestion(
      id: 'diag_gdktpl12_csr_p1',
      subjectCode: 'GDKT_PL',
      subjectLabelVi: 'GDKT & PL',
      gradeBand: 'Lớp 12',
      topicId: 'gdktpl12_trach_nhiem_xa_hoi',
      topicTitleVi: 'Trách nhiệm xã hội của doanh nghiệp (Pháp lý & Kinh tế)',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 đáp án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      prompt:
          'Doanh nghiệp X vận hành hệ thống xử lý nước thải đạt chuẩn quốc gia, nộp thuế đúng hạn và đóng đủ bảo hiểm xã hội cho người lao động. Doanh nghiệp X đang thực hiện tốt:',
      options: <String>[
        'Trách nhiệm pháp lý và trách nhiệm kinh tế – môi trường bền vững',
        'Chỉ trách nhiệm nhân đạo từ thiện tự nguyện không bắt buộc',
        'Quyền miễn trừ thanh tra của cơ quan quản lý nhà nước',
        'Trách nhiệm hình sự đối với người tiêu dùng',
      ],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Nộp thuế, BHXH và đạt chuẩn xả thải là nghĩa vụ pháp lý bắt buộc gắn với kinh tế bền vững.',
        'Lỗi nhầm nghĩa vụ luật định (thuế, BHXH, môi trường) sang từ thiện tự nguyện.',
        'Lỗi sai pháp luật: mọi doanh nghiệp đều chịu sự quản lý nhà nước theo luật.',
        'Lỗi dùng sai thuật ngữ trách nhiệm hình sự.',
      ],
      stepByStepFixVi:
          'Bước 1: Xác định nộp thuế, đóng BHXH, xử lý nước thải là quy định bắt buộc của pháp luật.\n'
          'Bước 2: Gắn hành vi trên với trách nhiệm pháp lý và phát triển bền vững.\n'
          'Bước 3: Chọn A.',
      howToFixApproachVi:
          'Phân biệt: Thuế + BHXH + Môi trường = Pháp lý bắt buộc; Ủng hộ quỹ khuyến học / đồng bào lũ lụt = Nhân văn tự nguyện.',
      keyFormulaVi:
          'CSR Pháp lý = Tuân thủ Luật Thuế, Luật Lao động – BHXH, Luật Bảo vệ Môi trường.',
    ),
    DiagnosticQuestion(
      id: 'diag_gdktpl12_bao_hiem_p2',
      subjectCode: 'GDKT_PL',
      subjectLabelVi: 'GDKT & PL',
      gradeBand: 'Lớp 12',
      topicId: 'gdktpl12_bao_hiem_an_sinh',
      topicTitleVi:
          'Tình huống Pháp luật về Bảo hiểm xã hội & Hợp đồng lao động',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai theo Tình huống',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      contextPassageVi: 'TÌNH HUỐNG:\n'
          'Chị M ký hợp đồng lao động xác định thời hạn 24 tháng với Công ty K. Hàng tháng Công ty K trích tiền lương của chị M '
          'và đóng phần trách nhiệm của người sử dụng lao động vào quỹ Bảo hiểm xã hội (BHXH) và Bảo hiểm y tế (BHYT). '
          'Khi chị M nghỉ sinh con theo quy định, chị M được cơ quan BHXH chi trả chế độ thai sản.',
      prompt:
          'Dựa vào tình huống trên và quy định pháp luật hiện hành, xét tính Đúng / Sai của 4 nhận định:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi:
              'Chị M thuộc đối tượng tham gia bảo hiểm xã hội bắt buộc theo hợp đồng lao động 24 tháng.',
          isTrue: true,
          explanationVi:
              'a) Đúng: Người làm việc theo HĐLĐ từ đủ 1 tháng trở lên thuộc diện tham gia BHXH bắt buộc.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi:
              'Toàn bộ mức đóng BHXH bắt buộc hàng tháng đều trừ 100% vào tiền lương của riêng chị M, Công ty K không phải đóng.',
          isTrue: false,
          explanationVi:
              'b) Sai: Quỹ BHXH bắt buộc có sự đóng góp từ cả người sử dụng lao động (Công ty K) và người lao động (chị M)!',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi:
              'Khoản trợ cấp thai sản giúp bù đắp một phần thu nhập cho chị M trong thời gian nghỉ sinh con.',
          isTrue: true,
          explanationVi:
              'c) Đúng: Bản chất BHXH là thay thế/bù đắp một phần thu nhập khi ốm đau, thai sản, tai nạn lao động, hưu trí.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi:
              'Bảo hiểm xã hội mà chị M tham gia là loại hình bảo hiểm thương mại nhằm mục tiêu tìm kiếm lợi nhuận cho doanh nghiệp bảo hiểm.',
          isTrue: false,
          explanationVi:
              'd) Sai: BHXH do Nhà nước tổ chức thực hiện vì mục tiêu an sinh xã hội phi lợi nhuận (khác bảo hiểm thương mại)!',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: HĐLĐ 24 tháng ⇒ thuộc diện BHXH bắt buộc (a Đúng).\n'
          'Bước 2: Cả Công ty K và chị M cùng đóng quỹ (b Sai).\n'
          'Bước 3: Chế độ thai sản bù đắp thu nhập (c Đúng) và BHXH hoạt động phi lợi nhuận vì an sinh xã hội (d Sai).',
      howToFixApproachVi:
          'Nhớ 2 ranh giới: BHXH/BHYT = Nhà nước tổ chức, phi lợi nhuận, cùng đóng; Bảo hiểm thương mại = Doanh nghiệp kinh doanh có lợi nhuận, tự nguyện thỏa thuận.',
      keyFormulaVi:
          'BHXH bắt buộc: Người lao động + Người sử dụng lao động cùng đóng · Mục tiêu phi lợi nhuận.',
    ),
    DiagnosticQuestion(
      id: 'diag_sinh12_mach_bo_sung_p1',
      subjectCode: 'SINH_HOC',
      subjectLabelVi: 'Sinh học',
      gradeBand: 'Lớp 12',
      topicId: 'sinh12_phien_ma_dich_ma',
      topicTitleVi:
          'Bẫy Mạch bổ sung (5\'→3\') vs Mạch gốc (3\'→5\') khi Phiên mã',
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
      keyFormulaVi:
          'Đề cho Mạch bổ sung 5\'→3\': chỉ cần thay T → U là ra ngay mARN 5\'→3\'!',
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
      keyFormulaVi:
          'Tương đồng (giống nhau) → Ẩn dụ; Gần gũi (bộ phận, trang phục) → Hoán dụ.',
    ),
    DiagnosticQuestion(
      id: 'diag_van12_nghi_luan_p2',
      subjectCode: 'NGU_VAN',
      subjectLabelVi: 'Ngữ văn',
      gradeBand: 'Lớp 12',
      topicId: 'van12_doc_hieu_nghi_luan',
      topicTitleVi:
          'Đọc hiểu văn bản nghị luận hiện đại (Đúng / Sai có ngữ liệu)',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai theo Ngữ liệu',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng',
      contextPassageVi: 'NGỮ LIỆU NGHỊ LUẬN:\n'
          '"Kỷ luật tự giác không phải chiếc lồng giam hãm tự do sáng tạo, mà chính là đường ray giúp đoàn tàu khát vọng '
          'không trật bánh trước những xao nhãng ngắn hạn của đời sống số."',
      prompt:
          'Đọc đoạn ngữ liệu nghị luận trên và xét tính Đúng / Sai của 4 nhận định:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi:
              'Đoạn trích kết hợp thao tác bác bỏ định kiến ("không phải...") và khẳng định ("mà chính là...").',
          isTrue: true,
          explanationVi:
              'a) Đúng: Cấu trúc "không phải A mà chính là B" xác lập luận điểm sắc bén.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi:
              'Hình ảnh ẩn dụ "đường ray" khuyên người trẻ từ bỏ hoàn toàn tự do sáng tạo.',
          isTrue: false,
          explanationVi:
              'b) Sai: Kỷ luật được ví như đường ray bảo vệ và nâng đỡ khát vọng sáng tạo!',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi:
              'Cụm từ "xao nhãng ngắn hạn của đời sống số" gắn luận điểm với bối cảnh thực tiễn hiện đại.',
          isTrue: true,
          explanationVi:
              'c) Đúng: Tăng tính thời sự và sức thuyết phục cho văn bản nghị luận.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi:
              'Phương thức biểu đạt chính của đoạn trích là hành chính – công vụ.',
          isTrue: false,
          explanationVi: 'd) Sai: Phương thức biểu đạt chính là Nghị luận.',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Xác định cấu trúc bác bỏ kết hợp khẳng định (a Đúng).\n'
          'Bước 2: Giải mã ẩn dụ "đường ray giữ đoàn tàu không trật bánh" ⇒ bổ trợ cho khát vọng (b Sai).\n'
          'Bước 3: Nhận diện tính thời sự đời sống số (c Đúng) và phương thức nghị luận (d Sai).',
      keyFormulaVi:
          'Cấu trúc "Không phải A, mà chính là B" = Bác bỏ nhận thức sai + Khẳng định bản chất.',
    ),
    DiagnosticQuestion(
      id: 'diag_tin12_binsearch_p1',
      subjectCode: 'TIN_HOC',
      subjectLabelVi: 'Tin học',
      gradeBand: 'Lớp 12',
      topicId: 'tin12_thuat_toan_ai',
      topicTitleVi: 'Tìm kiếm nhị phân O(log n) trong Hệ thống Kho vận thực tế',
      examPart: 1,
      examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 đáp án',
      questionFormat: 'mcq',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng thực tế',
      prompt:
          'Hệ thống điều phối kho vận thông minh tra cứu mã kiện hàng bằng thuật toán Tìm kiếm nhị phân trên danh sách đã sắp xếp gồm 4.096 mã. Trong trường hợp xấu nhất, cần tối đa bao nhiêu phép so sánh?',
      options: <String>['13', '12', '2048', '64'],
      correctIndex: 0,
      optionMisconceptionsVi: <String>[
        'Chính xác: Với N = 4096 = 2¹², số phép so sánh tối đa là ⌊log₂(4096)⌋ + 1 = 12 + 1 = 13 bước.',
        'Lỗi quên cộng 1 bước kiểm tra phần tử duy nhất còn lại khi đoạn tìm kiếm thu về [mid..mid]!',
        'Lỗi nhầm sang chia đôi tuyến tính N/2.',
        'Lỗi nhầm sang căn bậc hai √4096 = 64.',
      ],
      stepByStepFixVi: 'Bước 1: Phân tích 4.096 = 2¹².\n'
          'Bước 2: Mỗi lần chia đôi giảm kích thước miền tìm kiếm đi một nửa; sau 12 lần còn 1 phần tử.\n'
          'Bước 3: Cộng 1 phép so sánh tại phần tử cuối ⇒ tối đa 12 + 1 = 13 phép so sánh.',
      keyFormulaVi: 'Số phép so sánh tối đa Tìm kiếm nhị phân: ⌊log₂(N)⌋ + 1.',
    ),
    DiagnosticQuestion(
      id: 'diag_tin12_html_sql_p2',
      subjectCode: 'TIN_HOC',
      subjectLabelVi: 'Tin học',
      gradeBand: 'Lớp 12',
      topicId: 'tin12_html_csdl_sql',
      topicTitleVi: 'Tổ chức bảng tra cứu điểm thi & Khóa liên kết dữ liệu',
      examPart: 2,
      examPartLabelVi: 'PHẦN II · Đúng / Sai tổ chức bảng dữ liệu',
      questionFormat: 'true_false_4',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng thực tế',
      prompt:
          'Nhóm học sinh thiết kế hệ thống tra cứu điểm thi THPT gồm hai bảng liên kết: bảng Hồ sơ thí sinh (Số báo danh, Họ tên) và bảng Kết quả thi (Số báo danh, Mã môn, Điểm số). Xét tính Đúng / Sai của 4 mệnh đề:',
      statements: <DiagnosticStatement>[
        DiagnosticStatement(
          key: 'a',
          textVi:
              'Bảng hiển thị điểm thi cần tách riêng hàng tiêu đề cột (Số báo danh, Họ tên, Điểm) với các hàng dữ liệu học sinh để người đọc tra cứu rõ ràng.',
          isTrue: true,
          explanationVi: 'a) Đúng: Tách hàng tiêu đề cột và hàng dữ liệu giúp trình bày bảng rõ nghĩa, dễ đọc.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi:
              'Trong bảng Kết quả thi, chỉ riêng cột Số báo danh đã đủ làm khóa chính duy nhất khi mỗi thí sinh dự thi 4 môn.',
          isTrue: false,
          explanationVi:
              'b) Sai: Một thí sinh có 4 dòng điểm nên Số báo danh bị lặp lại; khóa chính phải là cặp (Số báo danh, Mã môn)!',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi:
              'Gộp đường viền giữa các ô liền kề thành một nét đơn giúp bảng điểm gọn gàng, không bị rối mắt trên màn hình điện thoại.',
          isTrue: true,
          explanationVi: 'c) Đúng: Gộp viền ô liền kề giúp bảng hiển thị thanh thoát và dễ dò dòng.',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi:
              'Khi ghép hai bảng Hồ sơ thí sinh và Kết quả thi, không cần đối chiếu trùng cột Số báo danh mà vẫn lấy đúng điểm của từng người.',
          isTrue: false,
          explanationVi:
              'd) Sai: Bỏ điều kiện khớp Số báo danh sẽ ghép chéo điểm của thí sinh này sang thí sinh khác!',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Xác nhận nguyên tắc trình bày bảng: tách hàng tiêu đề cột (a Đúng) và gộp viền ô liền kề cho gọn (c Đúng).\n'
          'Bước 2: Xét quan hệ một thí sinh thi nhiều môn ⇒ khóa chính của bảng Kết quả thi phải gồm cả (Số báo danh, Mã môn) (b Sai).\n'
          'Bước 3: Ghép hai bảng bắt buộc phải đối chiếu khớp cột Số báo danh giữa hai bảng (d Sai).',
      keyFormulaVi:
          'Bảng chi tiết 1-nhiều dùng khóa ghép; liên kết hai bảng luôn đối chiếu khóa chung.',
    ),
    DiagnosticQuestion(
      id: 'diag_tin12_subnet_p3',
      subjectCode: 'TIN_HOC',
      subjectLabelVi: 'Tin học',
      gradeBand: 'Lớp 12',
      topicId: 'tin12_mang_may_tinh',
      topicTitleVi: 'Quy hoạch địa chỉ mạng phòng máy thực hành',
      examPart: 3,
      examPartLabelVi: 'PHẦN III · Trả lời ngắn (Tối đa 4 ký tự)',
      questionFormat: 'short_answer',
      difficultyBand: 3,
      difficultyLabelVi: 'Bậc 3/4 · Vận dụng thực tế',
      prompt:
          'Phòng máy thực hành của trường được chia một nhánh mạng có 5 bit dành cho phần đánh số máy (tổng cộng 2⁵ = 32 địa chỉ). Sau khi trừ 1 địa chỉ định danh nhánh mạng và 1 địa chỉ phát thông báo chung, có tối đa bao nhiêu địa chỉ hợp lệ cấp được cho các máy tính học sinh?',
      shortAnswerCanonical: '30',
      acceptedAnswers: <String>['30'],
      shortAnswerUnitHintVi: 'Điền số máy tính tối đa được cấp địa chỉ.',
      numericTrapsVi: <String, String>{
        '32':
            'Lỗi quên trừ 2 địa chỉ dành riêng (định danh mạng và phát chung): 2⁵ - 2 = 30!',
      },
      stepByStepFixVi:
          'Bước 1: Với 5 bit đánh số máy, tổng số địa chỉ tạo được là 2⁵ = 32 địa chỉ.\n'
          'Bước 2: Trừ 1 địa chỉ định danh mạng và 1 địa chỉ phát chung ⇒ 32 - 2 = 30 máy tính.',
      keyFormulaVi: 'Số máy tối đa = 2^k - 2 (với k là số bit đánh số máy).',
    ),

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
      prompt:
          'Giá trị của giới hạn L = lim(x→1) [√(x + 3) - 2] / (x - 1) bằng:',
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
      keyFormulaVi:
          'Dạng 0/0 chứa √A - B: nhân liên hợp (√A + B) để khử nhân tử gây 0.',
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
          explanationVi:
              'a) Đúng: u₃ = u₁ + 2d = 5 và 2u₁ + 5d = 14 ⇒ d = 14 - 10 = 4, u₁ = -3.',
        ),
        DiagnosticStatement(
          key: 'b',
          textVi: 'Số hạng đầu tiên của cấp số cộng là u₁ = 3.',
          isTrue: false,
          explanationVi:
              'b) Sai: u₁ = 5 - 2d = 5 - 8 = -3 (bẫy đổi dấu khi chuyển vế!).',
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
          explanationVi:
              'd) Sai: S₁₀ = 10 × [2×(-3) + 9×4] / 2 = 5 × 30 = 150 (160 là do nhầm n - 1 = 9 thành 10!).',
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
        '24':
            'Lỗi nhân tỉ số đồng dạng k = 2/3 thay vì BÌNH PHƯƠNG tỉ số đồng dạng k² = (2/3)² = 4/9 cho diện tích!',
      },
      stepByStepFixVi:
          'Bước 1: Mặt phẳng (α) // (ABCD) cắt các mặt bên theo thiết diện đồng dạng với đáy ABCD theo tỉ số k = SM/SA = 2/3.\n'
          'Bước 2: Tỉ số diện tích hai hình đồng dạng bằng BÌNH PHƯƠNG tỉ số đồng dạng: S(thiết diện) / S(ABCD) = k² = (2/3)² = 4/9.\n'
          'Bước 3: S(thiết diện) = 36 × (4/9) = 16.',
      keyFormulaVi:
          'Thiết diện song song đáy theo tỉ số k = SM/SA ⇒ S_thiết_diện = k² · S_đáy!',
    ),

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
      keyFormulaVi:
          '|a + b|² = |a|² + |b|² + 2|a||b|cos(a, b) (chú ý dấu + khác định lí cosin cạnh đối!).',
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
          explanationVi:
              'b) Đúng: BA = (-3; 3), BC = (-3; -3) ⇒ BA · BC = (-3)(-3) + 3(-3) = 0 ⇒ BA ⊥ BC.',
        ),
        DiagnosticStatement(
          key: 'c',
          textVi: 'Trọng tâm G của tam giác ABC có tọa độ là (3; -1,5).',
          isTrue: false,
          explanationVi:
              'c) Sai: Trọng tâm chia cho 3 (không phải chia 2!): G = ((1+4+1)/3; (2-1-4)/3) = (2; -1).',
        ),
        DiagnosticStatement(
          key: 'd',
          textVi: 'Diện tích tam giác ABC bằng 18.',
          isTrue: false,
          explanationVi:
              'd) Sai: BA = √18, BC = √18 ⇒ S = ½ · BA · BC = ½ × 18 = 9 (quên nhân ½!).',
        ),
      ],
      stepByStepFixVi:
          'Bước 1: Tính AB = (3; -3), BC = (-3; -3) ⇒ tích vô hướng = 0 nên vuông tại B (a, b Đúng).\n'
          'Bước 2: Trọng tâm G = (A + B + C)/3 = (2; -1) (c Sai).\n'
          'Bước 3: Diện tích tam giác vuông S = ½ · BA · BC = ½ · √18 · √18 = 9 (d Sai).',
      keyFormulaVi:
          'Trọng tâm G = (A + B + C)/3; diện tích tam giác vuông S = ½·cạnh_góc_vuông_1·cạnh_góc_vuông_2.',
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

  static int _dynamicGenerationSerial = 0;
  static List<DiagnosticQuestion> lastGeneratedSet =
      const <DiagnosticQuestion>[];
  static final Map<String, DiagnosticQuestion> _recentGeneratedById =
      <String, DiagnosticQuestion>{};

  static List<DiagnosticQuestion> _recordGenerated(
    List<DiagnosticQuestion> items,
  ) {
    lastGeneratedSet = items;
    for (final DiagnosticQuestion q in items) {
      _recentGeneratedById[q.id] = q;
    }
    if (_recentGeneratedById.length > 160) {
      final List<String> dropKeys = _recentGeneratedById.keys
          .take(_recentGeneratedById.length - 120)
          .toList(growable: false);
      for (final String k in dropKeys) {
        _recentGeneratedById.remove(k);
      }
    }
    return items;
  }

  static ({List<String> options, List<String> reasons, int correctIdx})
      _shuffleMcq(
    Random rng,
    List<String> options,
    List<String> reasons,
  ) {
    final List<int> idx = <int>[0, 1, 2, 3]..shuffle(rng);
    return (
      options: idx.map((int i) => options[i]).toList(growable: false),
      reasons: idx.map((int i) => reasons[i]).toList(growable: false),
      correctIdx: idx.indexOf(0),
    );
  }

  static List<DiagnosticQuestion> generateDynamicVnhsgeBackupSet({
    required String gradeBand,
    required String subjectCode,
    int? seedOverride,
  }) {
    _dynamicGenerationSerial += 1;
    final int seed = seedOverride ??
        (DateTime.now().microsecondsSinceEpoch ^
            (_dynamicGenerationSerial * 7919));
    final Random rng = Random(seed);
    final String normGrade =
        SoloTrainingQuestionBank.normalizeGradeBand(gradeBand);
    final String subj = normalizeSubjectCode(subjectCode);

    if (subj == 'TOAN') {
      const String badge = 'Bộ đề Toán THPT';
      final int pick = (_dynamicGenerationSerial + rng.nextInt(5)) % 5;
      late final DiagnosticQuestion p1;
      if (normGrade == 'Lớp 10') {
        final int hx = 1 + rng.nextInt(5);
        final int ky = -5 + rng.nextInt(9);
        final int cCoef = hx * hx + ky;
        final String cSign = cCoef >= 0 ? '+ $cCoef' : '- ${cCoef.abs()}';
        final ({
          List<String> options,
          List<String> reasons,
          int correctIdx
        }) sh = _shuffleMcq(
          rng,
          <String>[
            'I($hx; $ky)',
            'I(${-hx}; $ky)',
            'I(${2 * hx}; $cCoef)',
            'I($hx; $cCoef)',
          ],
          <String>[
            'Chính xác: x_I = -b/(2a) = $hx, y_I = y($hx) = $ky ⇒ I($hx; $ky).',
            'Lỗi quên dấu trừ trong công thức x_I = -b/(2a)!',
            'Lỗi quên chia 2a khi tính hoành độ đỉnh.',
            'Lỗi lấy hệ số tự do c làm tung độ đỉnh.',
          ],
        );
        p1 = DiagnosticQuestion(
          id: 'dyn_toan10_parabol_$seed',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: normGrade,
          topicId: 'ham_so_bac_hai_10',
          topicTitleVi: 'Hàm số bậc hai & Đỉnh Parabol (Lớp 10)',
          prompt:
              'Trong mặt phẳng Oxy, tọa độ đỉnh I của parabol (P): y = x² - ${2 * hx}x $cSign là:',
          options: sh.options,
          correctIndex: sh.correctIdx,
          optionMisconceptionsVi: sh.reasons,
          stepByStepFixVi:
              'Bước 1: a = 1, b = -${2 * hx}, c = $cCoef.\nBước 2: x_I = -b/(2a) = $hx; thay vào được y_I = $ky ⇒ I($hx; $ky).',
          keyFormulaVi: 'I(-b/(2a); f(-b/(2a))).',
          difficultyBand: 2,
          difficultyLabelVi: 'Thông hiểu – Vận dụng (7,5đ)',
          examPart: 1,
          examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án (Hàm số bậc hai)',
          sourceLabelVi: badge,
        );
      } else if (normGrade == 'Lớp 11') {
        final List<int> bases = <int>[2, 3, 5];
        final int baseA = bases[rng.nextInt(bases.length)];
        final int kExp = 2 + rng.nextInt(3);
        final int shift = 1 + rng.nextInt(6);
        final int powVal = pow(baseA, kExp).toInt();
        final int xSol = powVal + shift;
        final ({
          List<String> options,
          List<String> reasons,
          int correctIdx
        }) sh = _shuffleMcq(
          rng,
          <String>[
            'x = $xSol',
            'x = ${baseA * kExp + shift}',
            'x = ${powVal - shift}',
            'x = ${kExp + shift}',
          ],
          <String>[
            'Chính xác: ĐKXĐ x > $shift; x - $shift = $baseA^$kExp = $powVal ⇔ x = $xSol.',
            'Lỗi nhầm lũy thừa $baseA^$kExp thành phép nhân $baseA×$kExp!',
            'Lỗi chuyển vế -$shift không đổi dấu thành +$shift.',
            'Lỗi bỏ cơ số lôgarit trực tiếp mà không đội mũ.',
          ],
        );
        p1 = DiagnosticQuestion(
          id: 'dyn_toan11_log_$seed',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: normGrade,
          topicId: 'mu_va_logarit',
          topicTitleVi: 'Phương trình Mũ & Lôgarit (Lớp 11)',
          prompt: 'Nghiệm của phương trình log_$baseA(x - $shift) = $kExp là:',
          options: sh.options,
          correctIndex: sh.correctIdx,
          optionMisconceptionsVi: sh.reasons,
          stepByStepFixVi:
              'Bước 1: ĐKXĐ x > $shift.\nBước 2: x - $shift = $baseA^$kExp = $powVal ⇔ x = $xSol.',
          keyFormulaVi: 'log_a(f(x)) = b ⇔ f(x) = a^b (f(x) > 0).',
          difficultyBand: 2,
          difficultyLabelVi: 'Thông hiểu – Vận dụng (7,5–8,0đ)',
          examPart: 1,
          examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án (Mũ – Lôgarit)',
          sourceLabelVi: badge,
        );
      } else if (pick == 0) {
        final List<int> aChoices = <int>[3, 6, 9, 12];
        final List<int> bChoices = <int>[2, 4, 6, 8];
        final int aC = aChoices[rng.nextInt(aChoices.length)];
        final int bC = bChoices[rng.nextInt(bChoices.length)];
        final int f0 = 1 + rng.nextInt(6);
        final int xE = 1 + rng.nextInt(3);
        final int ans = (aC ~/ 3) * (xE * xE * xE) - (bC ~/ 2) * (xE * xE) + f0;
        final ({
          List<String> options,
          List<String> reasons,
          int correctIdx
        }) sh = _shuffleMcq(
          rng,
          <String>[
            '$ans',
            '${aC * xE * xE * xE - bC * xE * xE + f0}',
            '${(aC ~/ 3) * xE * xE * xE + (bC ~/ 2) * xE * xE + f0}',
            '${ans - f0}',
          ],
          <String>[
            'Chính xác: F(x) = ${aC ~/ 3}x³ - ${bC ~/ 2}x² + $f0 ⇒ F($xE) = $ans.',
            'Lỗi quên chia cho số mũ mới khi lấy nguyên hàm!',
            'Lỗi nhầm dấu trừ thành dấu cộng ở hạng tử bậc hai.',
            'Lỗi bỏ quên hằng số tích phân C = F(0) = $f0!',
          ],
        );
        p1 = DiagnosticQuestion(
          id: 'dyn_toan12_int_$seed',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: normGrade,
          topicId: 'nguyen_ham_tich_phan',
          topicTitleVi: 'Nguyên hàm – Tích phân & Giá trị biên',
          prompt:
              'Biết F(x) là một nguyên hàm của hàm số f(x) = ${aC}x² - ${bC}x trên ℝ thỏa mãn F(0) = $f0. Giá trị của F($xE) bằng:',
          options: sh.options,
          correctIndex: sh.correctIdx,
          optionMisconceptionsVi: sh.reasons,
          stepByStepFixVi:
              'Bước 1: F(x) = ∫(${aC}x² - ${bC}x)dx = ${aC ~/ 3}x³ - ${bC ~/ 2}x² + C.\nBước 2: F(0) = $f0 ⇒ C = $f0 ⇒ F($xE) = $ans.',
          keyFormulaVi: '∫xⁿdx = xⁿ⁺¹/(n+1) + C.',
          difficultyBand: 3,
          difficultyLabelVi: 'Vận dụng (7,75–8,5đ)',
          examPart: 1,
          examPartLabelVi:
              'PHẦN I · Trắc nghiệm 4 phương án (Nguyên hàm – Tích phân)',
          sourceLabelVi: badge,
        );
      } else if (pick == 1) {
        final int mRoot = 2 + rng.nextInt(4);
        final int cVal = 1 + rng.nextInt(6);
        final int xCt = 2 * mRoot;
        final int yCt = (xCt * xCt * xCt) - 3 * mRoot * (xCt * xCt) + cVal;
        final ({
          List<String> options,
          List<String> reasons,
          int correctIdx
        }) sh = _shuffleMcq(
          rng,
          <String>['$yCt', '$cVal', '$xCt', '${-yCt}'],
          <String>[
            'Chính xác: y\' = 3x² - ${6 * mRoot}x = 0 ⇒ x_CT = $xCt ⇒ y_CT = y($xCt) = $yCt.',
            'Lỗi nhầm giá trị CỰC ĐẠI y(0) = $cVal thành cực tiểu!',
            'Lỗi nhầm ĐIỂM cực tiểu x = $xCt với GIÁ TRỊ cực tiểu y_CT = $yCt!',
            'Lỗi đổi nhầm dấu khi thay x vào hàm bậc ba.',
          ],
        );
        p1 = DiagnosticQuestion(
          id: 'dyn_toan12_cuctri_$seed',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: normGrade,
          topicId: 'khao_sat_ham_so',
          topicTitleVi: 'Ứng dụng đạo hàm & Cực trị hàm số bậc ba',
          prompt:
              'Giá trị cực tiểu y_CT của hàm số y = x³ - ${3 * mRoot}x² + $cVal bằng:',
          options: sh.options,
          correctIndex: sh.correctIdx,
          optionMisconceptionsVi: sh.reasons,
          stepByStepFixVi:
              'Bước 1: y\' = 3x² - ${6 * mRoot}x = 0 ⇔ x = 0 hoặc x = $xCt.\nBước 2: y\'\'($xCt) > 0 ⇒ giá trị cực tiểu y_CT = y($xCt) = $yCt.',
          keyFormulaVi: 'y\'(x₀)=0 và y\'\'(x₀)>0 ⇒ y_CT = f(x₀).',
          difficultyBand: 3,
          difficultyLabelVi: 'Thông hiểu – Vận dụng (7,5–8,25đ)',
          examPart: 1,
          examPartLabelVi: 'PHẦN I · Trắc nghiệm 4 phương án (Khảo sát hàm số)',
          sourceLabelVi: badge,
        );
      } else if (pick == 2) {
        final List<int> pChoices = <int>[60, 70, 80];
        final int p1Pct = pChoices[rng.nextInt(pChoices.length)];
        final int p2Pct = 100 - p1Pct;
        final int d1 = 2 + rng.nextInt(3);
        final int d2 = 5 + rng.nextInt(4);
        final double totalP = (p1Pct * d1 + p2Pct * d2) / 10000.0;
        final ({
          List<String> options,
          List<String> reasons,
          int correctIdx
        }) sh = _shuffleMcq(
          rng,
          <String>[
            totalP.toStringAsFixed(4),
            ((d1 + d2) / 100.0).toStringAsFixed(4),
            ((p1Pct * d1) / 10000.0).toStringAsFixed(4),
            ((d1 + d2) / 200.0).toStringAsFixed(4),
          ],
          <String>[
            'Chính xác: Xác suất toàn phần P(B) = $p1Pct%·$d1% + $p2Pct%·$d2% = ${totalP.toStringAsFixed(4)}.',
            'Lỗi cộng trực tiếp hai tỷ lệ lỗi mà quên nhân trọng số sản lượng!',
            'Lỗi chỉ tính nhánh máy I mà bỏ sót nhánh máy II.',
            'Lỗi lấy trung bình cộng giản đơn khi hai máy khác sản lượng.',
          ],
        );
        p1 = DiagnosticQuestion(
          id: 'dyn_toan12_bayes_$seed',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: normGrade,
          topicId: 'xac_suat_co_dieu_kien',
          topicTitleVi: 'Xác suất có điều kiện & Công thức Bayes',
          prompt:
              'Phân xưởng có 2 máy: máy I chiếm $p1Pct% sản lượng (tỷ lệ phế phẩm $d1%), máy II chiếm $p2Pct% sản lượng (tỷ lệ phế phẩm $d2%). Chọn ngẫu nhiên 1 sản phẩm, xác suất gặp phế phẩm là:',
          options: sh.options,
          correctIndex: sh.correctIdx,
          optionMisconceptionsVi: sh.reasons,
          stepByStepFixVi:
              'Bước 1: P(A₁) = ${p1Pct / 100}, P(A₂) = ${p2Pct / 100}.\nBước 2: P(B) = P(A₁)P(B|A₁) + P(A₂)P(B|A₂) = ${totalP.toStringAsFixed(4)}.',
          keyFormulaVi: 'P(B) = P(A₁)P(B|A₁) + P(A₂)P(B|A₂).',
          difficultyBand: 3,
          difficultyLabelVi: 'Vận dụng thực tế (8,0–8,75đ)',
          examPart: 1,
          examPartLabelVi:
              'PHẦN I · Trắc nghiệm 4 phương án (Xác suất toàn phần)',
          sourceLabelVi: badge,
        );
      } else if (pick == 3) {
        final int q1 = 15 + rng.nextInt(9);
        final int dq = 7 + rng.nextInt(9);
        final int q3 = q1 + dq;
        final ({
          List<String> options,
          List<String> reasons,
          int correctIdx
        }) sh = _shuffleMcq(
          rng,
          <String>['$dq', '${q1 + q3}', (dq / 2.0).toStringAsFixed(1), '$q3'],
          <String>[
            'Chính xác: Khoảng tứ phân vị Δ_Q = Q₃ - Q₁ = $q3 - $q1 = $dq.',
            'Lỗi lấy tổng Q₃ + Q₁ thay vì hiệu Q₃ - Q₁!',
            'Lỗi chia đôi khoảng tứ phân vị.',
            'Lỗi chọn nhầm giá trị Q₃ thay vì Δ_Q.',
          ],
        );
        p1 = DiagnosticQuestion(
          id: 'dyn_toan12_tk_$seed',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: normGrade,
          topicId: 'mau_so_lieu_ghep_nhom',
          topicTitleVi: 'Mẫu số liệu ghép nhóm & Khoảng tứ phân vị',
          prompt:
              'Mẫu số liệu ghép nhóm khảo sát điểm kiểm tra có tứ phân vị thứ nhất Q₁ = $q1 và tứ phân vị thứ ba Q₃ = $q3. Khoảng tứ phân vị Δ_Q bằng:',
          options: sh.options,
          correctIndex: sh.correctIdx,
          optionMisconceptionsVi: sh.reasons,
          stepByStepFixVi: 'Áp dụng Δ_Q = Q₃ - Q₁ = $q3 - $q1 = $dq.',
          keyFormulaVi: 'Δ_Q = Q₃ - Q₁.',
          difficultyBand: 2,
          difficultyLabelVi: 'Thông hiểu (7,25–7,75đ)',
          examPart: 1,
          examPartLabelVi:
              'PHẦN I · Trắc nghiệm 4 phương án (Thống kê ghép nhóm)',
          sourceLabelVi: badge,
        );
      } else {
        final int nx = 1 + rng.nextInt(3);
        final int ny = 1 + rng.nextInt(3);
        final int nz = 1 + rng.nextInt(3);
        final int mx = 1 + rng.nextInt(4);
        final int my = 1 + rng.nextInt(3);
        final int mz = 1 + rng.nextInt(4);
        final int dVal = -(nx * mx + ny * my + nz * mz);
        final ({
          List<String> options,
          List<String> reasons,
          int correctIdx
        }) sh = _shuffleMcq(
          rng,
          <String>[
            '${nx}x + ${ny}y + ${nz}z - ${dVal.abs()} = 0',
            '${nx}x + ${ny}y + ${nz}z + ${dVal.abs()} = 0',
            '${mx}x + ${my}y + ${mz}z - ${dVal.abs()} = 0',
            '${nx}x + ${ny}y - ${nz}z - ${dVal.abs()} = 0',
          ],
          <String>[
            'Chính xác: $nx(x - $mx) + $ny(y - $my) + $nz(z - $mz) = 0 ⇔ ${nx}x + ${ny}y + ${nz}z - ${dVal.abs()} = 0.',
            'Lỗi ngược dấu hằng số tự do D khi khai triển mặt phẳng!',
            'Lỗi gắn nhầm tọa độ điểm M làm vectơ pháp tuyến!',
            'Lỗi đổi sai dấu thành phần cao độ z.',
          ],
        );
        p1 = DiagnosticQuestion(
          id: 'dyn_toan12_mp_$seed',
          subjectCode: 'TOAN',
          subjectLabelVi: 'Toán',
          gradeBand: normGrade,
          topicId: 'vecto_khong_gian_oxyz',
          topicTitleVi: 'Phương trình Mặt phẳng trong không gian Oxyz',
          prompt:
              'Trong không gian Oxyz, phương trình mặt phẳng đi qua M($mx; $my; $mz) và có vectơ pháp tuyến n = ($nx; $ny; $nz) là:',
          options: sh.options,
          correctIndex: sh.correctIdx,
          optionMisconceptionsVi: sh.reasons,
          stepByStepFixVi:
              'Bước 1: Áp dụng A(x - x₀) + B(y - y₀) + C(z - z₀) = 0.\nBước 2: Thu gọn được ${nx}x + ${ny}y + ${nz}z - ${dVal.abs()} = 0.',
          keyFormulaVi: 'A(x - x₀) + B(y - y₀) + C(z - z₀) = 0.',
          difficultyBand: 3,
          difficultyLabelVi: 'Thông hiểu – Vận dụng (7,5–8,25đ)',
          examPart: 1,
          examPartLabelVi:
              'PHẦN I · Trắc nghiệm 4 phương án (Phương trình mặt phẳng)',
          sourceLabelVi: badge,
        );
      }

      final int qOpt = (2 + rng.nextInt(4)) * 10;
      final int pMax = qOpt * qOpt - 100;
      final int p10 = -100 + 20 * qOpt - 100;
      final DiagnosticQuestion p2 = DiagnosticQuestion(
        id: 'dyn_toan_tf_$seed',
        subjectCode: 'TOAN',
        subjectLabelVi: 'Toán',
        gradeBand: normGrade,
        topicId: 'khao_sat_ham_so',
        topicTitleVi: 'Ứng dụng đạo hàm tối ưu lợi nhuận thực tế',
        prompt:
            'Một xưởng sản xuất thiết bị học tập có hàm lợi nhuận ròng P(x) = -x² + ${2 * qOpt}x - 100 (triệu đồng) với x ∈ [1; 80] là số lô xuất xưởng. Xét 4 mệnh đề:',
        stepByStepFixVi:
            'Bước 1: P\'(x) = -2x + ${2 * qOpt} = 0 ⇔ x = $qOpt.\nBước 2: Thay x = 10 được P(10) = $p10; lợi nhuận cực đại P($qOpt) = $pMax triệu đồng.',
        keyFormulaVi: 'P\'(x₀) = 0, P\'\'(x₀) < 0 ⇒ P_max = P(x₀).',
        difficultyBand: 3,
        difficultyLabelVi: 'Vận dụng thực tế (8,0–8,75đ)',
        examPart: 2,
        examPartLabelVi: 'PHẦN II · Trắc nghiệm Đúng / Sai 4 mệnh đề',
        questionFormat: 'true_false_4',
        statements: <DiagnosticStatement>[
          DiagnosticStatement(
            key: 'a',
            textVi: 'Đạo hàm lợi nhuận biên là P\'(x) = -2x + ${2 * qOpt}.',
            isTrue: true,
            explanationVi:
                'a) Đúng: (-x² + ${2 * qOpt}x - 100)\' = -2x + ${2 * qOpt}.',
          ),
          DiagnosticStatement(
            key: 'b',
            textVi:
                'Khi xuất xưởng x = 10 lô thì lợi nhuận đạt ${p10 + 40} triệu đồng.',
            isTrue: false,
            explanationVi: 'b) Sai: P(10) = $p10 triệu đồng!',
          ),
          DiagnosticStatement(
            key: 'c',
            textVi: 'Lợi nhuận xưởng đạt cực đại khi sản xuất đúng $qOpt lô.',
            isTrue: true,
            explanationVi: 'c) Đúng: P\'(x) = 0 ⇔ x = $qOpt.',
          ),
          DiagnosticStatement(
            key: 'd',
            textVi:
                'Lợi nhuận ròng tối đa đạt được là ${qOpt * qOpt} triệu đồng.',
            isTrue: false,
            explanationVi:
                'd) Sai: Quên trừ chi phí cố định 100 ⇒ P_max = $pMax triệu đồng!',
          ),
        ],
        sourceLabelVi: badge,
      );

      final List<int> vChoices = <int>[12, 16, 20, 24, 28];
      final int v0 = vChoices[rng.nextInt(vChoices.length)];
      final int dec = rng.nextBool() ? 2 : 4;
      final int tStop = v0 ~/ dec;
      final int dist = v0 * tStop - (dec * tStop * tStop) ~/ 2;
      final DiagnosticQuestion p3 = DiagnosticQuestion(
        id: 'dyn_toan_sa_$seed',
        subjectCode: 'TOAN',
        subjectLabelVi: 'Toán',
        gradeBand: normGrade,
        topicId: 'nguyen_ham_tich_phan',
        topicTitleVi: 'Ứng dụng tích phân tính quãng đường hãm phanh',
        prompt:
            'Một xe tự hành đang chạy với vận tốc $v0 m/s thì hãm phanh chậm dần theo hàm vận tốc v(t) = $v0 - ${dec}t (m/s). Từ lúc hãm phanh đến khi dừng hẳn, xe đi thêm bao nhiêu mét?',
        stepByStepFixVi:
            'Bước 1: Xe dừng khi v(t) = 0 ⇔ t = $tStop s.\nBước 2: Quãng đường s = ∫₀^$tStop ($v0 - ${dec}t)dt = $dist m.',
        keyFormulaVi: 's = ∫₀^(t_dừng) v(t)dt.',
        difficultyBand: 3,
        difficultyLabelVi: 'Vận dụng thực tế (8,5đ)',
        examPart: 3,
        examPartLabelVi: 'PHẦN III · Trả lời ngắn (≤ 4 ký tự)',
        questionFormat: 'short_answer',
        shortAnswerCanonical: '$dist',
        acceptedAnswers: <String>['$dist', '$dist,0', '$dist.0'],
        shortAnswerUnitHintVi:
            'Điền số nguyên theo đơn vị mét (tối đa 4 ký tự).',
        numericTrapsVi: <String, String>{
          '${v0 * tStop}':
              'Lỗi quên trừ phần giảm tốc (1/2)at² khi tính tích phân!',
        },
        sourceLabelVi: badge,
      );

      final List<DiagnosticQuestion> mathOut =
          <DiagnosticQuestion>[p1, p2, p3].take(3).toList(growable: false);
      return _recordGenerated(mathOut);
    }

    final List<DiagnosticQuestion> baseItems = catalog
        .where((DiagnosticQuestion q) => q.subjectCode == subj)
        .toList(growable: true);
    if (baseItems.isEmpty) {
      return generateDynamicVnhsgeBackupSet(
        gradeBand: normGrade,
        subjectCode: 'TOAN',
        seedOverride: seed,
      );
    }
    baseItems.shuffle(rng);
    final List<int> parts = allowedExamPartsForSubject(subj);
    final int maxCount = parts.length == 2 ? 2 : (subj == 'TIENG_ANH' ? 2 : 3);
    final List<DiagnosticQuestion> out = <DiagnosticQuestion>[];
    for (final int part in parts) {
      for (final DiagnosticQuestion item in baseItems) {
        if (item.examPart == part &&
            !out.any((DiagnosticQuestion x) => x.id == item.id)) {
          if (item.questionFormat == 'mcq' && item.options.length == 4) {
            final List<int> order = <int>[0, 1, 2, 3]..shuffle(rng);
            out.add(
              DiagnosticQuestion(
                id: '${item.id}_$seed',
                subjectCode: item.subjectCode,
                subjectLabelVi: item.subjectLabelVi,
                gradeBand: normGrade,
                topicId: item.topicId,
                topicTitleVi: item.topicTitleVi,
                prompt: item.prompt,
                options: order
                    .map((int i) => item.options[i])
                    .toList(growable: false),
                correctIndex: order.indexOf(item.correctIndex),
                optionMisconceptionsVi: order
                    .map((int i) => item.optionMisconceptionsVi[i])
                    .toList(growable: false),
                stepByStepFixVi: item.stepByStepFixVi,
                keyFormulaVi: item.keyFormulaVi,
                difficultyBand: item.difficultyBand,
                difficultyLabelVi: item.difficultyLabelVi,
                examPart: item.examPart,
                examPartLabelVi: item.examPartLabelVi,
                questionFormat: item.questionFormat,
                isReviewTopic: item.isReviewTopic,
                contextPassageVi: item.contextPassageVi,
                howToFixApproachVi: item.howToFixApproachVi,
                sourceLabelVi: 'Bộ đề ${item.subjectLabelVi}',
              ),
            );
          } else {
            out.add(item);
          }
          break;
        }
      }
    }
    for (final DiagnosticQuestion item in baseItems) {
      if (out.length >= maxCount) break;
      if (!out.any((DiagnosticQuestion x) => x.prompt == item.prompt)) {
        out.add(item);
      }
    }
    out.sort((DiagnosticQuestion a, DiagnosticQuestion b) =>
        a.examPart.compareTo(b.examPart));
    final List<DiagnosticQuestion> finalOut =
        out.take(maxCount).toList(growable: false);
    return _recordGenerated(finalOut);
  }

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
        final DiagnosticQuestion? cached = _recentGeneratedById[qid];
        if (cached != null &&
            !result.any((DiagnosticQuestion x) => x.id == cached.id)) {
          result.add(cached);
          continue;
        }
        for (final DiagnosticQuestion q in catalog) {
          if (q.id == qid &&
              !result.any((DiagnosticQuestion x) => x.id == q.id)) {
            result.add(q);
          }
        }
      }
      if (result.length >= limit) {
        return _recordGenerated(result.take(limit).toList(growable: false));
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

    if (prioritizeQuestionIds.isEmpty) {
      final String targetSubj = cleanSubj ?? 'TOAN';
      if (limit <= 4) {
        return generateDynamicVnhsgeBackupSet(
          gradeBand: normalizedGrade,
          subjectCode: targetSubj,
        ).take(limit).toList(growable: false);
      }
      final List<DiagnosticQuestion> p1List = <DiagnosticQuestion>[];
      final List<DiagnosticQuestion> p2List = <DiagnosticQuestion>[];
      final List<DiagnosticQuestion> p3List = <DiagnosticQuestion>[];
      final Set<String> seenPrompts = <String>{};
      for (int round = 0;
          round < limit * 4 &&
              (p1List.length + p2List.length + p3List.length) < limit * 2;
          round++) {
        final List<DiagnosticQuestion> batch = generateDynamicVnhsgeBackupSet(
          gradeBand: normalizedGrade,
          subjectCode: targetSubj,
        );
        for (final DiagnosticQuestion q in batch) {
          if (!seenPrompts.add(q.prompt)) continue;
          if (q.questionFormat == 'true_false_4' || q.examPart == 2) {
            p2List.add(q);
          } else if (q.questionFormat == 'short_answer' || q.examPart == 3) {
            p3List.add(q);
          } else {
            p1List.add(q);
          }
        }
      }
      final bool has3Parts = p3List.isNotEmpty;
      final bool has2Parts = p2List.isNotEmpty;
      final int wantP3 =
          has3Parts ? (limit >= 18 ? 6 : 3).clamp(0, p3List.length) : 0;
      final int wantP2 =
          has2Parts ? (limit >= 18 ? 4 : 3).clamp(0, p2List.length) : 0;
      final int wantP1 = (limit - wantP2 - wantP3).clamp(1, p1List.length);
      final List<DiagnosticQuestion> assembled = <DiagnosticQuestion>[
        ...p1List.take(wantP1),
        ...p2List.take(wantP2),
        ...p3List.take(wantP3),
      ];
      for (final DiagnosticQuestion extra in <DiagnosticQuestion>[
        ...p1List,
        ...p2List,
        ...p3List
      ]) {
        if (assembled.length >= limit) break;
        if (!assembled.any((DiagnosticQuestion x) => x.id == extra.id)) {
          assembled.add(extra);
        }
      }
      return _recordGenerated(assembled.take(limit).toList(growable: false));
    }

    for (final DiagnosticQuestion q in pool) {
      if (result.length >= limit) break;
      if (!result.any((DiagnosticQuestion x) => x.id == q.id)) {
        result.add(q);
      }
    }
    return _recordGenerated(result.take(limit).toList(growable: false));
  }

  static DiagnosticQuestion? byId(String questionId) {
    final DiagnosticQuestion? cached = _recentGeneratedById[questionId];
    if (cached != null) return cached;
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
      scorePoints: ok ? 0.25 : 0.0,
      maxPoints: 0.25,
      scoreLabelVi:
          ok ? '0,25 / 0,25 điểm (Phần I)' : '0,00 / 0,25 điểm (Phần I)',
      howToFixApproachVi: question.howToFixApproachVi.isNotEmpty
          ? question.howToFixApproachVi
          : 'Đối chiếu kỹ điều kiện đề bài và loại trừ phương án bẫy trước khi chốt.',
    );
  }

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
      maxPoints: 1.0,
      scoreLabelVi: ptsLabel,
      matchedStatementsCount: matched,
      howToFixApproachVi: question.howToFixApproachVi.isNotEmpty
          ? question.howToFixApproachVi
          : 'Kiểm tra độc lập từng mệnh đề a, b, c, d với số liệu/công thức gốc; sai 1 ý mất ngay nửa số điểm câu đó!',
    );
  }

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

    final double maxPts = question.subjectCode == 'TOAN' ? 0.5 : 0.25;
    final String maxStr = maxPts.toStringAsFixed(2).replaceAll('.', ',');
    return DiagnosticEvaluation(
      isCorrect: ok,
      chosenOptionText: rawInput.trim(),
      correctOptionText: question.shortAnswerCanonical,
      misconceptionVi: misconception,
      stepByStepFixVi: question.stepByStepFixVi,
      keyFormulaVi: question.keyFormulaVi,
      scorePoints: ok ? maxPts : 0.0,
      maxPoints: maxPts,
      scoreLabelVi: ok
          ? '$maxStr / $maxStr điểm (Phần III)'
          : '0,00 / $maxStr điểm (Phần III)',
      howToFixApproachVi: question.howToFixApproachVi.isNotEmpty
          ? question.howToFixApproachVi
          : 'Kiểm tra hệ số công thức, đổi đơn vị chuẩn và quy tắc làm tròn tối đa 4 ký tự trước khi điền.',
    );
  }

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
        stepByStepFixVi: hintVi ??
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
        stepByStepFixVi: hintVi ??
            'Dùng Qk = u_m + [(k·n/4 - C)/n_m]·h rồi tính ΔQ = Q₃ - Q₁.',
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
