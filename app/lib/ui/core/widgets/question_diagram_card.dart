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
  });

  final String kind;
  final String? titleVi;
  final String? promptContext;

  static String defaultTitleFor(String kind) {
    switch (kind) {
      case 'cylinder_cone':
        return 'Mô hình khối tròn xoay của đề bài';
      case 'space_oxyz':
        return r'Hệ trục không gian $Oxyz$';
      case 'space_pyramid':
        return r'Hình không gian $S.ABC$';
      case 'variation_table':
        return r'Bảng xét dấu $y^\prime$ & chiều biến thiên $y$';
      case 'function_graph':
        return r'Hệ trục $Oxy$ & đồ thị $y = f(x)$';
      case 'wave_circuit':
        return r'Đồ thị li độ $x(t)$ theo thời gian';
      case 'bar_chart':
        return 'Biểu đồ đối chiếu số liệu';
      default:
        return 'Hình minh họa trực quan';
    }
  }

  static List<String> extractContextBadges(String? rawPrompt) {
    if (rawPrompt == null || rawPrompt.trim().isEmpty) {
      return const <String>[];
    }
    final String src = rawPrompt.trim();
    final List<String> badges = <String>[];

    void addUnique(String item) {
      final String clean = item.trim();
      if (clean.isEmpty || badges.length >= 3) return;
      if (!badges.contains(clean)) {
        badges.add(clean);
      }
    }

    for (final RegExpMatch m in RegExp(
      r'\b([A-Z])\s*\(\s*(-?\d+(?:[.,]\d+)?(?:\s*;\s*-?\d+(?:[.,]\d+)?){1,2})\s*\)',
    ).allMatches(src)) {
      addUnique(m.group(0)!);
    }

    for (final RegExpMatch m in RegExp(
      r'(?:véc-tơ|vectơ)(?:\s+(?:chỉ phương|pháp tuyến|vận tốc))?\s+([a-zA-Z])\s*=\s*\([^()\n]+\)',
      caseSensitive: false,
    ).allMatches(src)) {
      final String sym = m.group(1)!;
      final String rhs =
          m.group(0)!.substring(m.group(0)!.indexOf('=')).trim();
      addUnique('\$\\vec{$sym} $rhs\$');
    }

    for (final RegExpMatch m in RegExp(
      r'\$([^$\n]{3,36})\$',
    ).allMatches(src)) {
      addUnique('\$${m.group(1)!.trim()}\$');
    }

    return badges;
  }

  Widget _texOverlay(
    String tex,
    Color color, {
    double fontSize = 12.5,
  }) {
    return ExcludeSemantics(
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
  }

  List<Widget> _buildKatexOverlays(MindClockTheme mc, Size boxSize) {
    final double w = boxSize.width;
    final double h = boxSize.height;
    switch (kind) {
      case 'cylinder_cone':
        final double cx = w * 0.45;
        return <Widget>[
          Positioned(
            left: (cx + 16).clamp(8.0, w - 40),
            top: h - 34,
            child: _texOverlay('r', mc.sunrise, fontSize: 12.5),
          ),
          Positioned(
            left: (cx + 62).clamp(8.0, w - 34),
            top: h * 0.56,
            child: _texOverlay('h', mc.ink, fontSize: 12.5),
          ),
        ];

      case 'space_oxyz':
        final double ox = w * 0.42;
        final double oy = h * 0.66;
        final RegExpMatch? ptMatch = RegExp(
          r'\b([A-Z])\s*\(\s*(-?\d+(?:[.,]\d+)?\s*;\s*-?\d+(?:[.,]\d+)?\s*;\s*-?\d+(?:[.,]\d+)?)\s*\)',
        ).firstMatch(promptContext ?? '');
        final String ptTex = ptMatch != null
            ? '${ptMatch.group(1)}(${ptMatch.group(2)!.replaceAll(';', r';\,')})'
            : r'M(x;\,y;\,z)';
        return <Widget>[
          Positioned(left: ox - 17, top: oy - 6, child: _texOverlay('O', mc.ink)),
          Positioned(left: ox + 6, top: 4, child: _texOverlay('z', mc.ink)),
          Positioned(left: w - 22, top: oy + 3, child: _texOverlay('y', mc.ink)),
          Positioned(
            left: (ox - 98).clamp(4.0, w - 30),
            top: h - 26,
            child: _texOverlay('x', mc.ink),
          ),
          Positioned(
            left: (ox + 48).clamp(8.0, w - 110),
            top: (oy - 50).clamp(4.0, h - 24),
            child: _texOverlay(ptTex, mc.primary, fontSize: 12),
          ),
        ];

      case 'space_pyramid':
        final double sx = w * 0.46;
        const double sy = 10;
        final double ax = w * 0.16;
        final double ay = h * 0.72;
        final double bx = w * 0.56;
        final double by = h - 18;
        final double cx = w * 0.84;
        final double cy = h * 0.66;
        final double hx = w * 0.46;
        final double hy = h * 0.74;
        return <Widget>[
          Positioned(left: sx + 5, top: sy - 4, child: _texOverlay('S', mc.primary)),
          Positioned(left: ax - 15, top: ay - 6, child: _texOverlay('A', mc.ink)),
          Positioned(left: bx + 4, top: by - 12, child: _texOverlay('B', mc.ink)),
          Positioned(left: cx + 4, top: cy - 8, child: _texOverlay('C', mc.ink)),
          Positioned(
            left: hx + 5,
            top: hy - 14,
            child: _texOverlay('H', mc.sunrise, fontSize: 11.5),
          ),
        ];

      case 'variation_table':
        const double left = 10;
        const double top = 8;
        const double c1 = left + 44;
        const double r1 = top + 32;
        const double r2 = top + 66;
        final double span = (w - 20) - 44;
        return <Widget>[
          Positioned(left: left + 16, top: top + 6, child: _texOverlay('x', mc.ink)),
          Positioned(
            left: left + 13,
            top: r1 + 6,
            child: _texOverlay(r"y'", mc.ink),
          ),
          Positioned(left: left + 16, top: r2 + 22, child: _texOverlay('y', mc.ink)),
          Positioned(
            left: c1 + 6,
            top: top + 6,
            child: _texOverlay(r'-\infty', mc.ink, fontSize: 11.5),
          ),
          Positioned(
            left: c1 + span * 0.34,
            top: top + 6,
            child: _texOverlay(r'x_1', mc.ink, fontSize: 12),
          ),
          Positioned(
            left: c1 + span * 0.67,
            top: top + 6,
            child: _texOverlay(r'x_2', mc.ink, fontSize: 12),
          ),
          Positioned(
            left: w - 42,
            top: top + 6,
            child: _texOverlay(r'+\infty', mc.ink, fontSize: 11.5),
          ),
          Positioned(
            left: c1 + span * 0.16,
            top: r1 + 6,
            child: _texOverlay('+', mc.primary),
          ),
          Positioned(
            left: c1 + span * 0.35,
            top: r1 + 6,
            child: _texOverlay('0', mc.ink),
          ),
          Positioned(
            left: c1 + span * 0.50,
            top: r1 + 6,
            child: _texOverlay('-', mc.sunrise),
          ),
          Positioned(
            left: c1 + span * 0.68,
            top: r1 + 6,
            child: _texOverlay('0', mc.ink),
          ),
          Positioned(
            left: c1 + span * 0.82,
            top: r1 + 6,
            child: _texOverlay('+', mc.primary),
          ),
        ];

      case 'wave_circuit':
        final double cy = h * 0.52;
        return <Widget>[
          Positioned(left: 18, top: cy + 3, child: _texOverlay('O', mc.ink)),
          Positioned(
            left: 6,
            top: 14,
            child: _texOverlay('+A', mc.primary, fontSize: 11.5),
          ),
          Positioned(
            left: 6,
            top: h - 28,
            child: _texOverlay('-A', mc.primary, fontSize: 11.5),
          ),
          Positioned(
            left: w - 24,
            top: cy + 4,
            child: _texOverlay('t', mc.ink),
          ),
          Positioned(
            right: 14,
            top: 6,
            child: _texOverlay(
              r'x = A\cos(\omega t + \varphi)',
              mc.primary,
              fontSize: 11.5,
            ),
          ),
        ];

      case 'bar_chart':
        final double base = h - 24;
        final double slot = (w - 64) / 4;
        return <Widget>[
          for (int i = 0; i < 4; i++)
            Positioned(
              left: 44 + i * slot,
              top: base + 3,
              child: _texOverlay('N_${i + 1}', mc.ink, fontSize: 11),
            ),
        ];

      case 'function_graph':
      default:
        final double cx = w * 0.48;
        final double cy = h * 0.54;
        return <Widget>[
          Positioned(left: cx - 15, top: cy + 3, child: _texOverlay('O', mc.ink)),
          Positioned(left: w - 22, top: cy + 4, child: _texOverlay('x', mc.ink)),
          Positioned(left: cx + 6, top: 6, child: _texOverlay('y', mc.ink)),
          Positioned(
            right: 14,
            top: 8,
            child: _texOverlay(r'y = f(x)', mc.primary, fontSize: 12),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final String heading = (titleVi != null && titleVi!.trim().isNotEmpty)
        ? titleVi!.trim()
        : defaultTitleFor(kind);
    final List<String> badges = extractContextBadges(promptContext);

    return Container(
      key: const ValueKey<String>('diagnostic-question-diagram-card'),
      width: double.infinity,
      padding: EdgeInsets.all(mc.space12),
      decoration: BoxDecoration(
        color: mc.paper,
        borderRadius: BorderRadius.circular(mc.radiusControl),
        border: Border.all(color: mc.outline, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MathFormulaText(
            heading,
            style: mc.captionStyle.copyWith(
              color: mc.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 152,
            child: LayoutBuilder(
              builder: (BuildContext ctx, BoxConstraints bc) {
                final double boxW =
                    bc.maxWidth.isFinite && bc.maxWidth > 40 ? bc.maxWidth : 280;
                const double boxH = 152;
                return Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _QuestionDiagramPainter(
                          kind: kind,
                          axisColor: mc.ink,
                          primaryColor: mc.primary,
                          accentColor: mc.sunrise,
                          gridColor: mc.outline,
                        ),
                      ),
                    ),
                    ..._buildKatexOverlays(mc, Size(boxW, boxH)),
                  ],
                );
              },
            ),
          ),
          if (badges.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: badges
                  .map(
                    (String b) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: mc.surface,
                        borderRadius: BorderRadius.circular(mc.radiusChip),
                        border: Border.all(color: mc.outline),
                      ),
                      child: MathFormulaText(
                        b,
                        style: mc.captionStyle.copyWith(
                          color: mc.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuestionDiagramPainter extends CustomPainter {
  const _QuestionDiagramPainter({
    required this.kind,
    required this.axisColor,
    required this.primaryColor,
    required this.accentColor,
    required this.gridColor,
  });

  final String kind;
  final Color axisColor;
  final Color primaryColor;
  final Color accentColor;
  final Color gridColor;

  void _drawArrow(Canvas canvas, Offset from, Offset to, Paint paint) {
    canvas.drawLine(from, to, paint);
    final double angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const double head = 7.0;
    final Offset p1 = Offset(
      to.dx - head * math.cos(angle - 0.45),
      to.dy - head * math.sin(angle - 0.45),
    );
    final Offset p2 = Offset(
      to.dx - head * math.cos(angle + 0.45),
      to.dy - head * math.sin(angle + 0.45),
    );
    canvas.drawLine(to, p1, paint);
    canvas.drawLine(to, p2, paint);
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final double dist = (b - a).distance;
    if (dist <= 1) return;
    const double dash = 5.0;
    const double gap = 4.0;
    final Offset dir = (b - a) / dist;
    double d = 0;
    while (d < dist) {
      final double end = math.min(d + dash, dist);
      canvas.drawLine(a + dir * d, a + dir * end, paint);
      d += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke;
    final Paint curvePaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 2.3
      ..style = PaintingStyle.stroke;
    final Paint accentPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final Paint dashedGrid = Paint()
      ..color = gridColor
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    switch (kind) {
      case 'cylinder_cone':
        final double cx = size.width * 0.45;
        const double rx = 48;
        const double ry = 11;
        const double topConeY = 16;
        final double joinY = size.height * 0.44;
        final double botY = size.height - 18;
        final Path coneFill = Path()
          ..moveTo(cx, topConeY)
          ..lineTo(cx - rx, joinY)
          ..lineTo(cx + rx, joinY)
          ..close();
        canvas.drawPath(
          coneFill,
          Paint()
            ..color = primaryColor.withValues(alpha: 0.09)
            ..style = PaintingStyle.fill,
        );
        canvas.drawLine(Offset(cx, topConeY), Offset(cx - rx, joinY), curvePaint);
        canvas.drawLine(Offset(cx, topConeY), Offset(cx + rx, joinY), curvePaint);
        _drawDashedLine(canvas, Offset(cx, topConeY), Offset(cx, botY), dashedGrid);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, joinY), width: rx * 2, height: ry * 2),
          dashedGrid,
        );
        canvas.drawLine(Offset(cx - rx, joinY), Offset(cx - rx, botY), curvePaint);
        canvas.drawLine(Offset(cx + rx, joinY), Offset(cx + rx, botY), curvePaint);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, botY), width: rx * 2, height: ry * 2),
          curvePaint,
        );
        canvas.drawLine(Offset(cx, botY), Offset(cx + rx, botY), accentPaint);
        canvas.drawCircle(Offset(cx, botY), 2.8, Paint()..color = accentColor);
        canvas.drawLine(Offset(cx + rx + 14, joinY), Offset(cx + rx + 14, botY), axisPaint);
        break;

      case 'space_oxyz':
        final Offset o = Offset(size.width * 0.42, size.height * 0.66);
        final Offset oz = Offset(o.dx, 14);
        final Offset oy = Offset(size.width - 24, o.dy);
        final Offset ox = Offset(o.dx - 86, size.height - 14);
        _drawArrow(canvas, o, oz, axisPaint);
        _drawArrow(canvas, o, oy, axisPaint);
        _drawArrow(canvas, o, ox, axisPaint);

        final Offset a = Offset(o.dx - 52, o.dy + 26);
        final Offset b = Offset(o.dx + 88, o.dy);
        final Offset c = Offset(o.dx, o.dy - 62);
        final Path plane = Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(c.dx, c.dy)
          ..close();
        canvas.drawPath(
          plane,
          Paint()
            ..color = primaryColor.withValues(alpha: 0.12)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(plane, curvePaint);
        final Offset m = Offset(o.dx + 46, o.dy - 36);
        _drawDashedLine(canvas, Offset(m.dx, o.dy), m, dashedGrid);
        _drawArrow(canvas, o, m, accentPaint);
        canvas.drawCircle(m, 3.5, Paint()..color = accentColor);
        break;

      case 'space_pyramid':
        final Offset s = Offset(size.width * 0.46, 16);
        final Offset a = Offset(size.width * 0.16, size.height * 0.74);
        final Offset b = Offset(size.width * 0.56, size.height - 16);
        final Offset c = Offset(size.width * 0.84, size.height * 0.68);
        final Offset h = Offset(size.width * 0.46, size.height * 0.75);

        final Path faceSab = Path()
          ..moveTo(s.dx, s.dy)
          ..lineTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..close();
        canvas.drawPath(
          faceSab,
          Paint()
            ..color = primaryColor.withValues(alpha: 0.09)
            ..style = PaintingStyle.fill,
        );
        _drawDashedLine(canvas, a, c, axisPaint);
        _drawDashedLine(canvas, s, h, accentPaint);
        canvas.drawLine(s, a, curvePaint);
        canvas.drawLine(s, b, curvePaint);
        canvas.drawLine(s, c, curvePaint);
        canvas.drawLine(a, b, curvePaint);
        canvas.drawLine(b, c, curvePaint);
        // Ký hiệu góc vuông tại chân đường cao H
        final Path rightAngle = Path()
          ..moveTo(h.dx, h.dy - 7)
          ..lineTo(h.dx + 7, h.dy - 7)
          ..lineTo(h.dx + 7, h.dy);
        canvas.drawPath(rightAngle, accentPaint);
        break;

      case 'variation_table':
        final Rect box =
            Rect.fromLTWH(10, 8, size.width - 20, size.height - 16);
        canvas.drawRect(box, axisPaint);
        final double r1 = box.top + 32;
        final double r2 = box.top + 66;
        final double c1 = box.left + 44;
        canvas.drawLine(Offset(box.left, r1), Offset(box.right, r1), axisPaint);
        canvas.drawLine(Offset(box.left, r2), Offset(box.right, r2), axisPaint);
        canvas.drawLine(Offset(c1, box.top), Offset(c1, box.bottom), axisPaint);

        final double w = box.right - c1;
        final List<double> xPos = <double>[
          c1 + 10,
          c1 + w * 0.34,
          c1 + w * 0.67,
          box.right - 28,
        ];
        _drawArrow(
          canvas,
          Offset(c1 + 18, box.bottom - 14),
          Offset(xPos[1] - 4, r2 + 14),
          curvePaint,
        );
        _drawArrow(
          canvas,
          Offset(xPos[1] + 14, r2 + 14),
          Offset(xPos[2] - 4, box.bottom - 14),
          accentPaint,
        );
        _drawArrow(
          canvas,
          Offset(xPos[2] + 14, box.bottom - 14),
          Offset(box.right - 16, r2 + 14),
          curvePaint,
        );
        break;

      case 'wave_circuit':
        final double cy = size.height * 0.52;
        _drawArrow(
            canvas, Offset(18, cy), Offset(size.width - 16, cy), axisPaint);
        _drawArrow(
            canvas, Offset(36, size.height - 12), const Offset(36, 12), axisPaint);
        _drawDashedLine(
            canvas, const Offset(36, 26), Offset(size.width - 24, 26), dashedGrid);
        _drawDashedLine(canvas, Offset(36, size.height - 22),
            Offset(size.width - 24, size.height - 22), dashedGrid);
        final Path wave = Path();
        final double span = size.width - 64;
        for (int i = 0; i <= 80; i++) {
          final double t = i / 80.0;
          final double x = 36 + span * t;
          final double y = cy - (cy - 26) * math.sin(t * math.pi * 2.5);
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
        _drawArrow(
            canvas, Offset(28, base), Offset(size.width - 16, base), axisPaint);
        _drawArrow(canvas, Offset(28, base), const Offset(28, 14), axisPaint);
        final List<double> ratios = <double>[0.45, 0.78, 0.62, 0.90];
        final double slot = (size.width - 64) / ratios.length;
        for (int i = 0; i < ratios.length; i++) {
          final double bh = (base - 26) * ratios[i];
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
                  ? primaryColor.withValues(alpha: 0.78)
                  : accentColor.withValues(alpha: 0.85),
          );
        }
        break;

      case 'function_graph':
      default:
        final double cx = size.width * 0.48;
        final double cy = size.height * 0.54;
        _drawArrow(
            canvas, Offset(18, cy), Offset(size.width - 18, cy), axisPaint);
        _drawArrow(
            canvas, Offset(cx, size.height - 10), Offset(cx, 12), axisPaint);
        final Path cubic = Path();
        for (int i = -40; i <= 40; i++) {
          final double u = i / 18.0;
          final double v = 0.35 * u * u * u - 1.05 * u;
          final double px = cx + u * 34;
          final double py = cy - v * 28;
          if (py < 10 || py > size.height - 10) continue;
          if (cubic.getBounds().isEmpty && i == -40) {
            cubic.moveTo(px, py);
          } else {
            cubic.lineTo(px, py);
          }
        }
        canvas.drawPath(cubic, curvePaint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _QuestionDiagramPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.axisColor != axisColor;
  }
}
