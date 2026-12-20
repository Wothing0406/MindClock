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
      default:
        return 'Hình minh họa trực quan';
    }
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
