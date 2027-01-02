import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../theme/mindclock_theme.dart';
import 'math_formula_text.dart';

class QuestionDiagramCard extends StatelessWidget {
  const QuestionDiagramCard({
    super.key,
    required this.kind,
    this.titleVi,
    this.promptContext,
    this.subjectCode,
    this.params = const <String, dynamic>{},
  });

  final String kind;
  final String? titleVi;
  final String? promptContext;
  final String? subjectCode;
  final Map<String, dynamic> params;

  static const Set<String> _physicsOnlyKinds = <String>{
    'pv_diagram',
    'heating_curve',
    'magnetic_loop',
    'wave_circuit',
    'harmonic_wave',
    'rlc_vector_diagram',
    'dc_circuit',
  };

  static const Set<String> _chemOnlyKinds = <String>{
    'electrochem_cell',
    'chem_reaction_card',
  };

  static const Set<String> _mathOnlyKinds = <String>{
    'cylinder_cone',
    'space_pyramid',
    'space_oxyz',
    'function_graph',
    'variation_table',
    'integral_area',
    'shaded_region',
    'solid_cross_section',
  };

  static const Set<String> _supportedKinds = <String>{
    ..._physicsOnlyKinds,
    ..._chemOnlyKinds,
    ..._mathOnlyKinds,
    'three_phase_circuit',
    'ph_scale_bar',
    'bar_chart',
  };

  static String normalizeSubjectCode(String? code) {
    final String s = (code ?? '').trim().toUpperCase();
    if (s == 'VAT_LI') return 'VAT_LY';
    if (s == 'DIA_LI') return 'DIA_LY';
    if (s == 'GDCD') return 'GDKT_PL';
    return s;
  }

  static bool isDiagramAllowedForSubject(String kind, String? subjectCode) {
    if (!_supportedKinds.contains(kind)) return false;
    final String subj = normalizeSubjectCode(subjectCode);
    if (subj.isEmpty) return true;
    if (_physicsOnlyKinds.contains(kind)) return subj == 'VAT_LY';
    if (_chemOnlyKinds.contains(kind)) return subj == 'HOA_HOC';
    if (_mathOnlyKinds.contains(kind)) return subj == 'TOAN';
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

  static String _stripTrailingPunct(String raw) {
    return raw.trim().replaceAll(RegExp(r'[,.;:!?]+$'), '').trim();
  }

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

  static ({double phaseRad, String phaseTex}) _parsePhaseRadians(String argRaw) {
    final String compact = argRaw
        .replaceAll(' ', '')
        .replaceAll(r'$', '')
        .replaceAll('−', '-')
        .replaceAll(r'\dfrac', r'\frac')
        .replaceAll('π', r'\pi');
    final RegExpMatch? afterT = RegExp(r't([+-].+)$', caseSensitive: false).firstMatch(compact);
    if (afterT == null) return (phaseRad: 0.0, phaseTex: '');
    final String p = afterT.group(1)!;
    final RegExpMatch? fPi = RegExp(r'^([-+])\\frac\{(\d*(?:\.\d+)?)\\pi\}\{(\d+(?:\.\d+)?)\}$').firstMatch(p);
    if (fPi != null) {
      final double sign = fPi.group(1) == '-' ? -1.0 : 1.0;
      final double numV = (fPi.group(2) ?? '').isNotEmpty ? (double.tryParse(fPi.group(2)!) ?? 1.0) : 1.0;
      final double denV = double.tryParse(fPi.group(3)!) ?? 1.0;
      if (denV > 0) {
        final String kStr = numV == 1.0 ? '' : _fmtClean(numV);
        return (
          phaseRad: sign * (numV / denV) * math.pi,
          phaseTex: '${sign < 0 ? '-' : ''}\\frac{$kStr\\pi}{${_fmtClean(denV)}}',
        );
      }
    }
    final RegExpMatch? fPi2 = RegExp(r'^([-+])\\frac\{\\pi\}\{(\d+(?:\.\d+)?)\}$').firstMatch(p);
    if (fPi2 != null) {
      final double sign = fPi2.group(1) == '-' ? -1.0 : 1.0;
      final double denV = double.tryParse(fPi2.group(2)!) ?? 1.0;
      if (denV > 0) {
        return (
          phaseRad: sign * (math.pi / denV),
          phaseTex: '${sign < 0 ? '-' : ''}\\frac{\\pi}{${_fmtClean(denV)}}',
        );
      }
    }
    final RegExpMatch? sPi = RegExp(r'^([-+])(\d*(?:\.\d+)?)\\pi(?:/(\d+(?:\.\d+)?))?$').firstMatch(p);
    if (sPi != null) {
      final double sign = sPi.group(1) == '-' ? -1.0 : 1.0;
      final double numV = (sPi.group(2) ?? '').isNotEmpty ? (double.tryParse(sPi.group(2)!) ?? 1.0) : 1.0;
      final double denV = (sPi.group(3) ?? '').isNotEmpty ? (double.tryParse(sPi.group(3)!) ?? 1.0) : 1.0;
      if (denV > 0) {
        final String kStr = numV == 1.0 ? '' : _fmtClean(numV);
        final String tex = denV == 1.0
            ? '${sign < 0 ? '-' : ''}$kStr\\pi'
            : '${sign < 0 ? '-' : ''}\\frac{$kStr\\pi}{${_fmtClean(denV)}}';
        return (phaseRad: sign * (numV / denV) * math.pi, phaseTex: tex);
      }
    }
    return (phaseRad: 0.0, phaseTex: '');
  }

  static String _fmtClean(double v) {
    final double r = (v * 100).round() / 100.0;
    if (r == r.roundToDouble()) return r.toInt().toString();
    return r.toString();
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

  static String _stripDollar(String raw) {
    String s = raw.trim();
    if (s.startsWith(r'$') && s.endsWith(r'$') && s.length >= 2) {
      s = s.substring(1, s.length - 1).trim();
    }
    return s;
  }

  static String defaultTitleFor(String kind) {
    switch (kind) {
      case 'cylinder_cone':
        return 'Mô hình khối tròn xoay của đề bài';
      case 'space_oxyz':
        return r'Hệ trục không gian $Oxyz$';
      case 'space_pyramid':
        return r'Hình không gian khối chóp';
      case 'variation_table':
        return r'Bảng xét dấu $y^\prime$ & chiều biến thiên $y$';
      case 'function_graph':
        return r'Hệ trục $Oxy$ & đồ thị hàm số';
      case 'harmonic_wave':
        return r'Đồ thị li độ $x(t)$ theo thời gian';
      case 'wave_circuit':
        return r'Sơ đồ đoạn mạch $R - L - C$ nối tiếp';
      case 'rlc_vector_diagram':
        return r'Giản đồ vectơ tổng trở mạch $R - L - C$';
      case 'dc_circuit':
        return 'Sơ đồ mạch điện một chiều';
      case 'bar_chart':
        return 'Biểu đồ đối chiếu số liệu của đề';
      case 'three_phase_circuit':
        return 'Mạch điện 3 pha';
      case 'ph_scale_bar':
        return 'Thang đo độ chua pH môi trường';
      case 'pv_diagram':
        return 'Giản đồ trạng thái khí lí tưởng p–V';
      case 'heating_curve':
        return 'Đường cong nhiệt độ theo nhiệt lượng (T–Q)';
      case 'magnetic_loop':
        return 'Khung dây trong từ trường đều B⃗';
      case 'electrochem_cell':
        return 'Sơ đồ pin điện hóa Galvani';
      case 'shaded_region':
        return 'Hình minh họa vùng diện tích phẳng';
      case 'solid_cross_section':
        return 'Mô hình khối tròn xoay & thiết diện';
      default:
        return 'Hình minh họa trực quan';
    }
  }

  static ({String kind, String titleVi, Map<String, dynamic> params})? inferFromPrompt(
    String rawPrompt, {
    String? subjectCode,
  }) {
    final String raw = rawPrompt.trim();
    if (raw.isEmpty) return null;
    final String low = raw.toLowerCase();
    final String subj = normalizeSubjectCode(subjectCode);
    bool allow(List<String> allowed) => subj.isEmpty || allowed.contains(subj);

    // 0. Mạch điện 3 pha (CONG_NGHE_CN / VAT_LY) & Thang pH (CONG_NGHE_NN / HOA_HOC / SINH_HOC)
    if (allow(<String>['CONG_NGHE_CN', 'VAT_LY']) &&
        (low.contains('3 pha') || low.contains('ba pha')) &&
        (low.contains('sao') ||
            low.contains('tam giác') ||
            low.contains('điện áp dây') ||
            low.contains('điện áp pha') ||
            RegExp(r'\bu_?[dp]\b', caseSensitive: false).hasMatch(raw))) {
      final String conn = (low.contains('tam giác') && !low.contains('nối sao')) ? 'delta' : 'star';
      final RegExpMatch? uM = RegExp(
        r'(?:U_?d|điện áp dây)\s*(?:=|bằng|là)?\s*(\d+(?:[.,]\d+)?)\s*V',
        caseSensitive: false,
      ).firstMatch(raw);
      final String uVal = uM != null ? uM.group(1)!.replaceAll(',', '.') : '';
      return (
        kind: 'three_phase_circuit',
        titleVi: conn == 'delta'
            ? r'Mạch điện 3 pha nối tam giác ($\Delta$)'
            : r'Mạch điện 3 pha nối sao ($Y$)',
        params: <String, dynamic>{
          'connection': conn,
          'lineVoltageTex': uVal.isNotEmpty ? 'U_d = $uVal\\text{ V}' : r'U_d',
          'phaseVoltageTex': conn == 'delta' ? r'U_p = U_d' : r'U_p = U_d / \sqrt{3}',
        },
      );
    }

    final RegExpMatch? phM = RegExp(
      r'\bpH\s*(?:=|≈|khoảng|là|ở\s*mức)?\s*(\d+(?:[.,]\d+)?)',
      caseSensitive: false,
    ).firstMatch(raw);
    if (allow(<String>['CONG_NGHE_NN', 'HOA_HOC', 'SINH_HOC']) &&
        phM != null &&
        (low.contains('đất') ||
            low.contains('chua') ||
            low.contains('ao nuôi') ||
            low.contains('thủy sản') ||
            low.contains('vôi') ||
            low.contains('dung dịch') ||
            low.contains('axit') ||
            low.contains('acid') ||
            low.contains('bazơ') ||
            low.contains('base') ||
            low.contains('chuẩn độ') ||
            low.contains('thang ph'))) {
      final double? phVal = double.tryParse(phM.group(1)!.replaceAll(',', '.'));
      if (phVal != null && phVal >= 0.0 && phVal <= 14.0) {
        return (
          kind: 'ph_scale_bar',
          titleVi: 'Thang pH môi trường (mốc ${_fmtClean(phVal)})',
          params: <String, dynamic>{
            'phValue': phVal,
            'zoneLabelVi': phVal < 5.5 ? 'Chua' : (phVal <= 7.5 ? 'Trung tính' : 'Kiềm'),
            'markerTex': '\\text{pH} = ${_fmtClean(phVal)}',
          },
        );
      }
    }

    // 1. Vật lí — pv_diagram, heating_curve, magnetic_loop, harmonic_wave, rlc_vector_diagram, dc_circuit, wave_circuit
    if (allow(<String>['VAT_LY']) &&
        (low.contains('đẳng nhiệt') ||
            low.contains('đẳng tích') ||
            low.contains('đẳng áp') ||
            low.contains('boyle') ||
            low.contains('charles')) &&
        (low.contains('khí') || low.contains('áp suất') || low.contains('thể tích'))) {
      final String proc = (low.contains('đẳng nhiệt') || low.contains('boyle'))
          ? 'isothermal'
          : ((low.contains('đẳng tích') || low.contains('charles'))
              ? 'isochoric'
              : 'isobaric');
      final List<RegExpMatch> pMs = RegExp(r'(\d+(?:[.,]\d+)?)\s*(atm|kPa|MPa|Pa)\b', caseSensitive: false).allMatches(raw).toList();
      final List<RegExpMatch> vMs = RegExp(r'(\d+(?:[.,]\d+)?)\s*(L|lít|m³|m3)\b', caseSensitive: false).allMatches(raw).toList();
      final List<RegExpMatch> tCMs = RegExp(r'(-?\d+(?:[.,]\d+)?)\s*°\s*C').allMatches(raw).toList();
      final List<RegExpMatch> tKMs = RegExp(r'(\d+(?:[.,]\d+)?)\s*K\b').allMatches(raw).toList();
      final bool hasEnough = (pMs.isNotEmpty && vMs.isNotEmpty) ||
          pMs.length >= 2 ||
          vMs.length >= 2 ||
          tCMs.length >= 2 ||
          tKMs.length >= 2 ||
          (tCMs.isNotEmpty && tKMs.isNotEmpty);
      if (hasEnough) {
        double? pVal(String s) => double.tryParse(s.replaceAll(',', '.'));
        final double? p1 = pMs.isNotEmpty ? pVal(pMs[0].group(1)!) : null;
        final double? p2 = pMs.length >= 2 ? pVal(pMs[1].group(1)!) : null;
        final double? v1 = vMs.isNotEmpty ? pVal(vMs[0].group(1)!) : null;
        final double? v2 = vMs.length >= 2 ? pVal(vMs[1].group(1)!) : null;
        final double? t1K = tCMs.isNotEmpty
            ? (pVal(tCMs[0].group(1)!) ?? 0) + 273
            : (tKMs.isNotEmpty ? pVal(tKMs[0].group(1)!) : null);
        final double? t2K = tCMs.length >= 2
            ? (pVal(tCMs[1].group(1)!) ?? 0) + 273
            : ((tKMs.length >= 2 || (tCMs.isNotEmpty && tKMs.isNotEmpty)) ? pVal(tKMs.last.group(1)!) : null);
        final bool askP2 = low.contains('áp suất sau') || low.contains('p₂ bằng') || low.contains('p2 bằng');
        final bool askV2 = low.contains('thể tích sau') || low.contains('v₂ bằng') || low.contains('v2 bằng');
        final String procLbl = proc == 'isothermal' ? 'Đẳng nhiệt' : (proc == 'isochoric' ? 'Đẳng tích' : 'Đẳng áp');
        return (
          kind: 'pv_diagram',
          titleVi: 'Giản đồ p–V ($procLbl)',
          params: <String, dynamic>{
            'process': proc, 'p1': p1, 'p2': p2,
            'pUnit': pMs.isNotEmpty ? pMs[0].group(2)! : 'atm',
            'v1': v1, 'v2': v2,
            'vUnit': (vMs.isNotEmpty && !vMs[0].group(2)!.toLowerCase().startsWith('l')) ? 'm³' : 'L',
            't1K': t1K, 't2K': t2K, 'askP2': askP2, 'askV2': askV2,
          },
        );
      }
    }

    if (allow(<String>['VAT_LY']) &&
        (low.contains('nhiệt dung riêng') ||
            low.contains('nhiệt nóng chảy') ||
            low.contains('nhiệt hóa hơi') ||
            ((low.contains('đun nóng') ||
                    low.contains('hóa hơi') ||
                    low.contains('nóng chảy')) &&
                RegExp(r'°\s*C', caseSensitive: false).hasMatch(raw)))) {
      final List<double> tMs = RegExp(r'(-?\d+(?:[.,]\d+)?)\s*°\s*C')
          .allMatches(raw)
          .map((RegExpMatch m) => double.tryParse(m.group(1)!.replaceAll(',', '.')))
          .whereType<double>()
          .toList();
      final List<RegExpMatch> mMs = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kg|g|gam)\b', caseSensitive: false).allMatches(raw).toList();
      if (tMs.length >= 2 ||
          (tMs.isNotEmpty &&
              (low.contains('nhiệt dung riêng') ||
                  low.contains('nhiệt hóa hơi') ||
                  low.contains('nhiệt nóng chảy')))) {
        final double tStart = tMs[0];
        final bool hasBoil = low.contains('hóa hơi') || low.contains('sôi');
        final double? tEnd = tMs.length >= 2 ? tMs[1] : (hasBoil ? 100.0 : null);
        double? mKg;
        if (mMs.isNotEmpty) {
          final double? mv = double.tryParse(mMs[0].group(1)!.replaceAll(',', '.'));
          if (mv != null) {
            mKg = mMs[0].group(2)!.toLowerCase().startsWith('g') ? mv / 1000.0 : mv;
          }
        }
        if (tEnd != null) {
          return (
            kind: 'heating_curve',
            titleVi: 'Đường cong nhiệt độ theo nhiệt lượng (T–Q)',
            params: <String, dynamic>{
              'tStart': tStart, 'tEnd': tEnd, 'mKg': mKg, 'hasBoiling': hasBoil,
              'phaseLabel': hasBoil ? 'Hóa hơi (Lm)' : (low.contains('nóng chảy') ? 'Nóng chảy (λm)' : ''),
            },
          );
        }
      }
    }

    if (allow(<String>['VAT_LY']) && low.contains('từ thông') && low.contains('khung')) {
      final RegExpMatch? bM = RegExp(r'\bB\s*=\s*(\d+(?:[.,]\d+)?)\s*T\b', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? sM = RegExp(r'\bS\s*=\s*(\d+(?:[.,]\d+)?)\s*(m²|m2|cm²|cm2)', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? aM = RegExp(r'(\d+(?:[.,]\d+)?)\s*°').firstMatch(raw);
      if (bM != null || sM != null || aM != null) {
        final double? bVal = bM != null ? double.tryParse(bM.group(1)!.replaceAll(',', '.')) : null;
        final double? sVal = sM != null ? double.tryParse(sM.group(1)!.replaceAll(',', '.')) : null;
        final double? givenDeg = aM != null ? double.tryParse(aM.group(1)!.replaceAll(',', '.')) : null;
        final bool refPlane = low.contains('mặt phẳng');
        final double? alphaDeg = givenDeg != null
            ? (refPlane ? 90.0 - givenDeg : givenDeg).clamp(0.0, 90.0)
            : null;
        return (
          kind: 'magnetic_loop',
          titleVi: bVal != null
              ? 'Khung dây trong từ trường đều B = ${_fmtVn(bVal)} T'
              : 'Khung dây trong từ trường đều',
          params: <String, dynamic>{
            'bVal': bVal, 'sVal': sVal, 'sUnit': sM?.group(2) ?? 'm²',
            'givenDeg': givenDeg, 'alphaDeg': alphaDeg, 'angleRef': refPlane ? 'plane' : 'normal',
          },
        );
      }
    }

    // Dao động điều hòa (\cos LaTeX + pha ban đầu φ)
    if (allow(<String>['VAT_LY']) &&
        (low.contains('dao động điều hòa') ||
            low.contains('phương trình li độ') ||
            low.contains('sóng hình sin'))) {
      final String normH = raw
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
        final double effPhase = trigFn == 'sin' ? ph.phaseRad - math.pi / 2.0 : ph.phaseRad;
        final String argTex = argRaw.replaceAll('π', r'\pi ');
        final RegExpMatch? uM = RegExp(r'\(\s*(cm|mm|m)\s*\)', caseSensitive: false).firstMatch(raw);
        final String unit = uM?.group(1) ?? 'cm';
        return (
          kind: 'harmonic_wave',
          titleVi: 'Đồ thị li độ \$x = ${hm.group(1)}\\$trigFn($argTex)\\text{ ($unit)}\$',
          params: <String, dynamic>{
            'amplitudeNum': amp,
            'posAmpTex': '+${hm.group(1)}\\text{ $unit}',
            'negAmpTex': '-${hm.group(1)}\\text{ $unit}',
            'formulaTex': 'x = ${hm.group(1)}\\$trigFn($argTex)',
            'phaseRad': effPhase,
            'phaseTex': ph.phaseTex.isNotEmpty ? '\\varphi = ${ph.phaseTex}' : r'\varphi = 0',
          },
        );
      }
    }

    // Giản đồ vectơ RLC
    if (allow(<String>['VAT_LY'])) {
      final RegExpMatch? rM = RegExp(r'\bR\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)?', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? zlM = RegExp(r'Z_?\{?L\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)?', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? zcM = RegExp(r'Z_?\{?C\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)?', caseSensitive: false).firstMatch(raw);
      final bool wantsVec = low.contains('giản đồ vectơ') ||
          low.contains('giản đồ véc tơ') ||
          low.contains('fresnel') ||
          ((zlM != null || zcM != null) &&
              (low.contains('tổng trở') || low.contains('độ lệch pha') || low.contains('rlc')));
      if (wantsVec && (rM != null || zlM != null || zcM != null)) {
        final double? rVal = rM != null ? double.tryParse(rM.group(1)!.replaceAll(',', '.')) : null;
        final double zlVal = zlM != null ? (double.tryParse(zlM.group(1)!.replaceAll(',', '.')) ?? 0.0) : 0.0;
        final double zcVal = zcM != null ? (double.tryParse(zcM.group(1)!.replaceAll(',', '.')) ?? 0.0) : 0.0;
        final bool hasR = rVal != null && rVal > 0;
        final double? zVal = hasR ? math.sqrt(rVal * rVal + (zlVal - zcVal) * (zlVal - zcVal)) : null;
        final int? phiDeg = hasR ? (math.atan2(zlVal - zcVal, rVal) * 180.0 / math.pi).round() : null;
        return (
          kind: 'rlc_vector_diagram',
          titleVi: r'Giản đồ vectơ tổng trở mạch $R - L - C$',
          params: <String, dynamic>{
            'rVal': rVal,
            'zlVal': zlM != null ? zlVal : null,
            'zcVal': zcM != null ? zcVal : null,
            'zVal': zVal != null ? double.parse(zVal.toStringAsFixed(1)) : null,
            'phiDeg': phiDeg,
          },
        );
      }
    }

    // Mạch điện một chiều (DC circuit)
    if (allow(<String>['VAT_LY']) &&
        !low.contains('xoay chiều') &&
        !low.contains('rlc') &&
        !low.contains('3 pha') &&
        !low.contains('ba pha') &&
        (low.contains('mạch điện một chiều') ||
            low.contains('mạch một chiều') ||
            low.contains('nguồn điện một chiều') ||
            (low.contains('suất điện động') && low.contains('điện trở trong')) ||
            ((low.contains('điện trở tương đương') || low.contains('mắc nối tiếp') || low.contains('mắc song song')) &&
                RegExp(r'R_?\{?[12]\}?\s*=', caseSensitive: false).hasMatch(raw)))) {
      final RegExpMatch? emfM = RegExp(r'(?:\\mathcal\{E\}|ℰ|E|suất điện động)\s*(?:=|là|bằng)?\s*(\d+(?:[.,]\d+)?)\s*V', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? riM = RegExp(r'\br\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? r1M = RegExp(r'\bR_?\{?1\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? r2M = RegExp(r'\bR_?\{?2\}?\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? rSM = RegExp(r'\bR\s*=\s*(\d+(?:[.,]\d+)?)\s*(?:Ω|\\Omega|ôm)', caseSensitive: false).firstMatch(raw);
      if (emfM != null || riM != null || r1M != null || r2M != null || rSM != null) {
        final String conn = low.contains('song song')
            ? 'parallel'
            : ((r1M != null && r2M != null) ? 'series' : 'single');
        return (
          kind: 'dc_circuit',
          titleVi: conn == 'parallel'
              ? r'Sơ đồ mạch một chiều ($R_1 \parallel R_2$)'
              : (conn == 'series'
                  ? r'Sơ đồ mạch một chiều ($R_1$ nt $R_2$)'
                  : 'Sơ đồ mạch điện một chiều'),
          params: <String, dynamic>{
            'connection': conn,
            'emfVal': emfM != null ? double.tryParse(emfM.group(1)!.replaceAll(',', '.')) : null,
            'rInternal': riM != null ? double.tryParse(riM.group(1)!.replaceAll(',', '.')) : null,
            'r1Val': r1M != null
                ? double.tryParse(r1M.group(1)!.replaceAll(',', '.'))
                : (rSM != null ? double.tryParse(rSM.group(1)!.replaceAll(',', '.')) : null),
            'r2Val': r2M != null ? double.tryParse(r2M.group(1)!.replaceAll(',', '.')) : null,
          },
        );
      }
    }

    if (allow(<String>['VAT_LY']) &&
        (low.contains('mạch rlc') ||
            low.contains('rlc nối tiếp') ||
            (low.contains('điện áp xoay chiều') && (low.contains('cuộn cảm') || low.contains('tụ điện'))))) {
      return (
        kind: 'wave_circuit',
        titleVi: r'Sơ đồ đoạn mạch điện xoay chiều $R - L - C$ nối tiếp',
        params: const <String, dynamic>{
          'rTex': 'R',
          'lTex': 'L',
          'cTex': 'C',
          'uTex': r'u_{AB} = U_0\cos(\omega t + \varphi)',
        },
      );
    }

    // 2. Hóa học — pin điện hóa Galvani (hỗ trợ cả có ngoặc và không ngoặc E°_Zn2+/Zn)
    if (allow(<String>['HOA_HOC']) &&
        (low.contains('pin điện') || low.contains('suất điện động') || low.contains('điện cực chuẩn'))) {
      final List<({String metal, double potential})> pairs = _parseElectrochemPairs(raw);
      if (pairs.length >= 2) {
        final bool firstLower = pairs[0].potential <= pairs[1].potential;
        final ({String metal, double potential}) anode = firstLower ? pairs[0] : pairs[1];
        final ({String metal, double potential}) cathode = firstLower ? pairs[1] : pairs[0];
        final bool hideEmf = low.contains('bằng:') || low.contains('bao nhiêu v') || low.contains('tính suất điện động') || low.contains('e°_pin');
        return (
          kind: 'electrochem_cell',
          titleVi: 'Pin điện hóa ${anode.metal}–${cathode.metal}',
          params: <String, dynamic>{
            'anodeMetal': anode.metal,
            'anodePot': anode.potential,
            'cathodeMetal': cathode.metal,
            'cathodePot': cathode.potential,
            'hideEmf': hideEmf,
            'hidePolarity': low.contains('cực dương') || low.contains('cực âm'),
          },
        );
      }
    }

    // 3. Toán — BBT (bậc 3 hệ số phân số & phân thức) & Đồ thị hàm số
    if (allow(<String>['TOAN'])) {
      final String compact = raw
          .replaceAll(' ', '')
          .replaceAll(r'$', '')
          .replaceAll('−', '-')
          .replaceAll(r'\dfrac', r'\frac')
          .replaceAll('³', '^3')
          .replaceAll('²', '^2');
      final bool wantsBBT = low.contains('bảng biến thiên') ||
          low.contains('cực trị') ||
          low.contains('đơn điệu') ||
          low.contains('đồng biến') ||
          low.contains('nghịch biến');
      final bool wantsGraph = low.contains('đồ thị') || low.contains('tiệm cận') || low.contains('parabol');

      final RegExpMatch? ratM = RegExp(
        r'y=(?:\\frac\{([-+]?\d*)x([+-]\d+)\}\{([-+]?\d*)x([+-]\d+)\}|\(?([-+]?\d*)x([+-]\d+)\)?/\(([-+]?\d*)x([+-]\d+)\))',
      ).firstMatch(compact);
      if (ratM != null && (wantsBBT || wantsGraph)) {
        final double a = _parseCoeffValue(ratM.group(1) ?? ratM.group(5), defaultOne: true);
        final double b = _parseCoeffValue(ratM.group(2) ?? ratM.group(6));
        final double c = _parseCoeffValue(ratM.group(3) ?? ratM.group(7), defaultOne: true);
        final double d = _parseCoeffValue(ratM.group(4) ?? ratM.group(8));
        if (c.abs() > 1e-6 && (a * d - b * c).abs() > 1e-6) {
          final double xAsym = double.parse((-d / c).toStringAsFixed(2));
          final double yAsym = double.parse((a / c).toStringAsFixed(2));
          if (wantsBBT && !low.contains('đồ thị')) {
            final int adSign = (a * d - b * c) > 0 ? 1 : -1;
            return (
              kind: 'variation_table',
              titleVi: 'Bảng biến thiên hàm phân thức (TCĐ \$x = ${_fmtClean(xAsym)}\$)',
              params: <String, dynamic>{
                'tableType': 'rational',
                'hasAsymptote': true,
                'xAsym': xAsym,
                'yAsym': yAsym,
                'xAsymTex': 'x = ${_fmtClean(xAsym)}',
                'yAsymTex': 'y = ${_fmtClean(yAsym)}',
                'adSign': adSign,
                'aSign': adSign,
              },
            );
          }
          return (
            kind: 'function_graph',
            titleVi: 'Đồ thị hàm phân thức & tiệm cận \$x = ${_fmtClean(xAsym)}\$, \$y = ${_fmtClean(yAsym)}\$',
            params: <String, dynamic>{
              'graphType': 'rational',
              'a': a, 'b': b, 'c': c, 'd': d,
              'xAsym': xAsym, 'yAsym': yAsym,
              'xAsymTex': 'x = ${_fmtClean(xAsym)}',
              'yAsymTex': 'y = ${_fmtClean(yAsym)}',
            },
          );
        }
      }

      const String coefTok = r'(?:[-+]?\\frac\{[-+]?\d+(?:[.,]\d+)?\}\{[-+]?\d+(?:[.,]\d+)?\}|[-+]?\d+(?:[.,]\d+)?/\d+(?:[.,]\d+)?|[-+]?\d*(?:[.,]\d+)?)';
      final RegExpMatch? cubM = RegExp(
        'y=($coefTok)x\\^3(${coefTok}x\\^2)?(${coefTok}x)?([-+]\\d+(?:[.,]\\d+)?)?',
      ).firstMatch(compact);
      if (cubM != null && (wantsBBT || wantsGraph)) {
        final double a3 = _parseCoeffValue(cubM.group(1), defaultOne: true);
        final double b3 = cubM.group(2) != null ? _parseCoeffValue(cubM.group(2)!.replaceFirst(RegExp(r'x\^2$'), ''), defaultOne: true) : 0.0;
        final double c3 = cubM.group(3) != null ? _parseCoeffValue(cubM.group(3)!.replaceFirst(RegExp(r'x$'), ''), defaultOne: true) : 0.0;
        final double d3 = cubM.group(4) != null ? _parseCoeffValue(cubM.group(4)) : 0.0;
        final double disc = b3 * b3 - 3.0 * a3 * c3;
        if (a3.abs() > 1e-9 && disc > 1e-9 && wantsBBT) {
          final double sd = math.sqrt(disc);
          final double rA = (-b3 - sd) / (3.0 * a3);
          final double rB = (-b3 + sd) / (3.0 * a3);
          final double x1 = double.parse((rA < rB ? rA : rB).toStringAsFixed(2));
          final double x2 = double.parse((rA < rB ? rB : rA).toStringAsFixed(2));
          final double y1 = double.parse((a3 * x1 * x1 * x1 + b3 * x1 * x1 + c3 * x1 + d3).toStringAsFixed(2));
          final double y2 = double.parse((a3 * x2 * x2 * x2 + b3 * x2 * x2 + c3 * x2 + d3).toStringAsFixed(2));
          return (
            kind: 'variation_table',
            titleVi: 'Bảng biến thiên hàm số bậc ba',
            params: <String, dynamic>{
              'tableType': 'cubic',
              'aSign': a3 > 0 ? 1 : -1,
              'x1': _fmtClean(x1), 'x2': _fmtClean(x2),
              'y1': _fmtClean(y1), 'y2': _fmtClean(y2),
              'x1Tex': _fmtClean(x1), 'x2Tex': _fmtClean(x2),
              'y1Tex': _fmtClean(y1), 'y2Tex': _fmtClean(y2),
            },
          );
        }
        if (a3.abs() > 1e-9 && wantsGraph) {
          final double vx = disc > 0 ? -b3 / (3.0 * a3) : 0.0;
          final double vy = a3 * vx * vx * vx + b3 * vx * vx + c3 * vx + d3;
          return (
            kind: 'function_graph',
            titleVi: 'Đồ thị hàm số bậc ba',
            params: <String, dynamic>{
              'graphType': 'polynomial',
              'coeffs': <double>[a3, b3, c3, d3],
              'vertexX': double.parse(vx.toStringAsFixed(2)),
              'vertexY': double.parse(vy.toStringAsFixed(2)),
            },
          );
        }
      }
    }

    return null;
  }

  static String _fmtVn(double v) {
    String s = v.toStringAsFixed(3);
    while (s.endsWith('0')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
    return (s == '-0' || s.isEmpty) ? '0' : s.replaceAll('.', ',');
  }

  Widget _texOverlay(
    String rawTex,
    Color color, {
    double fontSize = 12.2,
    bool pillBg = false,
  }) {
    final String tex = _stripDollar(rawTex);
    if (tex.isEmpty) return const SizedBox.shrink();
    final Widget mathNode = ExcludeSemantics(
      child: Math.tex(
        tex,
        mathStyle: MathStyle.text,
        textStyle: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
        onErrorFallback: (_) => Text(
          tex,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    if (!pillBg) return mathNode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: const Color(0xE0FAF6EE),
        borderRadius: BorderRadius.circular(4),
      ),
      child: mathNode,
    );
  }

  List<Widget> _buildKatexOverlays(MindClockTheme mc, Size boxSize) {
    final double w = boxSize.width;
    final double h = boxSize.height;

    switch (kind) {
      case 'three_phase_circuit':
        final String lineTex =
            (params['lineVoltageTex'] ?? r'U_d').toString();
        final String phaseTex = (params['phaseVoltageTex'] ??
                (params['connection'] == 'delta'
                    ? r'U_p = U_d'
                    : r'U_p = U_d/\sqrt{3}'))
            .toString();
        return <Widget>[
          Positioned(
            left: 12,
            top: 10,
            child: _texOverlay(lineTex, mc.primary, fontSize: 12, pillBg: true),
          ),
          Positioned(
            right: 12,
            top: 10,
            child:
                _texOverlay(phaseTex, mc.sunrise, fontSize: 12, pillBg: true),
          ),
        ];

      case 'ph_scale_bar':
        final double phVal = ((params['phValue'] as num?)?.toDouble() ?? 7.0)
            .clamp(0.0, 14.0);
        final String zone = (params['zoneLabelVi'] ??
                (phVal < 5.5
                    ? 'Chua'
                    : phVal <= 7.5
                        ? 'Trung tính'
                        : 'Kiềm'))
            .toString();
        final double markerX = 20 + (phVal / 14.0) * (w - 40);
        return <Widget>[
          Positioned(
            left: (markerX - 44).clamp(6.0, (w - 110).clamp(6.0, w)),
            top: 8,
            child: _texOverlay(
              '\\text{pH}=${phVal.toStringAsFixed(1)} ($zone)',
              mc.error,
              fontSize: 11.5,
              pillBg: true,
            ),
          ),
        ];

      case 'shaded_region':
        final String sShape =
            (params['shape'] ?? 'dual_parabola_eye').toString();
        final String sUnit = (params['unit'] ?? '').toString().trim();
        final String uTex = sUnit.isNotEmpty ? '\\text{ $sUnit}' : '';
        String fmtNum(dynamic raw, double fallback) {
          final double v = (raw as num?)?.toDouble() ?? fallback;
          return v == v.roundToDouble()
              ? v.toInt().toString()
              : v.toStringAsFixed(1);
        }
        if (sShape == 'wall_semicircle_parabola') {
          final double wVal = (params['width'] as num?)?.toDouble() ?? 6.0;
          final double hVal = (params['height'] as num?)?.toDouble() ?? 3.0;
          final double bVal =
              (params['halfSpan'] as num?)?.toDouble() ?? (wVal / 4.0);
          final double hpVal = (params['parabolaHeight'] as num?)?.toDouble() ??
              (hVal * 0.67);
          return <Widget>[
            Positioned(
              left: (w * 0.5 - 20).clamp(6.0, w - 50),
              top: 4,
              child: _texOverlay(
                '${fmtNum(wVal, 6)}$uTex',
                mc.ink,
                fontSize: 11.8,
                pillBg: true,
              ),
            ),
            Positioned(
              right: 8,
              top: h * 0.48,
              child: _texOverlay(
                '${fmtNum(hVal, 3)}$uTex',
                mc.ink,
                fontSize: 11.8,
                pillBg: true,
              ),
            ),
            Positioned(
              left: (w * 0.5 - 58).clamp(6.0, w - 124),
              top: h - 22,
              child: _texOverlay(
                'h_p = ${fmtNum(hpVal, 2)}$uTex,\\; b = ${fmtNum(bVal, 1.5)}$uTex',
                mc.sunrise,
                fontSize: 11.2,
                pillBg: true,
              ),
            ),
          ];
        }
        if (sShape == 'square_two_parabolas') {
          final String sideStr = fmtNum(params['side'], 6);
          return <Widget>[
            Positioned(
              left: (w * 0.5 - 66).clamp(6.0, w - 30),
              top: h - 26,
              child: _texOverlay('O', mc.ink, fontSize: 11.5),
            ),
            Positioned(
              left: (w * 0.5 + 54).clamp(6.0, w - 76),
              top: 12,
              child: _texOverlay(
                'B($sideStr;\\,$sideStr)',
                mc.primary,
                fontSize: 11.2,
                pillBg: true,
              ),
            ),
            Positioned(
              left: (w * 0.5 - 28).clamp(6.0, w - 64),
              top: h - 20,
              child: _texOverlay(
                'a = $sideStr$uTex',
                mc.ink,
                fontSize: 11.4,
                pillBg: true,
              ),
            ),
          ];
        }
        if (sShape == 'two_cubic_ratio') {
          final List<dynamic> rootsRaw =
              (params['roots'] as List<dynamic>?) ?? const <dynamic>[-4, -1, 4];
          final double r1 =
              rootsRaw.isNotEmpty ? (rootsRaw[0] as num).toDouble() : -4.0;
          final double r2 =
              rootsRaw.length > 1 ? (rootsRaw[1] as num).toDouble() : -1.0;
          final double r3 =
              rootsRaw.length > 2 ? (rootsRaw[2] as num).toDouble() : 4.0;
          final double xMin = r1 - 0.6;
          final double xMax = r3 + 0.6;
          final double span = (xMax - xMin).abs() < 1e-6 ? 1.0 : (xMax - xMin);
          double mapX(double xv) => 22 + ((xv - xMin) / span) * (w - 44);
          return <Widget>[
            Positioned(
              left: ((mapX(r1) + mapX(r2)) * 0.5 - 12).clamp(6.0, w - 34),
              top: h * 0.25,
              child: _texOverlay('S_1', mc.primary, fontSize: 12, pillBg: true),
            ),
            Positioned(
              left: ((mapX(r2) + mapX(r3)) * 0.5 - 12).clamp(6.0, w - 34),
              top: h * 0.60,
              child: _texOverlay('S_2', mc.sunrise, fontSize: 12, pillBg: true),
            ),
            Positioned(
              left: (w * 0.5 - 78).clamp(6.0, w - 160),
              top: h - 22,
              child: _texOverlay(
                'x_1=${fmtNum(r1, -4)},\\; x_2=${fmtNum(r2, -1)},\\; x_3=${fmtNum(r3, 4)}',
                mc.ink,
                fontSize: 11.0,
                pillBg: true,
              ),
            ),
          ];
        }
        final String cHalfStr = fmtNum(params['halfSpan'], 3);
        final String topYStr = fmtNum(params['topY'], 2);
        final String botYStr = fmtNum(params['bottomY'], -1);
        final double eyeYZero = h * 0.54;
        return <Widget>[
          Positioned(
            left: (w * 0.14).clamp(4.0, w - 36),
            top: (eyeYZero + 8).clamp(4.0, h - 22),
            child: _texOverlay('-$cHalfStr', mc.ink, fontSize: 11.2),
          ),
          Positioned(
            right: (w * 0.14).clamp(4.0, w - 36),
            top: (eyeYZero + 8).clamp(4.0, h - 22),
            child: _texOverlay(cHalfStr, mc.ink, fontSize: 11.2),
          ),
          Positioned(
            left: (w * 0.5 - 24).clamp(6.0, w - 58),
            top: 8,
            child: _texOverlay(
              '(0;\\,$topYStr)',
              mc.primary,
              fontSize: 11.2,
              pillBg: true,
            ),
          ),
          Positioned(
            left: (w * 0.5 - 26).clamp(6.0, w - 62),
            top: h - 24,
            child: _texOverlay(
              '(0;\\,$botYStr)',
              mc.sunrise,
              fontSize: 11.2,
              pillBg: true,
            ),
          ),
        ];

      case 'solid_cross_section':
        final String scShape =
            (params['shape'] ?? 'paraboloid_cup').toString();
        final String scUnit = (params['unit'] ?? '').toString().trim();
        final String scuTex = scUnit.isNotEmpty ? '\\text{ $scUnit}' : '';
        String fmtSc(dynamic raw, double fallback) {
          final double v = (raw as num?)?.toDouble() ?? fallback;
          return v == v.roundToDouble()
              ? v.toInt().toString()
              : v.toStringAsFixed(1);
        }
        if (scShape == 'equilateral_cross_section') {
          return <Widget>[
            Positioned(
              left: (w * 0.5 - 88).clamp(6.0, w - 180),
              top: h - 22,
              child: _texOverlay(
                'R = ${fmtSc(params['radius'], 1)}$scuTex\\text{ · thiết diện tam giác đều}',
                mc.ink,
                fontSize: 10.8,
                pillBg: true,
              ),
            ),
          ];
        }
        final double fillFrac =
            ((params['fillFraction'] as num?)?.toDouble() ?? 0.25)
                .clamp(0.1, 0.9);
        final double hFrac = math.sqrt(fillFrac);
        const double cupTop = 28;
        final double cupBot = h - 18;
        final double waterY = cupBot - (cupBot - cupTop) * hFrac;
        return <Widget>[
          Positioned(
            left: (w * 0.5 - 28).clamp(6.0, w - 68),
            top: 4,
            child: _texOverlay(
              'D = ${fmtSc(params['diameter'], 8)}$scuTex',
              mc.ink,
              fontSize: 11.4,
              pillBg: true,
            ),
          ),
          Positioned(
            left: (w * 0.5 + 76).clamp(8.0, w - 76),
            top: h * 0.48,
            child: _texOverlay(
              'H = ${fmtSc(params['height'], 10)}$scuTex',
              mc.ink,
              fontSize: 11.4,
              pillBg: true,
            ),
          ),
          Positioned(
            left: (w * 0.5 - 82).clamp(6.0, w - 40),
            top: (waterY - 10).clamp(8.0, h - 24),
            child: _texOverlay(
              'h_1',
              mc.primary,
              fontSize: 11.6,
              pillBg: true,
            ),
          ),
        ];

      case 'cylinder_cone':
        final bool hasCyl = params['hasCylinder'] != false;
        final bool hasCone = params['hasCone'] == true;
        final String rTex = _stripDollar(
          (params['radiusTex'] ?? params['radiusLabel'] ?? 'r').toString(),
        );
        final String hCylTex = _stripDollar(
          (params['cylinderHeightTex'] ?? params['cylinderHeightLabel'] ?? 'h')
              .toString(),
        );
        final String hConeTex = _stripDollar(
          (params['coneHeightTex'] ?? params['coneHeightLabel'] ?? 'h_1')
              .toString(),
        );
        final String cTex = _stripDollar(
          (params['constraintTex'] ?? params['constraintLabel'] ?? '')
              .toString(),
        );
        final double cx = w * 0.45;
        return <Widget>[
          if (cTex.isNotEmpty)
            Positioned(
              left: 8,
              top: 6,
              child: _texOverlay(cTex, mc.primary, fontSize: 11.5, pillBg: true),
            ),
          if (hasCyl && hasCone)
            Positioned(
              left: (cx + 6).clamp(8.0, w - 70),
              top: h * 0.20,
              child: _texOverlay(hConeTex, mc.sunrise, fontSize: 11.5, pillBg: true),
            ),
          Positioned(
            left: (cx + 16).clamp(8.0, w - 60),
            top: h - 34,
            child: _texOverlay(rTex, mc.error, fontSize: 12, pillBg: true),
          ),
          Positioned(
            left: (cx + 62).clamp(8.0, w - 54),
            top: hasCyl && hasCone ? h * 0.60 : h * 0.48,
            child: _texOverlay(hCylTex, mc.ink, fontSize: 12),
          ),
        ];

      case 'space_oxyz':
        final double ox = w * 0.38;
        final double oy = h * 0.68;
        final List<dynamic> rawPts =
            (params['points'] as List<dynamic>?) ?? const <dynamic>[];
        final double? sphereR = (params['sphereRadius'] as num?)?.toDouble();
        double maxAbs = 2.0;
        if (sphereR != null && sphereR * 1.2 > maxAbs) {
          maxAbs = sphereR * 1.2;
        }
        for (final dynamic item in rawPts) {
          if (item is Map) {
            for (final String k in const <String>['x', 'y', 'z']) {
              final double v = ((item[k] as num?)?.toDouble() ?? 0.0).abs();
              if (v > maxAbs) maxAbs = v;
            }
          }
        }
        final double scale = (h * 0.25) / maxAbs;
        final List<Widget> overlays = <Widget>[
          Positioned(left: ox - 16, top: oy - 6, child: _texOverlay('O', mc.ink)),
          Positioned(left: ox + 6, top: 4, child: _texOverlay('z', mc.ink)),
          Positioned(left: w - 22, top: oy - 6, child: _texOverlay('y', mc.ink)),
          Positioned(
            left: (ox - 76).clamp(4.0, w - 28),
            top: h - 22,
            child: _texOverlay('x', mc.ink),
          ),
        ];
        if (rawPts.isEmpty) {
          final RegExpMatch? ptMatch = RegExp(
            r'\b([A-Z])\s*\(\s*(-?\d+(?:[.,]\d+)?\s*;\s*-?\d+(?:[.,]\d+)?\s*;\s*-?\d+(?:[.,]\d+)?)\s*\)',
          ).firstMatch(promptContext ?? '');
          final String ptTex = ptMatch != null
              ? '${ptMatch.group(1)}(${ptMatch.group(2)!.replaceAll(';', r';\,')})'
              : r'M(x;\,y;\,z)';
          overlays.add(
            Positioned(
              left: (ox + 48).clamp(8.0, w - 120),
              top: (oy - 46).clamp(4.0, h - 24),
              child: _texOverlay(ptTex, mc.primary, fontSize: 11.8, pillBg: true),
            ),
          );
        } else {
          for (int i = 0; i < rawPts.length && i < 3; i++) {
            final Map<dynamic, dynamic> pt =
                rawPts[i] as Map<dynamic, dynamic>;
            final double px = (pt['x'] as num?)?.toDouble() ?? 0.0;
            final double py = (pt['y'] as num?)?.toDouble() ?? 0.0;
            final double pz = (pt['z'] as num?)?.toDouble() ?? 0.0;
            final double sx =
                (ox - px * scale * 0.72 + py * scale * 1.05).clamp(24.0, w - 96);
            final double sy =
                (oy + px * scale * 0.38 - pz * scale * 1.02).clamp(16.0, h - 26);
            final String lbl = _stripDollar(
              (pt['tex'] ?? pt['label'] ?? pt['name'] ?? 'M').toString(),
            );
            overlays.add(
              Positioned(
                left: (sx + 6).clamp(8.0, w - 116),
                top: (sy - 10 + i * 14).clamp(4.0, h - 22),
                child: _texOverlay(
                  lbl,
                  i == 0 ? mc.error : mc.primary,
                  fontSize: 11.4,
                  pillBg: true,
                ),
              ),
            );
          }
          if (sphereR != null) {
            final String srTex = _stripDollar(
              (params['sphereRadiusTex'] ?? 'R = ${sphereR.toStringAsFixed(0)}')
                  .toString(),
            );
            overlays.add(
              Positioned(
                right: 10,
                top: 8,
                child: _texOverlay(srTex, mc.sunrise, fontSize: 11.5, pillBg: true),
              ),
            );
          }
        }
        return overlays;

      case 'space_pyramid':
        final String apex = (params['apex'] ?? 'S').toString();
        final List<String> baseVerts =
            ((params['baseVertices'] as List<dynamic>?) ??
                    const <dynamic>['A', 'B', 'C'])
                .map((dynamic e) => e.toString())
                .toList(growable: false);
        final String perp = (params['perpTarget'] ?? 'A').toString().toUpperCase();
        final bool isQuad = baseVerts.length >= 4;
        final bool centered = perp == 'O' || perp == 'H';
        final String altTex = _stripTrailingPunct(
          _stripDollar((params['altitudeTex'] ?? params['altitudeLabel'] ?? '').toString()),
        );
        final Map<String, Offset> tri = centered
            ? <String, Offset>{'A': Offset(w * 0.22, h * 0.72), 'B': Offset(w * 0.52, h - 16), 'C': Offset(w * 0.80, h * 0.72), 'O': Offset(w * 0.48, h * 0.77), 'H': Offset(w * 0.48, h * 0.77)}
            : <String, Offset>{'A': Offset(w * 0.28, h * 0.72), 'B': Offset(w * 0.52, h - 16), 'C': Offset(w * 0.80, h * 0.72)};
        final Map<String, Offset> quad = <String, Offset>{
          'A': Offset(w * 0.28, h * 0.65),
          'B': Offset(w * 0.15, h - 16),
          'C': Offset(w * 0.65, h - 16),
          'D': Offset(w * 0.78, h * 0.65),
          'O': Offset(w * 0.48, h * 0.77),
          'H': Offset(w * 0.48, h * 0.77),
        };
        final Map<String, Offset> ptsMap = isQuad ? quad : tri;
        String footKey = 'A';
        if (centered) {
          footKey = perp;
        } else {
          final int idx = baseVerts.indexWhere((String v) => v.toUpperCase() == perp);
          final List<String> keys = isQuad ? const <String>['A', 'B', 'C', 'D'] : const <String>['A', 'B', 'C'];
          footKey = keys[idx >= 0 && idx < keys.length ? idx : 0];
        }
        final Offset footPt = ptsMap[footKey] ?? ptsMap['A']!;
        return <Widget>[
          Positioned(left: (footPt.dx - 5).clamp(4.0, w - 20), top: 2, child: _texOverlay(apex, mc.primary)),
          if (!isQuad) ...<Widget>[
            Positioned(left: tri['A']!.dx - 16, top: tri['A']!.dy - 6, child: _texOverlay(baseVerts[0], mc.ink)),
            Positioned(left: tri['B']!.dx - 4, top: tri['B']!.dy - 4, child: _texOverlay(baseVerts[1], mc.ink)),
            Positioned(left: tri['C']!.dx + 4, top: tri['C']!.dy - 6, child: _texOverlay(baseVerts[2], mc.ink)),
          ] else ...<Widget>[
            Positioned(left: quad['A']!.dx - 14, top: quad['A']!.dy - 10, child: _texOverlay(baseVerts[0], mc.ink)),
            Positioned(left: quad['B']!.dx - 14, top: quad['B']!.dy - 4, child: _texOverlay(baseVerts[1], mc.ink)),
            Positioned(left: quad['C']!.dx + 4, top: quad['C']!.dy - 4, child: _texOverlay(baseVerts[2], mc.ink)),
            Positioned(left: quad['D']!.dx + 6, top: quad['D']!.dy - 8, child: _texOverlay(baseVerts[3], mc.ink)),
          ],
          if (centered)
            Positioned(
              left: footPt.dx + 4,
              top: footPt.dy - 6,
              child: _texOverlay(perp, mc.error, fontSize: 11.2),
            ),
          if (altTex.isNotEmpty)
            Positioned(
              left: footPt.dx > w * 0.55 ? null : 8,
              right: footPt.dx > w * 0.55 ? 8 : null,
              top: h * 0.36,
              child: _texOverlay(altTex, mc.error, fontSize: 11.5, pillBg: true),
            ),
        ];

      case 'variation_table':
        const double left = 10;
        const double top = 8;
        const double c1 = left + 44;
        const double r1 = top + 32;
        const double r2 = top + 66;
        final double span = (w - 20) - 44;
        final bool isRational = params['tableType'] == 'rational' || params['hasAsymptote'] == true;
        final int aSign = ((params['adSign'] ?? params['aSign']) as num?)?.toDouble().isNegative == true ? -1 : 1;
        if (isRational) {
          final String xAsym = _stripDollar((params['xAsymTex'] ?? 'x=${params['xAsym'] ?? 0}').toString());
          final String yAsym = _stripDollar((params['yAsymTex'] ?? '${params['yAsym'] ?? 0}').toString());
          final String signTok = aSign > 0 ? '+' : '-';
          final Color signCol = aSign > 0 ? mc.primary : mc.error;
          return <Widget>[
            Positioned(left: left + 16, top: top + 6, child: _texOverlay('x', mc.ink)),
            Positioned(left: left + 13, top: r1 + 6, child: _texOverlay("y'", mc.ink)),
            Positioned(left: left + 16, top: r2 + 22, child: _texOverlay('y', mc.ink)),
            Positioned(left: c1 + 6, top: top + 6, child: _texOverlay(r'-\infty', mc.ink, fontSize: 11)),
            Positioned(left: c1 + span * 0.44, top: top + 6, child: _texOverlay(xAsym, mc.error, fontSize: 10.8)),
            Positioned(left: w - 42, top: top + 6, child: _texOverlay(r'+\infty', mc.ink, fontSize: 11)),
            Positioned(left: c1 + span * 0.22, top: r1 + 6, child: _texOverlay(signTok, signCol)),
            Positioned(left: c1 + span * 0.72, top: r1 + 6, child: _texOverlay(signTok, signCol)),
            Positioned(left: c1 + 6, top: aSign > 0 ? h - 26 : r2 + 4, child: _texOverlay(yAsym, mc.ink, fontSize: 10.5)),
            Positioned(left: c1 + span * 0.36, top: aSign > 0 ? r2 + 4 : h - 26, child: _texOverlay(aSign > 0 ? r'+\infty' : r'-\infty', aSign > 0 ? mc.primary : mc.error, fontSize: 10.5)),
            Positioned(left: c1 + span * 0.54, top: aSign > 0 ? h - 26 : r2 + 4, child: _texOverlay(aSign > 0 ? r'-\infty' : r'+\infty', aSign > 0 ? mc.error : mc.primary, fontSize: 10.5)),
            Positioned(left: w - 46, top: aSign > 0 ? r2 + 4 : h - 26, child: _texOverlay(yAsym, mc.ink, fontSize: 10.5)),
          ];
        }
        final String x1 = _stripDollar((params['x1Tex'] ?? params['x1'] ?? 'x_1').toString());
        final String x2 = _stripDollar((params['x2Tex'] ?? params['x2'] ?? 'x_2').toString());
        final String y1 = _stripDollar((params['y1Tex'] ?? params['y1'] ?? (aSign > 0 ? r'y_{\mathrm{CĐ}}' : r'y_{\mathrm{CT}}')).toString());
        final String y2 = _stripDollar((params['y2Tex'] ?? params['y2'] ?? (aSign > 0 ? r'y_{\mathrm{CT}}' : r'y_{\mathrm{CĐ}}')).toString());
        final String s1 = aSign > 0 ? '+' : '-';
        final String s2 = aSign > 0 ? '-' : '+';
        final Color col1 = aSign > 0 ? mc.primary : mc.error;
        final Color col2 = aSign > 0 ? mc.error : mc.primary;
        return <Widget>[
          Positioned(left: left + 16, top: top + 6, child: _texOverlay('x', mc.ink)),
          Positioned(left: left + 13, top: r1 + 6, child: _texOverlay("y'", mc.ink)),
          Positioned(left: left + 16, top: r2 + 22, child: _texOverlay('y', mc.ink)),
          Positioned(left: c1 + 6, top: top + 6, child: _texOverlay(r'-\infty', mc.ink, fontSize: 11)),
          Positioned(left: c1 + span * 0.34, top: top + 6, child: _texOverlay(x1, mc.ink)),
          Positioned(left: c1 + span * 0.67, top: top + 6, child: _texOverlay(x2, mc.ink)),
          Positioned(left: w - 42, top: top + 6, child: _texOverlay(r'+\infty', mc.ink, fontSize: 11)),
          Positioned(left: c1 + span * 0.16, top: r1 + 6, child: _texOverlay(s1, col1)),
          Positioned(left: c1 + span * 0.34, top: r1 + 6, child: _texOverlay('0', mc.ink)),
          Positioned(left: c1 + span * 0.50, top: r1 + 6, child: _texOverlay(s2, col2)),
          Positioned(left: c1 + span * 0.67, top: r1 + 6, child: _texOverlay('0', mc.ink)),
          Positioned(left: c1 + span * 0.82, top: r1 + 6, child: _texOverlay(s1, col1)),
          Positioned(left: c1 + 6, top: aSign > 0 ? h - 26 : r2 + 4, child: _texOverlay(aSign > 0 ? r'-\infty' : r'+\infty', mc.ink, fontSize: 10.5)),
          Positioned(left: c1 + span * 0.31, top: aSign > 0 ? r2 + 4 : h - 26, child: _texOverlay(y1, col1, fontSize: 11.2)),
          Positioned(left: c1 + span * 0.65, top: aSign > 0 ? h - 26 : r2 + 4, child: _texOverlay(y2, col2, fontSize: 11.2)),
          Positioned(left: w - 42, top: aSign > 0 ? r2 + 4 : h - 26, child: _texOverlay(aSign > 0 ? r'+\infty' : r'-\infty', mc.ink, fontSize: 10.5)),
        ];

      case 'harmonic_wave':
        final double cy = h * 0.52;
        final String posA = _stripDollar((params['posAmpTex'] ?? params['amplitudeLabel'] ?? '+A').toString());
        final String negA = _stripDollar((params['negAmpTex'] ?? params['negAmplitudeLabel'] ?? '-A').toString());
        final String fTex = _stripDollar((params['formulaTex'] ?? '').toString());
        final String phTex = _stripDollar((params['phaseTex'] ?? '').toString());
        return <Widget>[
          Positioned(left: 4, top: 18, child: _texOverlay(posA, mc.primary, fontSize: 11)),
          Positioned(left: 24, top: cy + 3, child: _texOverlay('O', mc.ink, fontSize: 11)),
          Positioned(left: 4, top: h - 30, child: _texOverlay(negA, mc.error, fontSize: 11)),
          Positioned(left: w - 22, top: cy + 3, child: _texOverlay('t', mc.ink, fontSize: 11.5)),
          if (phTex.isNotEmpty)
            Positioned(left: 42, top: 4, child: _texOverlay(phTex, mc.error, fontSize: 10.8, pillBg: true)),
          if (fTex.isNotEmpty)
            Positioned(right: 10, top: 4, child: _texOverlay(fTex, mc.ink, fontSize: 10.8, pillBg: true)),
        ];

      case 'wave_circuit':
        return <Widget>[
          Positioned(left: 18, top: h * 0.24, child: _texOverlay('A', mc.ink, fontSize: 11.5)),
          Positioned(left: w * 0.26, top: h * 0.16, child: _texOverlay(_stripDollar((params['rTex'] ?? 'R').toString()), mc.primary, fontSize: 11.5)),
          Positioned(left: w * 0.51, top: h * 0.16, child: _texOverlay(_stripDollar((params['lTex'] ?? 'L').toString()), mc.sunrise, fontSize: 11.5)),
          Positioned(left: w * 0.74, top: h * 0.16, child: _texOverlay(_stripDollar((params['cTex'] ?? 'C').toString()), mc.error, fontSize: 11.5)),
          Positioned(right: 18, top: h * 0.24, child: _texOverlay('B', mc.ink, fontSize: 11.5)),
          Positioned(
            left: w * 0.20,
            right: w * 0.20,
            bottom: 8,
            child: Center(
              child: _texOverlay(
                _stripDollar((params['uTex'] ?? r'u_{AB} = U_0\cos(\omega t + \varphi)').toString()),
                mc.ink,
                fontSize: 10.8,
                pillBg: true,
              ),
            ),
          ),
        ];

      case 'rlc_vector_diagram':
        final num? rV = params['rVal'] as num?;
        final num? zlV = params['zlVal'] as num?;
        final num? zcV = params['zcVal'] as num?;
        final num? zV = params['zVal'] as num?;
        final num? phiD = params['phiDeg'] as num?;
        return <Widget>[
          Positioned(left: w * 0.24, top: h * 0.54, child: _texOverlay('O', mc.ink, fontSize: 10.8)),
          Positioned(right: 14, top: h * 0.42, child: _texOverlay('I', mc.inkMuted, fontSize: 11)),
          Positioned(
            left: w * 0.40,
            top: h * 0.56,
            child: _texOverlay(rV != null ? 'R=${_fmtClean(rV.toDouble())}\\,\\Omega' : 'R', mc.primary, fontSize: 10.8, pillBg: true),
          ),
          if (zlV != null && zlV > 0)
            Positioned(left: 8, top: 10, child: _texOverlay('Z_L=${_fmtClean(zlV.toDouble())}\\,\\Omega', mc.sunrise, fontSize: 10.5, pillBg: true)),
          if (zcV != null && zcV > 0)
            Positioned(left: 8, bottom: 10, child: _texOverlay('Z_C=${_fmtClean(zcV.toDouble())}\\,\\Omega', const Color(0xFF1D72B8), fontSize: 10.5, pillBg: true)),
          Positioned(
            right: 10,
            top: 12,
            child: _texOverlay(zV != null ? 'Z=${_fmtClean(zV.toDouble())}\\,\\Omega' : 'Z', mc.error, fontSize: 10.8, pillBg: true),
          ),
          if (phiD != null)
            Positioned(right: 10, bottom: 10, child: _texOverlay('\\varphi\\approx ${phiD.round()}^\\circ', mc.error, fontSize: 10.5, pillBg: true)),
        ];

      case 'dc_circuit':
        final String conn = (params['connection'] ?? 'single').toString();
        final num? emfV = params['emfVal'] as num?;
        final num? riV = params['rInternal'] as num?;
        final num? r1V = params['r1Val'] as num?;
        final num? r2V = params['r2Val'] as num?;
        final String srcTex = (emfV != null && riV != null)
            ? '\\mathcal{E}=${_fmtClean(emfV.toDouble())}\\text{ V},\\; r=${_fmtClean(riV.toDouble())}\\,\\Omega'
            : (emfV != null
                ? '\\mathcal{E}=${_fmtClean(emfV.toDouble())}\\text{ V}'
                : (riV != null ? 'r=${_fmtClean(riV.toDouble())}\\,\\Omega' : r'\mathcal{E},\,r'));
        return <Widget>[
          if (conn == 'parallel') ...<Widget>[
            Positioned(left: w * 0.42, top: 4, child: _texOverlay(r1V != null ? 'R_1=${_fmtClean(r1V.toDouble())}\\,\\Omega' : 'R_1', mc.primary, fontSize: 10.4, pillBg: true)),
            Positioned(left: w * 0.42, top: h * 0.42, child: _texOverlay(r2V != null ? 'R_2=${_fmtClean(r2V.toDouble())}\\,\\Omega' : 'R_2', mc.sunrise, fontSize: 10.4, pillBg: true)),
          ] else if (conn == 'series') ...<Widget>[
            Positioned(left: w * 0.24, top: 10, child: _texOverlay(r1V != null ? 'R_1=${_fmtClean(r1V.toDouble())}\\,\\Omega' : 'R_1', mc.primary, fontSize: 10.4, pillBg: true)),
            Positioned(left: w * 0.56, top: 10, child: _texOverlay(r2V != null ? 'R_2=${_fmtClean(r2V.toDouble())}\\,\\Omega' : 'R_2', mc.sunrise, fontSize: 10.4, pillBg: true)),
          ] else
            Positioned(left: w * 0.42, top: 10, child: _texOverlay(r1V != null ? 'R=${_fmtClean(r1V.toDouble())}\\,\\Omega' : 'R', mc.primary, fontSize: 10.8, pillBg: true)),
          Positioned(
            left: w * 0.20,
            right: w * 0.20,
            bottom: 4,
            child: Center(child: _texOverlay(srcTex, mc.ink, fontSize: 10.5, pillBg: true)),
          ),
        ];

      case 'bar_chart':
        final List<dynamic> bars =
            (params['bars'] as List<dynamic>?) ?? const <dynamic>[];
        if (bars.isEmpty) {
          return <Widget>[
            Positioned(left: 14, top: 6, child: _texOverlay('n_i', mc.ink, fontSize: 11.5)),
          ];
        }
        double maxV = 1.0;
        for (final dynamic b in bars) {
          if (b is Map) {
            final double v = (b['value'] as num?)?.toDouble() ?? 0.0;
            if (v > maxV) maxV = v;
          }
        }
        final double base = h - 24;
        final double slot = (w - 64) / bars.length;
        final List<Widget> barPins = <Widget>[];
        for (int i = 0; i < bars.length; i++) {
          final Map<dynamic, dynamic> b = bars[i] as Map<dynamic, dynamic>;
          final double val = (b['value'] as num?)?.toDouble() ?? 0.0;
          final double bh = ((base - 26) * (val / maxV)).clamp(8.0, base - 26);
          final double bx = 42 + i * slot;
          final String lblTex = _stripDollar(
            (b['labelTex'] ?? b['label'] ?? '').toString().replaceAll(';', r';\,'),
          );
          barPins.add(
            Positioned(
              left: bx + 2,
              top: (base - bh - 18).clamp(2.0, base - 16),
              child: _texOverlay(
                val == val.roundToDouble() ? val.toInt().toString() : val.toString(),
                mc.ink,
                fontSize: 10.8,
              ),
            ),
          );
          if (lblTex.isNotEmpty) {
            barPins.add(
              Positioned(
                left: (bx - 4).clamp(2.0, w - 54),
                top: base + 3,
                child: _texOverlay(lblTex, mc.inkMuted, fontSize: 10),
              ),
            );
          }
        }
        return barPins;

      case 'pv_diagram':
      case 'heating_curve':
      case 'magnetic_loop':
      case 'electrochem_cell':
        return const <Widget>[];

      case 'function_graph':
        final double cx = w * 0.48;
        final double cy = h * 0.54;
        final String gType = (params['graphType'] ?? params['family'] ?? '').toString();
        final double xAsym = (params['xAsym'] as num?)?.toDouble() ?? 0.0;
        final double yAsym = (params['yAsym'] as num?)?.toDouble() ?? 0.0;
        return <Widget>[
          Positioned(left: cx - 15, top: cy + 3, child: _texOverlay('O', mc.ink, fontSize: 11.5)),
          Positioned(left: w - 20, top: cy + 3, child: _texOverlay('x', mc.ink)),
          Positioned(left: cx + 6, top: 4, child: _texOverlay('y', mc.ink)),
          if (gType == 'rational' && params['a'] != null) ...<Widget>[
            Positioned(
              left: (cx + xAsym * 10 + 4).clamp(8.0, w - 70),
              top: 10,
              child: _texOverlay(
                _stripDollar((params['xAsymTex'] ?? 'x = ${_fmtClean(xAsym)}').toString()),
                mc.error,
                fontSize: 11.2,
                pillBg: true,
              ),
            ),
            Positioned(
              left: 12,
              top: (cy - yAsym * 8 - 18).clamp(6.0, h - 26),
              child: _texOverlay(
                _stripDollar((params['yAsymTex'] ?? 'y = ${_fmtClean(yAsym)}').toString()),
                mc.sunrise,
                fontSize: 11.2,
                pillBg: true,
              ),
            ),
          ],
          if ((params['vertexTex'] ?? '').toString().isNotEmpty)
            Positioned(
              left: (cx + 8).clamp(8.0, w - 90),
              top: (cy + 12).clamp(6.0, h - 24),
              child: _texOverlay(_stripDollar(params['vertexTex'].toString()), mc.error, fontSize: 11.0, pillBg: true),
            ),
        ];

      default:
        return const <Widget>[];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isDiagramAllowedForSubject(kind, subjectCode)) {
      return const SizedBox.shrink();
    }
    if (kind == 'space_oxyz') {
      final List<dynamic> pts = (params['points'] as List<dynamic>?) ?? const <dynamic>[];
      if (pts.isEmpty) return const SizedBox.shrink();
    }
    if (kind == 'bar_chart') {
      final List<dynamic> bars = (params['bars'] as List<dynamic>?) ?? const <dynamic>[];
      if (bars.isEmpty) return const SizedBox.shrink();
    }
    if (kind == 'heating_curve') {
      if (params['tStart'] == null || params['tEnd'] == null) {
        return const SizedBox.shrink();
      }
    }
    if (kind == 'function_graph') {
      final String gType = (params['graphType'] ?? params['family'] ?? '').toString();
      if (gType == 'rational') {
        if (params['a'] == null || params['b'] == null || params['c'] == null || params['d'] == null) {
          return const SizedBox.shrink();
        }
      } else if (gType == 'polynomial' || gType.isEmpty) {
        final List<dynamic>? coeffs = params['coeffs'] as List<dynamic>?;
        if (coeffs == null || coeffs.length < 4) return const SizedBox.shrink();
      }
    }
    final MindClockTheme mc = context.mc;
    final String effectiveTitle =
        (titleVi != null && titleVi!.trim().isNotEmpty)
            ? titleVi!.trim()
            : defaultTitleFor(kind);
    final double canvasHeight =
        kind == 'variation_table' ? 132 : 154;

    return Container(
      key: const ValueKey<String>('diagnostic-question-diagram-card'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: mc.paper,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(color: mc.outline, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.insights_outlined, size: 16, color: mc.primary),
              const SizedBox(width: 6),
              Expanded(
                child: MathFormulaText(
                  effectiveTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mc.captionStyle.copyWith(
                    color: mc.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: canvasHeight,
            child: LayoutBuilder(
              builder: (BuildContext ctx, BoxConstraints constraints) {
                final Size boxSize = Size(constraints.maxWidth, canvasHeight);
                return Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _QuestionDiagramPainter(
                          kind: kind,
                          params: params,
                          primaryColor: mc.primary,
                          accentColor: mc.sunrise,
                          errorColor: mc.error,
                          axisColor: mc.ink,
                          gridColor: mc.outline,
                        ),
                      ),
                    ),
                    ..._buildKatexOverlays(mc, boxSize),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionDiagramPainter extends CustomPainter {
  const _QuestionDiagramPainter({
    required this.kind,
    required this.params,
    required this.primaryColor,
    required this.accentColor,
    required this.errorColor,
    required this.axisColor,
    required this.gridColor,
  });

  final String kind;
  final Map<String, dynamic> params;
  final Color primaryColor;
  final Color accentColor;
  final Color errorColor;
  final Color axisColor;
  final Color gridColor;

  void _drawArrow(Canvas canvas, Offset from, Offset to, Paint paint) {
    canvas.drawLine(from, to, paint);
    final double angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const double headLen = 6.5;
    final Path head = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - headLen * math.cos(angle - 0.45),
        to.dy - headLen * math.sin(angle - 0.45),
      )
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - headLen * math.cos(angle + 0.45),
        to.dy - headLen * math.sin(angle + 0.45),
      );
    canvas.drawPath(head, paint);
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    final double dist = (p2 - p1).distance;
    if (dist <= 0) return;
    const double dash = 4.5;
    const double gap = 3.5;
    final Offset dir = (p2 - p1) / dist;
    double cur = 0;
    while (cur < dist) {
      final double end = math.min(cur + dash, dist);
      canvas.drawLine(p1 + dir * cur, p1 + dir * end, paint);
      cur += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final Paint curvePaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final Paint accentPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke;
    final Paint errPaint = Paint()
      ..color = errorColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final Paint dashedGrid = Paint()
      ..color = gridColor
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    switch (kind) {
      case 'cylinder_cone':
        final bool hasCyl = params['hasCylinder'] != false;
        final bool hasCone = params['hasCone'] == true;
        final double cx = size.width * 0.45;
        const double rx = 48;
        const double ry = 11;
        const double topY = 18;
        final double joinY = hasCyl && hasCone ? size.height * 0.44 : topY + 12;
        final double botY = size.height - 18;

        if (hasCone) {
          final double baseConeY = hasCyl ? joinY : botY;
          final Path coneFill = Path()
            ..moveTo(cx, topY)
            ..lineTo(cx - rx, baseConeY)
            ..lineTo(cx + rx, baseConeY)
            ..close();
          canvas.drawPath(
            coneFill,
            Paint()
              ..color = primaryColor.withValues(alpha: 0.09)
              ..style = PaintingStyle.fill,
          );
          canvas.drawLine(Offset(cx, topY), Offset(cx - rx, baseConeY), curvePaint);
          canvas.drawLine(Offset(cx, topY), Offset(cx + rx, baseConeY), curvePaint);
          _drawDashedLine(canvas, Offset(cx, topY), Offset(cx, baseConeY), accentPaint);
        }
        if (hasCyl) {
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx, joinY), width: rx * 2, height: ry * 2),
            hasCone ? dashedGrid : curvePaint,
          );
          canvas.drawLine(Offset(cx - rx, joinY), Offset(cx - rx, botY), curvePaint);
          canvas.drawLine(Offset(cx + rx, joinY), Offset(cx + rx, botY), curvePaint);
          canvas.drawLine(Offset(cx + rx + 14, joinY), Offset(cx + rx + 14, botY), axisPaint);
        }
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, botY), width: rx * 2, height: ry * 2),
          curvePaint,
        );
        canvas.drawLine(Offset(cx, botY), Offset(cx + rx, botY), errPaint);
        canvas.drawCircle(Offset(cx, botY), 2.8, Paint()..color = errorColor);
        break;

      case 'space_oxyz':
        final Offset o = Offset(size.width * 0.38, size.height * 0.68);
        _drawArrow(canvas, o, Offset(o.dx, 14), axisPaint);
        _drawArrow(canvas, o, Offset(size.width - 22, o.dy), axisPaint);
        _drawArrow(canvas, o, Offset(o.dx - 76, size.height - 14), axisPaint);

        final List<dynamic> rawPts =
            (params['points'] as List<dynamic>?) ?? const <dynamic>[];
        final double? sphereR = (params['sphereRadius'] as num?)?.toDouble();
        if (rawPts.isEmpty) {
          final Offset m = Offset(o.dx + 46, o.dy - 36);
          _drawDashedLine(canvas, Offset(m.dx, o.dy), m, dashedGrid);
          _drawArrow(canvas, o, m, accentPaint);
          canvas.drawCircle(m, 3.5, Paint()..color = errorColor);
        } else {
          double maxAbs = 2.0;
          if (sphereR != null && sphereR * 1.2 > maxAbs) maxAbs = sphereR * 1.2;
          for (final dynamic item in rawPts) {
            if (item is Map) {
              for (final String k in const <String>['x', 'y', 'z']) {
                final double v = ((item[k] as num?)?.toDouble() ?? 0.0).abs();
                if (v > maxAbs) maxAbs = v;
              }
            }
          }
          final double scale = (size.height * 0.25) / maxAbs;
          for (int i = 0; i < rawPts.length && i < 3; i++) {
            final Map<dynamic, dynamic> pt = rawPts[i] as Map<dynamic, dynamic>;
            final double px = (pt['x'] as num?)?.toDouble() ?? 0.0;
            final double py = (pt['y'] as num?)?.toDouble() ?? 0.0;
            final double pz = (pt['z'] as num?)?.toDouble() ?? 0.0;
            final Offset projOxy = Offset(
              (o.dx - px * scale * 0.72 + py * scale * 1.05).clamp(22.0, size.width - 24),
              (o.dy + px * scale * 0.38).clamp(20.0, size.height - 14),
            );
            final Offset proj3d = Offset(
              projOxy.dx,
              (o.dy + px * scale * 0.38 - pz * scale * 1.02).clamp(16.0, size.height - 16),
            );
            _drawDashedLine(canvas, o, projOxy, dashedGrid);
            _drawDashedLine(canvas, projOxy, proj3d, dashedGrid);
            if (i == 0 && sphereR != null) {
              final double srPx = (sphereR * scale * 0.55).clamp(16.0, 34.0);
              canvas.drawCircle(
                proj3d,
                srPx,
                Paint()
                  ..color = primaryColor.withValues(alpha: 0.10)
                  ..style = PaintingStyle.fill,
              );
              canvas.drawCircle(proj3d, srPx, curvePaint);
            }
            canvas.drawCircle(
              proj3d,
              3.5,
              Paint()..color = i == 0 ? errorColor : primaryColor,
            );
          }
        }
        break;

      case 'space_pyramid':
        final List<dynamic> bv =
            (params['baseVertices'] as List<dynamic>?) ??
                const <dynamic>['A', 'B', 'C'];
        final String perp = (params['perpTarget'] ?? 'A').toString().toUpperCase();
        final bool isQuad = bv.length >= 4;
        final bool centered = perp == 'O' || perp == 'H';
        final Map<String, Offset> tri = centered
            ? <String, Offset>{'A': Offset(size.width * 0.22, size.height * 0.72), 'B': Offset(size.width * 0.52, size.height - 16), 'C': Offset(size.width * 0.80, size.height * 0.72), 'O': Offset(size.width * 0.48, size.height * 0.77), 'H': Offset(size.width * 0.48, size.height * 0.77)}
            : <String, Offset>{'A': Offset(size.width * 0.28, size.height * 0.72), 'B': Offset(size.width * 0.52, size.height - 16), 'C': Offset(size.width * 0.80, size.height * 0.72)};
        final Map<String, Offset> quad = <String, Offset>{
          'A': Offset(size.width * 0.28, size.height * 0.65),
          'B': Offset(size.width * 0.15, size.height - 16),
          'C': Offset(size.width * 0.65, size.height - 16),
          'D': Offset(size.width * 0.78, size.height * 0.65),
          'O': Offset(size.width * 0.48, size.height * 0.77),
          'H': Offset(size.width * 0.48, size.height * 0.77),
        };
        final Map<String, Offset> ptsMap = isQuad ? quad : tri;
        String footKey = 'A';
        if (centered) {
          footKey = perp;
        } else {
          final int idx = bv.indexWhere((dynamic v) => v.toString().toUpperCase() == perp);
          final List<String> keys = isQuad ? const <String>['A', 'B', 'C', 'D'] : const <String>['A', 'B', 'C'];
          footKey = keys[idx >= 0 && idx < keys.length ? idx : 0];
        }
        final Offset foot = ptsMap[footKey] ?? ptsMap['A']!;
        final Offset s = Offset(foot.dx, 16);
        final double raDir = foot.dx > size.width * 0.65 ? -7.0 : 7.0;

        if (!isQuad) {
          _drawDashedLine(canvas, tri['A']!, tri['C']!, dashedGrid);
          for (final String k in const <String>['A', 'B', 'C']) {
            canvas.drawLine(s, tri[k]!, (!centered && k == footKey) ? errPaint : curvePaint);
          }
          canvas.drawLine(tri['A']!, tri['B']!, axisPaint);
          canvas.drawLine(tri['B']!, tri['C']!, axisPaint);
          if (centered) _drawDashedLine(canvas, s, foot, errPaint);
        } else {
          _drawDashedLine(canvas, quad['A']!, quad['B']!, dashedGrid);
          _drawDashedLine(canvas, quad['A']!, quad['D']!, dashedGrid);
          for (final String k in const <String>['A', 'B', 'C', 'D']) {
            final bool isAlt = !centered && k == footKey;
            if (k == 'A' && !isAlt) {
              _drawDashedLine(canvas, s, quad[k]!, curvePaint);
            } else {
              canvas.drawLine(s, quad[k]!, isAlt ? errPaint : curvePaint);
            }
          }
          canvas.drawLine(quad['B']!, quad['C']!, axisPaint);
          canvas.drawLine(quad['C']!, quad['D']!, axisPaint);
          if (centered) {
            _drawDashedLine(canvas, quad['A']!, quad['C']!, dashedGrid);
            _drawDashedLine(canvas, quad['B']!, quad['D']!, dashedGrid);
            _drawDashedLine(canvas, s, foot, errPaint);
          }
        }
        final Path ra = Path()
          ..moveTo(foot.dx, foot.dy - 7)
          ..lineTo(foot.dx + raDir, foot.dy - 7)
          ..lineTo(foot.dx + raDir, foot.dy);
        canvas.drawPath(ra, errPaint);
        break;

      case 'variation_table':
        final Rect box = Rect.fromLTWH(10, 8, size.width - 20, size.height - 16);
        canvas.drawRect(box, axisPaint);
        final double r1 = box.top + 32;
        final double r2 = box.top + 66;
        final double c1 = box.left + 44;
        canvas.drawLine(Offset(box.left, r1), Offset(box.right, r1), axisPaint);
        canvas.drawLine(Offset(box.left, r2), Offset(box.right, r2), axisPaint);
        canvas.drawLine(Offset(c1, box.top), Offset(c1, box.bottom), axisPaint);

        final double w = box.right - c1;
        final bool isRational = params['tableType'] == 'rational' || params['hasAsymptote'] == true;
        final int aSign = ((params['adSign'] ?? params['aSign']) as num?)?.toDouble().isNegative == true ? -1 : 1;
        if (isRational) {
          final double asymX = c1 + w * 0.50;
          canvas.drawLine(Offset(asymX - 2, r1), Offset(asymX - 2, box.bottom), errPaint);
          canvas.drawLine(Offset(asymX + 2, r1), Offset(asymX + 2, box.bottom), errPaint);
          if (aSign > 0) {
            _drawArrow(canvas, Offset(c1 + 22, box.bottom - 14), Offset(asymX - 18, r2 + 12), curvePaint);
            _drawArrow(canvas, Offset(asymX + 18, box.bottom - 14), Offset(box.right - 22, r2 + 12), curvePaint);
          } else {
            _drawArrow(canvas, Offset(c1 + 22, r2 + 12), Offset(asymX - 18, box.bottom - 14), errPaint);
            _drawArrow(canvas, Offset(asymX + 18, r2 + 12), Offset(box.right - 22, box.bottom - 14), errPaint);
          }
        } else if (aSign > 0) {
          _drawArrow(canvas, Offset(c1 + 18, box.bottom - 14), Offset(c1 + w * 0.30, r2 + 14), curvePaint);
          _drawArrow(canvas, Offset(c1 + w * 0.38, r2 + 14), Offset(c1 + w * 0.63, box.bottom - 14), errPaint);
          _drawArrow(canvas, Offset(c1 + w * 0.72, box.bottom - 14), Offset(box.right - 16, r2 + 14), curvePaint);
        } else {
          _drawArrow(canvas, Offset(c1 + 18, r2 + 14), Offset(c1 + w * 0.30, box.bottom - 14), errPaint);
          _drawArrow(canvas, Offset(c1 + w * 0.38, box.bottom - 14), Offset(c1 + w * 0.63, r2 + 14), curvePaint);
          _drawArrow(canvas, Offset(c1 + w * 0.72, r2 + 14), Offset(box.right - 16, box.bottom - 14), errPaint);
        }
        break;

      case 'harmonic_wave':
        final double cy = size.height * 0.52;
        final double phaseRad = (params['phaseRad'] as num?)?.toDouble() ?? 0.0;
        _drawArrow(canvas, Offset(18, cy), Offset(size.width - 16, cy), axisPaint);
        _drawArrow(canvas, Offset(36, size.height - 12), const Offset(36, 12), axisPaint);
        _drawDashedLine(canvas, const Offset(36, 26), Offset(size.width - 24, 26), dashedGrid);
        _drawDashedLine(
          canvas,
          Offset(36, size.height - 22),
          Offset(size.width - 24, size.height - 22),
          dashedGrid,
        );
        final Path wave = Path();
        final double span = size.width - 64;
        for (int i = 0; i <= 80; i++) {
          final double t = i / 80.0;
          final double x = 36 + span * t;
          final double y = cy - (cy - 26) * math.cos(t * math.pi * 2.5 + phaseRad);
          if (i == 0) {
            wave.moveTo(x, y);
          } else {
            wave.lineTo(x, y);
          }
        }
        canvas.drawPath(wave, curvePaint);
        final double y0 = cy - (cy - 26) * math.cos(phaseRad);
        canvas.drawCircle(Offset(36, y0), 3.6, Paint()..color = errorColor);
        break;

      case 'wave_circuit':
        final double midY = size.height * 0.44;
        canvas.drawLine(Offset(20, midY), Offset(62, midY), axisPaint);
        canvas.drawRect(Rect.fromLTWH(62, midY - 11, 46, 22), curvePaint);
        canvas.drawLine(Offset(108, midY), Offset(132, midY), axisPaint);
        final Path coil = Path()..moveTo(132, midY);
        for (int i = 0; i < 4; i++) {
          final double x0 = 132 + i * 14.0;
          coil.arcToPoint(Offset(x0 + 14, midY), radius: const Radius.circular(7), clockwise: true);
        }
        canvas.drawPath(coil, accentPaint);
        canvas.drawLine(Offset(188, midY), Offset(216, midY), axisPaint);
        canvas.drawLine(Offset(216, midY - 15), Offset(216, midY + 15), errPaint);
        canvas.drawLine(Offset(226, midY - 15), Offset(226, midY + 15), errPaint);
        canvas.drawLine(Offset(226, midY), Offset(size.width - 20, midY), axisPaint);
        canvas.drawCircle(Offset(20, midY), 3.2, Paint()..color = axisColor);
        canvas.drawCircle(Offset(size.width - 20, midY), 3.2, Paint()..color = axisColor);
        break;

      case 'rlc_vector_diagram':
        final double rV = (params['rVal'] as num?)?.toDouble() ?? 40.0;
        final double zlV = (params['zlVal'] as num?)?.toDouble() ?? 0.0;
        final double zcV = (params['zcVal'] as num?)?.toDouble() ?? 0.0;
        final Offset o = Offset(size.width * 0.28, size.height * 0.52);
        final double maxMag = math.max(1.0, math.max(rV, math.max(zlV, zcV)));
        final double sc = (size.height * 0.34) / maxMag;
        final double rEndX = (o.dx + math.max(28.0, rV * sc * 1.4)).clamp(o.dx + 20, size.width - 36);
        final double netY = (o.dy - (zlV - zcV) * sc).clamp(18.0, size.height - 18);
        _drawDashedLine(canvas, Offset(24, o.dy), Offset(size.width - 20, o.dy), dashedGrid);
        _drawArrow(canvas, o, Offset(rEndX, o.dy), curvePaint);
        if (zlV > 0) _drawArrow(canvas, o, Offset(o.dx, (o.dy - zlV * sc).clamp(14.0, o.dy - 8)), accentPaint);
        if (zcV > 0) {
          _drawArrow(
            canvas,
            o,
            Offset(o.dx, (o.dy + zcV * sc).clamp(o.dy + 8, size.height - 14)),
            Paint()..color = const Color(0xFF1D72B8)..strokeWidth = 2.0,
          );
        }
        _drawDashedLine(canvas, Offset(rEndX, o.dy), Offset(rEndX, netY), dashedGrid);
        _drawDashedLine(canvas, Offset(o.dx, netY), Offset(rEndX, netY), dashedGrid);
        _drawArrow(canvas, o, Offset(rEndX, netY), errPaint);
        canvas.drawCircle(o, 3.0, Paint()..color = axisColor);
        break;

      case 'dc_circuit':
        final String conn = (params['connection'] ?? 'single').toString();
        final double lx = 50, rx = size.width - 50, ty = 38, by = size.height - 34;
        final double mx = size.width * 0.5;
        canvas.drawLine(Offset(lx, by), Offset(mx - 12, by), axisPaint);
        canvas.drawLine(Offset(mx + 12, by), Offset(rx, by), axisPaint);
        canvas.drawLine(Offset(mx - 12, by - 14), Offset(mx - 12, by + 14), curvePaint);
        canvas.drawLine(Offset(mx - 3, by - 8), Offset(mx - 3, by + 8), errPaint);
        canvas.drawLine(Offset(mx + 3, by - 14), Offset(mx + 3, by + 14), curvePaint);
        canvas.drawLine(Offset(mx + 12, by - 8), Offset(mx + 12, by + 8), errPaint);
        canvas.drawLine(Offset(lx, by), Offset(lx, ty), axisPaint);
        canvas.drawLine(Offset(rx, by), Offset(rx, ty), axisPaint);
        if (conn == 'parallel') {
          canvas.drawLine(Offset(lx, ty), Offset(lx + 32, ty), axisPaint);
          canvas.drawLine(Offset(rx - 32, ty), Offset(rx, ty), axisPaint);
          canvas.drawLine(Offset(lx + 32, ty - 16), Offset(lx + 32, ty + 16), axisPaint);
          canvas.drawLine(Offset(rx - 32, ty - 16), Offset(rx - 32, ty + 16), axisPaint);
          canvas.drawLine(Offset(lx + 32, ty - 16), Offset(mx - 22, ty - 16), axisPaint);
          canvas.drawLine(Offset(mx + 22, ty - 16), Offset(rx - 32, ty - 16), axisPaint);
          canvas.drawRect(Rect.fromLTWH(mx - 22, ty - 25, 44, 18), curvePaint);
          canvas.drawLine(Offset(lx + 32, ty + 16), Offset(mx - 22, ty + 16), axisPaint);
          canvas.drawLine(Offset(mx + 22, ty + 16), Offset(rx - 32, ty + 16), axisPaint);
          canvas.drawRect(Rect.fromLTWH(mx - 22, ty + 7, 44, 18), accentPaint);
        } else if (conn == 'series') {
          canvas.drawLine(Offset(lx, ty), Offset(mx - 58, ty), axisPaint);
          canvas.drawRect(Rect.fromLTWH(mx - 58, ty - 10, 44, 20), curvePaint);
          canvas.drawLine(Offset(mx - 14, ty), Offset(mx + 14, ty), axisPaint);
          canvas.drawRect(Rect.fromLTWH(mx + 14, ty - 10, 44, 20), accentPaint);
          canvas.drawLine(Offset(mx + 58, ty), Offset(rx, ty), axisPaint);
        } else {
          canvas.drawLine(Offset(lx, ty), Offset(mx - 26, ty), axisPaint);
          canvas.drawRect(Rect.fromLTWH(mx - 26, ty - 10, 52, 20), curvePaint);
          canvas.drawLine(Offset(mx + 26, ty), Offset(rx, ty), axisPaint);
        }
        break;

      case 'bar_chart':
        final double base = size.height - 24;
        _drawArrow(canvas, Offset(28, base), Offset(size.width - 16, base), axisPaint);
        _drawArrow(canvas, Offset(28, base), const Offset(28, 14), axisPaint);
        final List<dynamic> bars =
            (params['bars'] as List<dynamic>?) ?? const <dynamic>[];
        final List<double> values = bars.isNotEmpty
            ? bars
                .map((dynamic b) =>
                    b is Map ? ((b['value'] as num?)?.toDouble() ?? 1.0) : 1.0)
                .toList(growable: false)
            : const <double>[4, 7, 6, 9];
        final double maxV =
            values.fold<double>(1.0, (double m, double v) => v > m ? v : m);
        final double slot = (size.width - 64) / values.length;
        for (int i = 0; i < values.length; i++) {
          final double bh = ((base - 26) * (values[i] / maxV)).clamp(8.0, base - 26);
          final Rect r = Rect.fromLTWH(
            42 + i * slot,
            base - bh,
            slot * 0.52,
            bh,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(r, const Radius.circular(3)),
            Paint()
              ..color = i.isEven
                  ? primaryColor.withValues(alpha: 0.80)
                  : accentColor.withValues(alpha: 0.86),
          );
        }
        break;

      case 'three_phase_circuit':
        final bool isDelta = params['connection'] == 'delta';
        final Paint wirePaint = Paint()
          ..color = primaryColor
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke;
        final Paint leadPaint = Paint()
          ..color = axisColor
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke;
        final double mCx = size.width * 0.5;
        if (isDelta) {
          final Offset top = Offset(mCx, 28);
          final Offset left = Offset(mCx - 56, size.height - 26);
          final Offset right = Offset(mCx + 56, size.height - 26);
          canvas.drawPath(
            Path()
              ..moveTo(top.dx, top.dy)
              ..lineTo(left.dx, left.dy)
              ..lineTo(right.dx, right.dy)
              ..close(),
            wirePaint,
          );
          canvas.drawLine(Offset(mCx, 10), top, leadPaint);
          canvas.drawLine(Offset(left.dx - 26, left.dy), left, leadPaint);
          canvas.drawLine(right, Offset(right.dx + 26, right.dy), leadPaint);
        } else {
          final Offset center = Offset(mCx, size.height * 0.56);
          canvas.drawLine(center, Offset(mCx, 24), wirePaint);
          canvas.drawLine(center, Offset(mCx - 56, size.height - 24), wirePaint);
          canvas.drawLine(center, Offset(mCx + 56, size.height - 24), wirePaint);
          _drawDashedLine(
            canvas,
            center,
            Offset(mCx + 76, center.dy),
            leadPaint,
          );
          canvas.drawCircle(center, 4, Paint()..color = accentColor);
        }
        break;
      case 'ph_scale_bar':
        const double barL = 20;
        final double barW = size.width - 40;
        final double barY = size.height * 0.48;
        const double barH = 18;
        final double acidW = barW * (5.5 / 14.0);
        final double neutralW = barW * (2.0 / 14.0);
        final double baseW = barW - acidW - neutralW;
        canvas.drawRect(
          Rect.fromLTWH(barL, barY, acidW, barH),
          Paint()..color = const Color(0xFFFDE6C4),
        );
        canvas.drawRect(
          Rect.fromLTWH(barL + acidW, barY, neutralW, barH),
          Paint()..color = const Color(0xFFDCFCE7),
        );
        canvas.drawRect(
          Rect.fromLTWH(barL + acidW + neutralW, barY, baseW, barH),
          Paint()..color = const Color(0xFFDBEAFE),
        );
        final double phV = ((params['phValue'] as num?)?.toDouble() ?? 7.0)
            .clamp(0.0, 14.0);
        final double mX = barL + (phV / 14.0) * barW;
        canvas.drawLine(
          Offset(mX, barY - 14),
          Offset(mX, barY + barH + 10),
          Paint()
            ..color = errorColor
            ..strokeWidth = 2.6,
        );
        canvas.drawCircle(
          Offset(mX, barY - 14),
          4.5,
          Paint()..color = errorColor,
        );
        break;

      case 'shaded_region':
        final String sShape =
            (params['shape'] ?? 'dual_parabola_eye').toString();
        if (sShape == 'wall_semicircle_parabola') {
          final double wVal = (params['width'] as num?)?.toDouble() ?? 6.0;
          final double hVal = (params['height'] as num?)?.toDouble() ?? 3.0;
          final double bVal =
              (params['halfSpan'] as num?)?.toDouble() ?? (wVal / 4.0);
          final double hpVal = (params['parabolaHeight'] as num?)?.toDouble() ??
              (hVal * 0.67);
          final double rx = math.min(96.0, size.width * 0.34);
          final double cx = size.width * 0.5;
          final double yBot = size.height - 26;
          final double yTop = yBot - rx;
          final double x0 = cx - rx;
          final double x1 = cx + rx;
          final Path outerWall = Path()
            ..moveTo(x0, yBot)
            ..lineTo(x0, yTop)
            ..lineTo(x1, yTop)
            ..lineTo(x1, yBot)
            ..arcToPoint(
              Offset(x0, yBot),
              radius: Radius.circular(rx),
              clockwise: false,
            )
            ..close();
          canvas.drawPath(
            outerWall,
            Paint()
              ..color = primaryColor.withValues(alpha: 0.16)
              ..style = PaintingStyle.fill,
          );
          canvas.save();
          canvas.clipPath(outerWall);
          final Paint hatchPaint = Paint()
            ..color = primaryColor.withValues(alpha: 0.42)
            ..strokeWidth = 1.1;
          for (double hx = x0 - rx; hx < x1 + rx; hx += 8) {
            canvas.drawLine(Offset(hx, yBot), Offset(hx + rx, yTop), hatchPaint);
          }
          canvas.restore();
          canvas.drawPath(outerWall, axisPaint);

          final Path semi = Path()
            ..moveTo(x0, yBot)
            ..arcToPoint(
              Offset(x1, yBot),
              radius: Radius.circular(rx),
              clockwise: true,
            );
          canvas.drawPath(semi, axisPaint);

          final double halfW = (wVal * 0.5).abs() < 1e-6 ? 1.0 : wVal * 0.5;
          final double hDen = hVal.abs() < 1e-6 ? 1.0 : hVal;
          final double pxL = cx - (bVal / halfW) * rx;
          final double pxR = cx + (bVal / halfW) * rx;
          final double pCtrlY = yBot - 2 * (hpVal / hDen) * rx;
          final Path parabol = Path()
            ..moveTo(pxL, yBot)
            ..quadraticBezierTo(cx, pCtrlY, pxR, yBot)
            ..close();
          canvas.drawPath(
            parabol,
            Paint()
              ..color = accentColor.withValues(alpha: 0.25)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(parabol, accentPaint);
          canvas.drawLine(Offset(x0, yBot), Offset(x1, yBot), axisPaint);
          final Offset apexPt = Offset(cx, yBot - (hpVal / hDen) * rx);
          _drawDashedLine(canvas, Offset(cx, yBot), apexPt, accentPaint);
          canvas.drawCircle(apexPt, 3.0, Paint()..color = accentColor);
          break;
        }
        if (sShape == 'square_two_parabolas') {
          final double sz = math.min(100.0, size.height - 46);
          final double x0 = size.width * 0.5 - sz * 0.5;
          final double y0 = size.height - 26;
          final Rect sq = Rect.fromLTWH(x0, y0 - sz, sz, sz);
          canvas.drawRect(
            sq,
            Paint()
              ..color = const Color(0xFFF8FAFC)
              ..style = PaintingStyle.fill,
          );
          canvas.drawRect(sq, axisPaint);
          final Path leaf = Path();
          for (int i = 0; i <= 32; i++) {
            final double t = i / 32.0;
            final double px = x0 + t * sz;
            final double py = y0 - t * t * sz;
            if (i == 0) {
              leaf.moveTo(px, py);
            } else {
              leaf.lineTo(px, py);
            }
          }
          for (int i = 32; i >= 0; i--) {
            final double t = i / 32.0;
            leaf.lineTo(x0 + t * sz, y0 - math.sqrt(t) * sz);
          }
          leaf.close();
          canvas.drawPath(
            leaf,
            Paint()
              ..color = primaryColor.withValues(alpha: 0.28)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(leaf, curvePaint);
          _drawDashedLine(canvas, Offset(x0, y0), Offset(x0 + sz, y0 - sz), dashedGrid);
          canvas.drawCircle(Offset(x0, y0), 3.0, Paint()..color = axisColor);
          canvas.drawCircle(Offset(x0 + sz, y0 - sz), 3.0, Paint()..color = primaryColor);
          break;
        }
        if (sShape == 'two_cubic_ratio') {
          final List<dynamic> rootsRaw =
              (params['roots'] as List<dynamic>?) ?? const <dynamic>[-4, -1, 4];
          final double r1 =
              rootsRaw.isNotEmpty ? (rootsRaw[0] as num).toDouble() : -4.0;
          final double r2 =
              rootsRaw.length > 1 ? (rootsRaw[1] as num).toDouble() : -1.0;
          final double r3 =
              rootsRaw.length > 2 ? (rootsRaw[2] as num).toDouble() : 4.0;
          final double xMin = r1 - 0.6;
          final double xMax = r3 + 0.6;
          final double span = (xMax - xMin).abs() < 1e-6 ? 1.0 : (xMax - xMin);
          final double yMid = size.height * 0.50;
          double mapX(double xv) => 22 + ((xv - xMin) / span) * (size.width - 44);
          double evalH(double xv) => (xv - r1) * (xv - r2) * (xv - r3);
          double maxAbs = 1.0;
          for (int i = 0; i <= 80; i++) {
            final double v = evalH(xMin + span * (i / 80.0)).abs();
            if (v > maxAbs) maxAbs = v;
          }
          double mapY(double yv) => yMid - (yv / maxAbs) * (size.height * 0.31);
          Path buildSeg(double a, double b, bool closeToAxis) {
            final Path p = Path();
            if (closeToAxis) p.moveTo(mapX(a), yMid);
            for (int i = 0; i <= 32; i++) {
              final double xv = a + (b - a) * (i / 32.0);
              final double px = mapX(xv);
              final double py = mapY(evalH(xv));
              if (!closeToAxis && i == 0) {
                p.moveTo(px, py);
              } else {
                p.lineTo(px, py);
              }
            }
            if (closeToAxis) {
              p.lineTo(mapX(b), yMid);
              p.close();
            }
            return p;
          }
          canvas.drawLine(Offset(18, yMid), Offset(size.width - 18, yMid), axisPaint);
          _drawDashedLine(canvas, Offset(mapX(0), 12), Offset(mapX(0), size.height - 24), dashedGrid);
          final Path s1 = buildSeg(r1, r2, true);
          final Path s2 = buildSeg(r2, r3, true);
          canvas.drawPath(
            s1,
            Paint()
              ..color = primaryColor.withValues(alpha: 0.28)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(s1, curvePaint);
          canvas.drawPath(
            s2,
            Paint()
              ..color = accentColor.withValues(alpha: 0.26)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(s2, accentPaint);
          canvas.drawPath(buildSeg(xMin, xMax, false), axisPaint);
          for (final double rv in <double>[r1, r2, r3]) {
            canvas.drawCircle(Offset(mapX(rv), yMid), 3.2, Paint()..color = errorColor);
          }
          break;
        }
        // Default: dual_parabola_eye
        final double topY = (params['topY'] as num?)?.toDouble() ?? 2.0;
        final double botY = (params['bottomY'] as num?)?.toDouble() ?? -1.0;
        final double eyeYZero = size.height * 0.54;
        final double scaleY =
            (size.height * 0.26) / math.max(math.max(topY.abs(), botY.abs()), 1.0);
        final double cxEye = size.width * 0.5;
        final double xL = size.width * 0.16;
        final double xR = size.width * 0.84;
        final Path eye = Path()
          ..moveTo(xL, eyeYZero)
          ..quadraticBezierTo(cxEye, eyeYZero - 2 * topY * scaleY, xR, eyeYZero)
          ..quadraticBezierTo(cxEye, eyeYZero - 2 * botY * scaleY, xL, eyeYZero)
          ..close();
        canvas.drawLine(Offset(18, eyeYZero), Offset(size.width - 18, eyeYZero), axisPaint);
        canvas.drawLine(Offset(cxEye, 16), Offset(cxEye, size.height - 16), axisPaint);
        canvas.drawPath(
          eye,
          Paint()
            ..color = primaryColor.withValues(alpha: 0.25)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(eye, curvePaint);
        canvas.drawCircle(Offset(xL, eyeYZero), 3.0, Paint()..color = errorColor);
        canvas.drawCircle(Offset(xR, eyeYZero), 3.0, Paint()..color = errorColor);
        break;

      case 'solid_cross_section':
        final String scShape =
            (params['shape'] ?? 'paraboloid_cup').toString();
        final double cxSc = size.width * 0.5;
        if (scShape == 'equilateral_cross_section') {
          final double baseY = size.height * 0.68;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(cxSc, baseY),
              width: math.min(180.0, size.width * 0.62),
              height: 54,
            ),
            Paint()
              ..color = primaryColor.withValues(alpha: 0.12)
              ..style = PaintingStyle.fill,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(cxSc, baseY),
              width: math.min(180.0, size.width * 0.62),
              height: 54,
            ),
            curvePaint,
          );
          _drawDashedLine(
            canvas,
            Offset(cxSc - math.min(90.0, size.width * 0.31), baseY),
            Offset(cxSc + math.min(90.0, size.width * 0.31), baseY),
            dashedGrid,
          );
          final Path tri = Path()
            ..moveTo(cxSc - 42, baseY + 18)
            ..lineTo(cxSc + 42, baseY - 18)
            ..lineTo(cxSc, 22)
            ..close();
          canvas.drawPath(
            tri,
            Paint()
              ..color = accentColor.withValues(alpha: 0.25)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(tri, accentPaint);
          _drawDashedLine(canvas, Offset(cxSc, 22), Offset(cxSc, baseY), accentPaint);
          canvas.drawCircle(Offset(cxSc, baseY), 3.0, Paint()..color = axisColor);
          break;
        }
        final double fillFrac =
            ((params['fillFraction'] as num?)?.toDouble() ?? 0.25)
                .clamp(0.1, 0.9);
        final double hFrac = math.sqrt(fillFrac);
        const double cupTop = 28;
        final double cupBot = size.height - 18;
        const double rxCup = 54;
        final double yWater = cupBot - (cupBot - cupTop) * hFrac;
        final double rWater = rxCup * hFrac;
        final Path cup = Path()
          ..moveTo(cxSc - rxCup, cupTop)
          ..quadraticBezierTo(
            cxSc,
            cupBot + (cupBot - cupTop) * 0.98,
            cxSc + rxCup,
            cupTop,
          );
        canvas.drawPath(
          cup,
          Paint()
            ..color = const Color(0xFFF8FAFC)
            ..style = PaintingStyle.fill,
        );
        final Path water = Path()
          ..moveTo(cxSc - rWater, yWater)
          ..quadraticBezierTo(
            cxSc,
            cupBot + (cupBot - yWater) * 0.98,
            cxSc + rWater,
            yWater,
          )
          ..close();
        canvas.drawPath(
          water,
          Paint()
            ..color = primaryColor.withValues(alpha: 0.28)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(water, curvePaint);
        canvas.drawPath(cup, axisPaint);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cxSc, cupTop), width: rxCup * 2, height: 18),
          axisPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cxSc, yWater), width: rWater * 2, height: 10),
          Paint()
            ..color = primaryColor.withValues(alpha: 0.20)
            ..style = PaintingStyle.fill,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cxSc, yWater), width: rWater * 2, height: 10),
          curvePaint,
        );
        final double brX = cxSc + rxCup + 16;
        canvas.drawLine(Offset(brX, cupTop), Offset(brX, cupBot), dashedGrid);
        canvas.drawLine(Offset(brX - 5, cupTop), Offset(brX + 5, cupTop), dashedGrid);
        canvas.drawLine(Offset(brX - 5, cupBot), Offset(brX + 5, cupBot), dashedGrid);
        break;

      case 'pv_diagram':
        final String proc = (params['process'] ?? 'isothermal').toString();
        final String pUnit = (params['pUnit'] ?? 'atm').toString();
        final String vUnit = (params['vUnit'] ?? 'L').toString();
        final double? p1 = (params['p1'] as num?)?.toDouble();
        final double? p2 = (params['p2'] as num?)?.toDouble();
        final double? v1 = (params['v1'] as num?)?.toDouble();
        final double? v2 = (params['v2'] as num?)?.toDouble();
        final bool askP2 = params['askP2'] == true;
        final bool askV2 = params['askV2'] == true;
        final double ox = 56, oy = size.height - 22, rx = size.width - 20, ty = 18;
        _drawArrow(canvas, Offset(ox, oy), Offset(rx, oy), axisPaint);
        _drawArrow(canvas, Offset(ox, oy), Offset(ox, ty), axisPaint);
        Offset pt1 = Offset(ox + (rx - ox) * 0.28, oy - (oy - ty) * 0.62);
        Offset pt2 = Offset(ox + (rx - ox) * 0.74, oy - (oy - ty) * 0.28);
        if (proc == 'isochoric') {
          pt1 = Offset(ox + (rx - ox) * 0.48, oy - (oy - ty) * 0.30);
          pt2 = Offset(pt1.dx, oy - (oy - ty) * 0.76);
          canvas.drawLine(pt1, pt2, curvePaint);
        } else if (proc == 'isobaric') {
          pt1 = Offset(ox + (rx - ox) * 0.24, oy - (oy - ty) * 0.56);
          pt2 = Offset(ox + (rx - ox) * 0.76, pt1.dy);
          canvas.drawLine(pt1, pt2, curvePaint);
        } else {
          if (v1 != null && v2 != null && v2 < v1) {
            pt1 = Offset(ox + (rx - ox) * 0.74, oy - (oy - ty) * 0.26);
            pt2 = Offset(ox + (rx - ox) * 0.28, oy - (oy - ty) * 0.70);
          }
          final Path hyp = Path();
          final double u1 = math.max(18.0, pt1.dx - ox);
          final double h1 = oy - pt1.dy;
          for (int i = 0; i <= 24; i++) {
            final double lx = pt1.dx + (pt2.dx - pt1.dx) * (i / 24.0);
            final double u = math.max(18.0, lx - ox);
            final double ly = oy - (h1 * (u1 / u)).clamp(12.0, oy - ty - 6.0);
            if (i == 0) {
              hyp.moveTo(lx, ly);
            } else {
              hyp.lineTo(lx, ly);
            }
          }
          canvas.drawPath(hyp, curvePaint);
        }
        _drawDashedLine(canvas, Offset(ox, pt1.dy), pt1, dashedGrid);
        _drawDashedLine(canvas, Offset(pt1.dx, oy), pt1, dashedGrid);
        _drawDashedLine(canvas, Offset(ox, pt2.dy), pt2, dashedGrid);
        _drawDashedLine(canvas, Offset(pt2.dx, oy), pt2, dashedGrid);
        canvas.drawCircle(pt1, 4.2, Paint()..color = primaryColor);
        canvas.drawCircle(pt2, 4.2, Paint()..color = errPaint.color);
        void tp(String txt, Offset pos, Color col, {double fs = 10.5}) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: txt, style: TextStyle(color: col, fontSize: fs, fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, pos);
        }
        tp('p ($pUnit)', Offset(ox + 6, ty - 2), axisColor);
        tp('V ($vUnit)', Offset(rx - 34, oy + 4), axisColor);
        tp(p1 != null ? QuestionDiagramCard._fmtVn(p1) : 'p₁', Offset(ox - 34, pt1.dy - 6), axisColor);
        if (proc != 'isobaric') {
          tp(askP2 || p2 == null ? 'p₂=?' : QuestionDiagramCard._fmtVn(p2), Offset(ox - 42, pt2.dy - 6), askP2 ? errPaint.color : axisColor);
        }
        tp(v1 != null ? QuestionDiagramCard._fmtVn(v1) : 'V₁', Offset(pt1.dx - 8, oy + 4), axisColor);
        if (proc != 'isochoric') {
          tp(askV2 || v2 == null ? 'V₂=?' : QuestionDiagramCard._fmtVn(v2), Offset(pt2.dx - 12, oy + 4), askV2 ? errPaint.color : axisColor);
        }
        tp('(1)', pt1 + const Offset(6, -14), primaryColor);
        tp('(2)', pt2 + const Offset(6, -14), errPaint.color);
        break;

      case 'heating_curve':
        final double? tStart = (params['tStart'] as num?)?.toDouble();
        final double? tEnd = (params['tEnd'] as num?)?.toDouble();
        if (tStart == null || tEnd == null) break;
        final bool hasBoil = params['hasBoiling'] == true;
        final double? mKg = (params['mKg'] as num?)?.toDouble();
        final String phaseLbl = (params['phaseLabel'] ?? (hasBoil ? 'Hóa hơi (Lm)' : '')).toString();
        final double ox = 52, oy = size.height - 22, rx = size.width - 18, ty = 18;
        _drawArrow(canvas, Offset(ox, oy), Offset(rx, oy), axisPaint);
        _drawArrow(canvas, Offset(ox, oy), Offset(ox, ty), axisPaint);
        final double yL = oy - (oy - ty) * 0.24, yH = oy - (oy - ty) * 0.72;
        final double x0 = ox + 12, x1 = ox + (rx - ox) * (hasBoil ? 0.48 : 0.78), x2 = ox + (rx - ox) * 0.88;
        canvas.drawLine(Offset(x0, yL), Offset(x1, yH), curvePaint);
        _drawDashedLine(canvas, Offset(ox, yL), Offset(x0, yL), dashedGrid);
        _drawDashedLine(canvas, Offset(ox, yH), Offset(x1, yH), dashedGrid);
        canvas.drawCircle(Offset(x0, yL), 3.8, Paint()..color = primaryColor);
        canvas.drawCircle(Offset(x1, yH), 3.8, Paint()..color = errPaint.color);
        if (hasBoil) {
          canvas.drawLine(Offset(x1, yH), Offset(x2, yH), Paint()..color = errPaint.color..strokeWidth = 2.6);
          _drawDashedLine(canvas, Offset(x1, yH), Offset(x1, oy), dashedGrid);
          _drawDashedLine(canvas, Offset(x2, yH), Offset(x2, oy), dashedGrid);
          canvas.drawCircle(Offset(x2, yH), 3.8, Paint()..color = errPaint.color);
        }
        void tpH(String txt, Offset pos, Color col, {double fs = 10.2}) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: txt, style: TextStyle(color: col, fontSize: fs, fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, pos);
        }
        tpH('T (°C)', Offset(ox + 6, ty - 2), axisColor);
        tpH('Q (t)', Offset(rx - 28, oy + 4), axisColor);
        tpH('${QuestionDiagramCard._fmtVn(tStart)}°C', Offset(4, yL - 6), axisColor);
        tpH('${QuestionDiagramCard._fmtVn(tEnd)}°C', Offset(4, yH - 6), errPaint.color);
        tpH('Q₁=mcΔT', Offset((x0 + x1) * 0.5 - 24, (yL + yH) * 0.5 - 16), primaryColor);
        if (hasBoil && phaseLbl.isNotEmpty) {
          tpH('Q₂·$phaseLbl', Offset((x1 + x2) * 0.5 - 38, yH - 16), errPaint.color, fs: 9.8);
        }
        if (mKg != null) {
          tpH('m=${QuestionDiagramCard._fmtVn(mKg)}kg', Offset(hasBoil ? x1 + 4 : ox + 100, oy - 16), axisColor, fs: 9.5);
        }
        break;

      case 'magnetic_loop':
        final double? bVal = (params['bVal'] as num?)?.toDouble();
        final double? sVal = (params['sVal'] as num?)?.toDouble();
        final String sUnit = (params['sUnit'] ?? 'm²').toString();
        final double? alphaRaw = (params['alphaDeg'] as num?)?.toDouble();
        final double? givenDeg = (params['givenDeg'] as num?)?.toDouble();
        final double drawAlpha = alphaRaw ?? 55.0;
        final bool refPlane = (params['angleRef'] ?? 'normal').toString() == 'plane';
        final double cx = size.width * 0.38, cy = size.height * 0.56;
        final Paint bPaint = Paint()..color = const Color(0xFF1D72B8)..strokeWidth = 1.3;
        for (int r = -2; r <= 2; r++) {
          _drawArrow(canvas, Offset(cx - 86, cy + r * 14.0), Offset(cx + 88, cy + r * 14.0), bPaint);
        }
        final double planeRad = (90.0 - drawAlpha) * math.pi / 180.0;
        final Offset dirP = Offset(math.cos(planeRad), -math.sin(planeRad)) * 38.0;
        const Offset perp = Offset(11.0, 9.0);
        final Path loop = Path()
          ..moveTo(cx - dirP.dx - perp.dx, cy - dirP.dy - perp.dy)
          ..lineTo(cx + dirP.dx - perp.dx, cy + dirP.dy - perp.dy)
          ..lineTo(cx + dirP.dx + perp.dx, cy + dirP.dy + perp.dy)
          ..lineTo(cx - dirP.dx + perp.dx, cy - dirP.dy + perp.dy)
          ..close();
        canvas.drawPath(loop, Paint()..color = const Color(0xFFF2AE38).withValues(alpha: 0.22));
        canvas.drawPath(loop, Paint()..color = const Color(0xFFB46910)..style = PaintingStyle.stroke..strokeWidth = 2.3);
        final double normRad = -drawAlpha * math.pi / 180.0;
        final Offset nEnd = Offset(cx + math.cos(normRad) * 52, cy + math.sin(normRad) * 52);
        _drawDashedLine(canvas, Offset(cx, cy), nEnd, errPaint);
        canvas.drawCircle(nEnd, 2.8, Paint()..color = errPaint.color);
        if (alphaRaw != null) {
          canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: 22), normRad, alphaRaw * math.pi / 180.0, false, Paint()..color = errPaint.color..style = PaintingStyle.stroke..strokeWidth = 1.4);
        }
        void tpM(String txt, Offset pos, Color col, {double fs = 10.2}) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: txt, style: TextStyle(color: col, fontSize: fs, fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, pos);
        }
        tpM('B⃗', Offset(cx + 91, cy - 12), const Color(0xFF1D72B8));
        tpM('n⃗', nEnd + const Offset(4, -6), errPaint.color);
        if (alphaRaw != null) {
          tpM('α=${QuestionDiagramCard._fmtVn(alphaRaw)}°', Offset(cx + 25, cy - 16), errPaint.color, fs: 9.8);
        }
        final double ix = size.width * 0.72;
        if (bVal != null) tpM('B=${QuestionDiagramCard._fmtVn(bVal)} T', Offset(ix, 28), const Color(0xFF1D72B8));
        if (sVal != null) tpM('S=${QuestionDiagramCard._fmtVn(sVal)} $sUnit', Offset(ix, 46), axisColor);
        if (refPlane && givenDeg != null && alphaRaw != null) {
          tpM('β(mp)=${QuestionDiagramCard._fmtVn(givenDeg)}°', Offset(ix, 64), axisColor, fs: 9.8);
          tpM('α=90°−β=${QuestionDiagramCard._fmtVn(alphaRaw)}°', Offset(ix, 82), errPaint.color, fs: 9.8);
        }
        break;

      case 'electrochem_cell':
        final String mL = (params['anodeMetal'] ?? 'Zn').toString();
        final double pL = (params['anodePot'] as num?)?.toDouble() ?? -0.76;
        final String mR = (params['cathodeMetal'] ?? 'Cu').toString();
        final double pR = (params['cathodePot'] as num?)?.toDouble() ?? 0.34;
        final bool hideEmf = params['hideEmf'] != false;
        final bool hidePol = params['hidePolarity'] == true;
        final double cx = size.width * 0.50;
        const double bTop = 48.0, bW = 66.0;
        final double bH = size.height - 72.0;
        final double lx = cx - 96.0, rx = cx + 30.0;
        canvas.drawRect(Rect.fromLTWH(lx, bTop + 16, bW, bH - 16), Paint()..color = const Color(0xFF2E9EAD).withValues(alpha: 0.16));
        canvas.drawRect(Rect.fromLTWH(rx, bTop + 16, bW, bH - 16), Paint()..color = const Color(0xFF2470D8).withValues(alpha: 0.18));
        canvas.drawRect(Rect.fromLTWH(lx, bTop, bW, bH), axisPaint);
        canvas.drawRect(Rect.fromLTWH(rx, bTop, bW, bH), axisPaint);
        canvas.drawRect(Rect.fromLTWH(lx + 14, bTop - 12, 11, bH - 2), Paint()..color = const Color(0xFF8D99A6));
        canvas.drawRect(Rect.fromLTWH(rx + 41, bTop - 12, 11, bH - 2), Paint()..color = const Color(0xFFCC763D));
        final Path sb = Path()
          ..moveTo(lx + bW - 10, bTop + 34)
          ..lineTo(lx + bW - 10, bTop - 6)
          ..lineTo(rx + 10, bTop - 6)
          ..lineTo(rx + 10, bTop + 34);
        canvas.drawPath(sb, Paint()..color = const Color(0xFFE0CC8F)..style = PaintingStyle.stroke..strokeWidth = 7.0);
        canvas.drawPath(sb, axisPaint);
        canvas.drawLine(Offset(lx + 19.5, bTop - 12), Offset(lx + 19.5, 22), axisPaint);
        canvas.drawLine(Offset(lx + 19.5, 22), Offset(cx - 12, 22), axisPaint);
        canvas.drawLine(Offset(cx + 12, 22), Offset(rx + 46.5, 22), axisPaint);
        canvas.drawLine(Offset(rx + 46.5, 22), Offset(rx + 46.5, bTop - 12), axisPaint);
        canvas.drawCircle(Offset(cx, 22), 12, Paint()..color = const Color(0xFFFAF6EE));
        canvas.drawCircle(Offset(cx, 22), 12, curvePaint);
        void tpE(String txt, Offset pos, Color col, {double fs = 9.8}) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: txt, style: TextStyle(color: col, fontSize: fs, fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, pos);
        }
        tpE('V', Offset(cx - 3.8, 16), primaryColor, fs: 11.2);
        tpE(hideEmf ? 'E°pin=?' : '${(pR - pL).toStringAsFixed(2).replaceAll('.', ',')}V', Offset(rx + 56, 16), errPaint.color);
        tpE('${hidePol ? mL : '$mL (−)'} · ${pL.toStringAsFixed(2).replaceAll('.', ',')}V', Offset(lx - 8, size.height - 16), axisColor);
        tpE('${hidePol ? mR : '$mR (+)'} · ${pR.toStringAsFixed(2).replaceAll('.', ',')}V', Offset(rx - 4, size.height - 16), axisColor);
        break;

      case 'function_graph':
        final double cx = size.width * 0.48;
        final double cy = size.height * 0.54;
        final String gType = (params['graphType'] ?? params['family'] ?? '').toString();
        _drawArrow(canvas, Offset(18, cy), Offset(size.width - 18, cy), axisPaint);
        _drawArrow(canvas, Offset(cx, size.height - 10), Offset(cx, 12), axisPaint);
        if (gType == 'rational') {
          if (params['a'] == null || params['b'] == null || params['c'] == null || params['d'] == null) break;
          final double a = (params['a'] as num).toDouble();
          final double b = (params['b'] as num).toDouble();
          final double c = (params['c'] as num).toDouble();
          final double d = (params['d'] as num).toDouble();
          if (c.abs() < 1e-6 || (a * d - b * c).abs() < 1e-6) break;
          final double xAsym = (params['xAsym'] as num?)?.toDouble() ?? (-d / c);
          final double yAsym = (params['yAsym'] as num?)?.toDouble() ?? (a / c);
          final double sxAsym = (cx + xAsym * 10).clamp(32.0, size.width - 32.0);
          final double syAsym = (cy - yAsym * 8).clamp(24.0, size.height - 24.0);
          _drawDashedLine(canvas, Offset(sxAsym, 12), Offset(sxAsym, size.height - 10), errPaint);
          _drawDashedLine(canvas, Offset(18, syAsym), Offset(size.width - 18, syAsym), accentPaint);

          for (final List<double> range in <List<double>>[
            <double>[xAsym - 6.0, xAsym - 0.25],
            <double>[xAsym + 0.25, xAsym + 6.0],
          ]) {
            final Path branch = Path();
            bool started = false;
            for (int i = 0; i <= 40; i++) {
              final double x = range[0] + (range[1] - range[0]) * (i / 40.0);
              final double y = (a * x + b) / (c * x + d);
              final double px = sxAsym + (x - xAsym) * 16;
              final double py = syAsym - (y - yAsym) * 16;
              if (px < 18 || px > size.width - 18 || py < 12 || py > size.height - 12) {
                continue;
              }
              if (!started) {
                branch.moveTo(px, py);
                started = true;
              } else {
                branch.lineTo(px, py);
              }
            }
            if (started) canvas.drawPath(branch, curvePaint);
          }
        } else if (gType == 'exponential') {
          final double base = (params['base'] as num?)?.toDouble() ?? 2.0;
          if (base <= 0 || (base - 1.0).abs() < 1e-6) break;
          final Path p = Path();
          bool started = false;
          for (int i = -36; i <= 36; i++) {
            final double x = i * 0.12;
            final double y = math.pow(base, x).toDouble();
            final double px = cx + x * 24;
            final double py = cy + 16 - y * 20;
            if (px < 18 || px > size.width - 18 || py < 12 || py > size.height - 12) continue;
            if (!started) { p.moveTo(px, py); started = true; } else { p.lineTo(px, py); }
          }
          if (started) canvas.drawPath(p, curvePaint);
        } else if (gType == 'logarithmic') {
          final double base = (params['base'] as num?)?.toDouble() ?? math.e;
          if (base <= 0 || (base - 1.0).abs() < 1e-6) break;
          final Path p = Path();
          bool started = false;
          for (int i = 1; i <= 60; i++) {
            final double x = i * 0.1;
            final double y = math.log(x) / math.log(base);
            final double px = cx + x * 22;
            final double py = cy - y * 20;
            if (px < 18 || px > size.width - 18 || py < 12 || py > size.height - 12) continue;
            if (!started) { p.moveTo(px, py); started = true; } else { p.lineTo(px, py); }
          }
          if (started) canvas.drawPath(p, curvePaint);
        } else if (gType == 'trig') {
          final String fn = (params['trigFn'] ?? 'sin').toString().toLowerCase();
          final Path p = Path();
          bool started = false;
          for (int i = -48; i <= 48; i++) {
            final double x = i * 0.12;
            final double y = fn == 'cos' ? math.cos(x) : math.sin(x);
            final double px = cx + x * 20;
            final double py = cy - y * 34;
            if (px < 18 || px > size.width - 18 || py < 12 || py > size.height - 12) continue;
            if (!started) { p.moveTo(px, py); started = true; } else { p.lineTo(px, py); }
          }
          if (started) canvas.drawPath(p, curvePaint);
        } else {
          final List<dynamic>? coeffs = params['coeffs'] as List<dynamic>?;
          if (coeffs == null || coeffs.length < 4) break;
          final double c3 = (coeffs[0] as num).toDouble();
          final double c2 = (coeffs[1] as num).toDouble();
          final double c1 = (coeffs[2] as num).toDouble();
          final double c0 = (coeffs[3] as num).toDouble();
          final double vx = (params['vertexX'] as num?)?.toDouble() ?? 0.0;
          final double vy = (params['vertexY'] as num?)?.toDouble() ?? 0.0;
          final Path poly = Path();
          bool started = false;
          for (int i = -40; i <= 40; i++) {
            final double x = vx + i * 0.12;
            final double y = c3 * x * x * x + c2 * x * x + c1 * x + c0;
            final double px = cx + (x - vx) * 24;
            final double py = cy - (y - vy) * 14;
            if (px < 18 || px > size.width - 18 || py < 10 || py > size.height - 10) continue;
            if (!started) {
              poly.moveTo(px, py);
              started = true;
            } else {
              poly.lineTo(px, py);
            }
          }
          if (started) canvas.drawPath(poly, curvePaint);
        }
        break;
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _QuestionDiagramPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.params != params ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.axisColor != axisColor;
  }
}
