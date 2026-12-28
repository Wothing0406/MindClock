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
    this.params = const <String, dynamic>{},
  });

  final String kind;
  final String? titleVi;
  final String? promptContext;
  final Map<String, dynamic> params;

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
      case 'wave_circuit':
        return r'Đồ thị li độ $x(t)$ theo thời gian';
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
    final String subj = (subjectCode ?? '').trim().toUpperCase();
    final bool isPhysicsAllowed = subj.isEmpty || subj == 'VAT_LY';
    final bool isChemAllowed = subj.isEmpty || subj == 'HOA_HOC';

    if (isPhysicsAllowed &&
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
      if (pMs.isNotEmpty || vMs.isNotEmpty || tCMs.isNotEmpty || tKMs.isNotEmpty) {
        double pVal(String s) => double.tryParse(s.replaceAll(',', '.')) ?? 1.0;
        final double p1 = pMs.isNotEmpty ? pVal(pMs[0].group(1)!) : 1.0;
        final double? p2 = pMs.length >= 2 ? pVal(pMs[1].group(1)!) : null;
        final double v1 = vMs.isNotEmpty ? pVal(vMs[0].group(1)!) : 4.0;
        final double? v2 = vMs.length >= 2 ? pVal(vMs[1].group(1)!) : null;
        final double t1K = tCMs.isNotEmpty ? pVal(tCMs[0].group(1)!) + 273 : (tKMs.isNotEmpty ? pVal(tKMs[0].group(1)!) : 300);
        final double? t2K = tCMs.length >= 2
            ? pVal(tCMs[1].group(1)!) + 273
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

    if (isPhysicsAllowed &&
        (low.contains('nhiệt dung riêng') ||
            low.contains('nhiệt nóng chảy') ||
            low.contains('nhiệt hóa hơi') ||
            ((low.contains('đun nóng') ||
                    low.contains('hóa hơi') ||
                    low.contains('nóng chảy')) &&
                RegExp(r'°\s*C', caseSensitive: false).hasMatch(raw)))) {
      final List<double> tMs = RegExp(r'(-?\d+(?:[.,]\d+)?)\s*°\s*C')
          .allMatches(raw)
          .map((RegExpMatch m) => double.tryParse(m.group(1)!.replaceAll(',', '.')) ?? 20.0)
          .toList();
      final List<RegExpMatch> mMs = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kg|g|gam)\b', caseSensitive: false).allMatches(raw).toList();
      if (tMs.length >= 2 ||
          (tMs.isNotEmpty &&
              (low.contains('nhiệt dung riêng') ||
                  low.contains('nhiệt hóa hơi') ||
                  low.contains('nhiệt nóng chảy')))) {
        final double tStart = tMs.isNotEmpty ? tMs[0] : 20.0;
        final bool hasBoil = low.contains('hóa hơi') || low.contains('sôi') || (tMs.length >= 2 && tMs[1] >= 100);
        final double tEnd = tMs.length >= 2 ? tMs[1] : (hasBoil ? 100.0 : math.min(100.0, tStart + 50));
        double mKg = 1.0;
        if (mMs.isNotEmpty) {
          final double mv = double.tryParse(mMs[0].group(1)!.replaceAll(',', '.')) ?? 1.0;
          mKg = mMs[0].group(2)!.toLowerCase().startsWith('g') ? mv / 1000.0 : mv;
        }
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

    if (isPhysicsAllowed && low.contains('từ thông') && low.contains('khung')) {
      final RegExpMatch? bM = RegExp(r'\bB\s*=\s*(\d+(?:[.,]\d+)?)\s*T\b', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? sM = RegExp(r'\bS\s*=\s*(\d+(?:[.,]\d+)?)\s*(m²|m2|cm²|cm2)', caseSensitive: false).firstMatch(raw);
      final RegExpMatch? aM = RegExp(r'(\d+(?:[.,]\d+)?)\s*°').firstMatch(raw);
      if (bM != null || sM != null || aM != null) {
        final double bVal = bM != null ? (double.tryParse(bM.group(1)!.replaceAll(',', '.')) ?? 0.5) : 0.5;
        final double sVal = sM != null ? (double.tryParse(sM.group(1)!.replaceAll(',', '.')) ?? 0.04) : 0.04;
        final double givenDeg = aM != null ? (double.tryParse(aM.group(1)!.replaceAll(',', '.')) ?? 60.0) : 60.0;
        final bool refPlane = low.contains('mặt phẳng');
        final double alphaDeg = (refPlane ? 90.0 - givenDeg : givenDeg).clamp(0.0, 90.0);
        return (
          kind: 'magnetic_loop',
          titleVi: 'Khung dây trong từ trường đều B = ${_fmtVn(bVal)} T',
          params: <String, dynamic>{
            'bVal': bVal, 'sVal': sVal, 'sUnit': sM?.group(2) ?? 'm²',
            'givenDeg': givenDeg, 'alphaDeg': alphaDeg, 'angleRef': refPlane ? 'plane' : 'normal',
          },
        );
      }
    }

    if (isChemAllowed && (low.contains('pin điện') || low.contains('suất điện động') || low.contains('điện cực chuẩn'))) {
      final List<RegExpMatch> pairs = RegExp(
        r'E°?\s*\(\s*([A-Z][a-z]?)[^)]*\)\s*=\s*([+\-−]?\d+(?:[.,]\d+)?)\s*V',
      ).allMatches(raw).toList();
      if (pairs.length >= 2) {
        final String m1 = pairs[0].group(1)!;
        final double v1 = double.tryParse(pairs[0].group(2)!.replaceAll('−', '-').replaceAll(',', '.')) ?? 0.0;
        final String m2 = pairs[1].group(1)!;
        final double v2 = double.tryParse(pairs[1].group(2)!.replaceAll('−', '-').replaceAll(',', '.')) ?? 0.0;
        final bool firstLower = v1 <= v2;
        final String anodeMetal = firstLower ? m1 : m2;
        final double anodePot = firstLower ? v1 : v2;
        final String cathodeMetal = firstLower ? m2 : m1;
        final double cathodePot = firstLower ? v2 : v1;
        final bool hideEmf = low.contains('bằng:') || low.contains('bao nhiêu v') || low.contains('tính suất điện động') || low.contains('e°_pin');
        return (
          kind: 'electrochem_cell',
          titleVi: 'Pin điện hóa $anodeMetal–$cathodeMetal',
          params: <String, dynamic>{
            'anodeMetal': anodeMetal, 'anodePot': anodePot,
            'cathodeMetal': cathodeMetal, 'cathodePot': cathodePot,
            'hideEmf': hideEmf, 'hidePolarity': low.contains('cực dương') || low.contains('cực âm'),
          },
        );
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
        final String perp = (params['perpTarget'] ?? 'A').toString();
        final bool isQuad = baseVerts.length >= 4;
        final bool centered = perp == 'O' || perp == 'H';
        final String altTex = _stripDollar(
          (params['altitudeTex'] ?? params['altitudeLabel'] ?? '').toString(),
        );
        final double sx = centered ? w * 0.48 : w * 0.28;
        return <Widget>[
          Positioned(left: sx - 5, top: 2, child: _texOverlay(apex, mc.primary)),
          if (!isQuad) ...<Widget>[
            Positioned(
              left: (centered ? w * 0.22 : w * 0.28) - 16,
              top: h * 0.68,
              child: _texOverlay(baseVerts[0], mc.ink),
            ),
            Positioned(
              left: w * 0.52,
              top: h - 20,
              child: _texOverlay(baseVerts[1], mc.ink),
            ),
            Positioned(
              left: w * 0.80,
              top: h * 0.68,
              child: _texOverlay(baseVerts[2], mc.ink),
            ),
          ] else ...<Widget>[
            Positioned(
              left: w * 0.28 - 14,
              top: h * 0.60,
              child: _texOverlay(baseVerts[0], mc.ink),
            ),
            Positioned(
              left: w * 0.14 - 12,
              top: h - 22,
              child: _texOverlay(baseVerts[1], mc.ink),
            ),
            Positioned(
              left: w * 0.66,
              top: h - 20,
              child: _texOverlay(baseVerts[2], mc.ink),
            ),
            Positioned(
              left: w * 0.80,
              top: h * 0.60,
              child: _texOverlay(baseVerts[3], mc.ink),
            ),
          ],
          if (centered)
            Positioned(
              left: w * 0.48 + 4,
              top: h * 0.73,
              child: _texOverlay(perp, mc.error, fontSize: 11.2),
            ),
          if (altTex.isNotEmpty)
            Positioned(
              left: 8,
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
        final String x1 = _stripDollar((params['x1Tex'] ?? params['x1'] ?? 'x_1').toString());
        final String x2 = _stripDollar((params['x2Tex'] ?? params['x2'] ?? 'x_2').toString());
        final String y1 = _stripDollar((params['y1Tex'] ?? params['y1'] ?? r'y_{\mathrm{CĐ}}').toString());
        final String y2 = _stripDollar((params['y2Tex'] ?? params['y2'] ?? r'y_{\mathrm{CT}}').toString());
        return <Widget>[
          Positioned(left: left + 16, top: top + 6, child: _texOverlay('x', mc.ink)),
          Positioned(left: left + 13, top: r1 + 6, child: _texOverlay("y'", mc.ink)),
          Positioned(left: left + 16, top: r2 + 22, child: _texOverlay('y', mc.ink)),
          Positioned(left: c1 + 6, top: top + 6, child: _texOverlay(r'-\infty', mc.ink, fontSize: 11)),
          Positioned(left: c1 + span * 0.34, top: top + 6, child: _texOverlay(x1, mc.ink)),
          Positioned(left: c1 + span * 0.67, top: top + 6, child: _texOverlay(x2, mc.ink)),
          Positioned(left: w - 42, top: top + 6, child: _texOverlay(r'+\infty', mc.ink, fontSize: 11)),
          Positioned(left: c1 + span * 0.16, top: r1 + 6, child: _texOverlay('+', mc.primary)),
          Positioned(left: c1 + span * 0.34, top: r1 + 6, child: _texOverlay('0', mc.ink)),
          Positioned(left: c1 + span * 0.50, top: r1 + 6, child: _texOverlay('-', mc.error)),
          Positioned(left: c1 + span * 0.67, top: r1 + 6, child: _texOverlay('0', mc.ink)),
          Positioned(left: c1 + span * 0.82, top: r1 + 6, child: _texOverlay('+', mc.primary)),
          Positioned(left: c1 + span * 0.31, top: r2 + 4, child: _texOverlay(y1, mc.primary, fontSize: 11.2)),
          Positioned(left: c1 + span * 0.65, top: h - 26, child: _texOverlay(y2, mc.error, fontSize: 11.2)),
        ];

      case 'harmonic_wave':
      case 'wave_circuit':
        final double cy = h * 0.52;
        final String posA = _stripDollar((params['posAmpTex'] ?? params['amplitudeLabel'] ?? '+A').toString());
        final String negA = _stripDollar((params['negAmpTex'] ?? params['negAmplitudeLabel'] ?? '-A').toString());
        final String fTex = _stripDollar((params['formulaTex'] ?? '').toString());
        return <Widget>[
          Positioned(left: 4, top: 18, child: _texOverlay(posA, mc.primary, fontSize: 11)),
          Positioned(left: 24, top: cy + 3, child: _texOverlay('O', mc.ink, fontSize: 11)),
          Positioned(left: 4, top: h - 30, child: _texOverlay(negA, mc.error, fontSize: 11)),
          Positioned(left: w - 22, top: cy + 3, child: _texOverlay('t', mc.ink, fontSize: 11.5)),
          if (fTex.isNotEmpty)
            Positioned(right: 10, top: 6, child: _texOverlay(fTex, mc.ink, fontSize: 11, pillBg: true)),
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
      default:
        final double cx = w * 0.48;
        final double cy = h * 0.54;
        final String gType = (params['graphType'] ?? '').toString();
        final double xAsym = (params['xAsym'] as num?)?.toDouble() ?? 1.0;
        final double yAsym = (params['yAsym'] as num?)?.toDouble() ?? 2.0;
        return <Widget>[
          Positioned(left: cx - 15, top: cy + 3, child: _texOverlay('O', mc.ink, fontSize: 11.5)),
          Positioned(left: w - 20, top: cy + 3, child: _texOverlay('x', mc.ink)),
          Positioned(left: cx + 6, top: 4, child: _texOverlay('y', mc.ink)),
          if (gType == 'rational') ...<Widget>[
            Positioned(
              left: (cx + xAsym * 10 + 4).clamp(8.0, w - 70),
              top: 10,
              child: _texOverlay(
                _stripDollar((params['xAsymTex'] ?? 'x = ${xAsym.toStringAsFixed(0)}').toString()),
                mc.error,
                fontSize: 11.2,
                pillBg: true,
              ),
            ),
            Positioned(
              left: 12,
              top: (cy - yAsym * 8 - 18).clamp(6.0, h - 26),
              child: _texOverlay(
                _stripDollar((params['yAsymTex'] ?? 'y = ${yAsym.toStringAsFixed(0)}').toString()),
                mc.sunrise,
                fontSize: 11.2,
                pillBg: true,
              ),
            ),
          ],
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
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
        final String perp = (params['perpTarget'] ?? 'A').toString();
        final bool isQuad = bv.length >= 4;
        final bool centered = perp == 'O' || perp == 'H';
        final Offset s = Offset(centered ? size.width * 0.48 : size.width * 0.28, 16);

        if (!isQuad) {
          final Offset a = Offset(
            centered ? size.width * 0.22 : size.width * 0.28,
            size.height * 0.72,
          );
          final Offset b = Offset(size.width * 0.52, size.height - 16);
          final Offset c = Offset(size.width * 0.80, size.height * 0.72);
          _drawDashedLine(canvas, a, c, dashedGrid);
          canvas.drawLine(s, a, curvePaint);
          canvas.drawLine(s, b, curvePaint);
          canvas.drawLine(s, c, curvePaint);
          canvas.drawLine(a, b, axisPaint);
          canvas.drawLine(b, c, axisPaint);
          final Offset foot = centered ? Offset(size.width * 0.48, size.height * 0.77) : a;
          if (centered) _drawDashedLine(canvas, s, foot, errPaint);
          final Path ra = Path()
            ..moveTo(foot.dx, foot.dy - 7)
            ..lineTo(foot.dx + 7, foot.dy - 7)
            ..lineTo(foot.dx + 7, foot.dy);
          canvas.drawPath(ra, errPaint);
        } else {
          final Offset a = Offset(size.width * 0.28, size.height * 0.65);
          final Offset b = Offset(size.width * 0.15, size.height - 16);
          final Offset c = Offset(size.width * 0.65, size.height - 16);
          final Offset d = Offset(size.width * 0.78, size.height * 0.65);
          _drawDashedLine(canvas, a, b, dashedGrid);
          _drawDashedLine(canvas, a, d, dashedGrid);
          _drawDashedLine(canvas, s, a, curvePaint);
          canvas.drawLine(s, b, curvePaint);
          canvas.drawLine(s, c, curvePaint);
          canvas.drawLine(s, d, curvePaint);
          canvas.drawLine(b, c, axisPaint);
          canvas.drawLine(c, d, axisPaint);
          if (centered) {
            _drawDashedLine(canvas, a, c, dashedGrid);
            _drawDashedLine(canvas, b, d, dashedGrid);
            final Offset foot = Offset(size.width * 0.48, size.height * 0.77);
            _drawDashedLine(canvas, s, foot, errPaint);
          } else {
            final Path ra = Path()
              ..moveTo(a.dx, a.dy - 7)
              ..lineTo(a.dx + 7, a.dy - 7)
              ..lineTo(a.dx + 7, a.dy);
            canvas.drawPath(ra, errPaint);
          }
        }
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
        _drawArrow(
          canvas,
          Offset(c1 + 18, box.bottom - 14),
          Offset(c1 + w * 0.30, r2 + 14),
          curvePaint,
        );
        _drawArrow(
          canvas,
          Offset(c1 + w * 0.38, r2 + 14),
          Offset(c1 + w * 0.63, box.bottom - 14),
          errPaint,
        );
        _drawArrow(
          canvas,
          Offset(c1 + w * 0.72, box.bottom - 14),
          Offset(box.right - 16, r2 + 14),
          curvePaint,
        );
        break;

      case 'harmonic_wave':
      case 'wave_circuit':
        final double cy = size.height * 0.52;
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
          final double y = cy - (cy - 26) * math.cos(t * math.pi * 2.5);
          if (i == 0) {
            wave.moveTo(x, y);
          } else {
            wave.lineTo(x, y);
          }
        }
        canvas.drawPath(wave, curvePaint);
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
        final double p1 = (params['p1'] as num?)?.toDouble() ?? 1.0;
        final double? p2 = (params['p2'] as num?)?.toDouble();
        final double v1 = (params['v1'] as num?)?.toDouble() ?? 4.0;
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
          if (v2 != null && v2 < v1) {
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
        tp(QuestionDiagramCard._fmtVn(p1), Offset(ox - 34, pt1.dy - 6), axisColor);
        if (proc != 'isobaric') {
          tp(askP2 || p2 == null ? 'p₂=?' : QuestionDiagramCard._fmtVn(p2), Offset(ox - 42, pt2.dy - 6), askP2 ? errPaint.color : axisColor);
        }
        tp(QuestionDiagramCard._fmtVn(v1), Offset(pt1.dx - 8, oy + 4), axisColor);
        if (proc != 'isochoric') {
          tp(askV2 || v2 == null ? 'V₂=?' : QuestionDiagramCard._fmtVn(v2), Offset(pt2.dx - 12, oy + 4), askV2 ? errPaint.color : axisColor);
        }
        tp('(1)', pt1 + const Offset(6, -14), primaryColor);
        tp('(2)', pt2 + const Offset(6, -14), errPaint.color);
        break;

      case 'heating_curve':
        final double tStart = (params['tStart'] as num?)?.toDouble() ?? 20.0;
        final double tEnd = (params['tEnd'] as num?)?.toDouble() ?? 100.0;
        final bool hasBoil = params['hasBoiling'] != false;
        final double mKg = (params['mKg'] as num?)?.toDouble() ?? 1.0;
        final String phaseLbl = (params['phaseLabel'] ?? 'Hóa hơi (Lm)').toString();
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
        tpH('${QuestionDiagramCard._fmtVn(hasBoil ? 100 : tEnd)}°C', Offset(4, yH - 6), errPaint.color);
        tpH('Q₁=mcΔT', Offset((x0 + x1) * 0.5 - 24, (yL + yH) * 0.5 - 16), primaryColor);
        if (hasBoil) {
          tpH('Q₂·$phaseLbl', Offset((x1 + x2) * 0.5 - 38, yH - 16), errPaint.color, fs: 9.8);
          tpH('m=${QuestionDiagramCard._fmtVn(mKg)}kg', Offset(x1 + 4, oy - 16), axisColor, fs: 9.5);
        }
        break;

      case 'magnetic_loop':
        final double bVal = (params['bVal'] as num?)?.toDouble() ?? 0.5;
        final double sVal = (params['sVal'] as num?)?.toDouble() ?? 0.04;
        final String sUnit = (params['sUnit'] ?? 'm²').toString();
        final double alphaDeg = (params['alphaDeg'] as num?)?.toDouble() ?? 60.0;
        final double givenDeg = (params['givenDeg'] as num?)?.toDouble() ?? 30.0;
        final bool refPlane = (params['angleRef'] ?? 'plane').toString() == 'plane';
        final double cx = size.width * 0.38, cy = size.height * 0.56;
        final Paint bPaint = Paint()..color = const Color(0xFF1D72B8)..strokeWidth = 1.3;
        for (int r = -2; r <= 2; r++) {
          _drawArrow(canvas, Offset(cx - 86, cy + r * 14.0), Offset(cx + 88, cy + r * 14.0), bPaint);
        }
        final double planeRad = (90.0 - alphaDeg) * math.pi / 180.0;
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
        final double normRad = -alphaDeg * math.pi / 180.0;
        final Offset nEnd = Offset(cx + math.cos(normRad) * 52, cy + math.sin(normRad) * 52);
        _drawDashedLine(canvas, Offset(cx, cy), nEnd, errPaint);
        canvas.drawCircle(nEnd, 2.8, Paint()..color = errPaint.color);
        canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: 22), normRad, alphaDeg * math.pi / 180.0, false, Paint()..color = errPaint.color..style = PaintingStyle.stroke..strokeWidth = 1.4);
        void tpM(String txt, Offset pos, Color col, {double fs = 10.2}) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: txt, style: TextStyle(color: col, fontSize: fs, fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, pos);
        }
        tpM('B⃗', Offset(cx + 91, cy - 12), const Color(0xFF1D72B8));
        tpM('n⃗', nEnd + const Offset(4, -6), errPaint.color);
        tpM('α=${QuestionDiagramCard._fmtVn(alphaDeg)}°', Offset(cx + 25, cy - 16), errPaint.color, fs: 9.8);
        final double ix = size.width * 0.72;
        tpM('B=${QuestionDiagramCard._fmtVn(bVal)} T', Offset(ix, 28), const Color(0xFF1D72B8));
        tpM('S=${QuestionDiagramCard._fmtVn(sVal)} $sUnit', Offset(ix, 46), axisColor);
        if (refPlane) {
          tpM('β(mp)=${QuestionDiagramCard._fmtVn(givenDeg)}°', Offset(ix, 64), axisColor, fs: 9.8);
          tpM('α=90°−β=${QuestionDiagramCard._fmtVn(alphaDeg)}°', Offset(ix, 82), errPaint.color, fs: 9.8);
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
      default:
        final double cx = size.width * 0.48;
        final double cy = size.height * 0.54;
        _drawArrow(canvas, Offset(18, cy), Offset(size.width - 18, cy), axisPaint);
        _drawArrow(canvas, Offset(cx, size.height - 10), Offset(cx, 12), axisPaint);
        final String gType = (params['graphType'] ?? '').toString();
        if (gType == 'rational') {
          final double a = (params['a'] as num?)?.toDouble() ?? 2.0;
          final double b = (params['b'] as num?)?.toDouble() ?? 1.0;
          final double c = (params['c'] as num?)?.toDouble() ?? 1.0;
          final double d = (params['d'] as num?)?.toDouble() ?? -1.0;
          final double xAsym = (params['xAsym'] as num?)?.toDouble() ?? 1.0;
          final double yAsym = (params['yAsym'] as num?)?.toDouble() ?? 2.0;
          final double sxAsym = cx + xAsym * 10;
          final double syAsym = cy - yAsym * 8;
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
        } else {
          final Path cubic = Path();
          bool started = false;
          for (int i = -40; i <= 40; i++) {
            final double u = i / 18.0;
            final double v = 0.35 * u * u * u - 1.05 * u;
            final double px = cx + u * 34;
            final double py = cy - v * 28;
            if (py < 10 || py > size.height - 10) continue;
            if (!started) {
              cubic.moveTo(px, py);
              started = true;
            } else {
              cubic.lineTo(px, py);
            }
          }
          if (started) canvas.drawPath(cubic, curvePaint);
        }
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
