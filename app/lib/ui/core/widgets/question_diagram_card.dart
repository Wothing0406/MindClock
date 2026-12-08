import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/mindclock_theme.dart';

/// Khung vẽ hình minh họa vector trực quan cho các bài tập cần đồ thị, hình không gian,
/// bảng biến thiên, dao động/mạch điện hoặc biểu đồ số liệu (`T151`).
class QuestionDiagramCard extends StatelessWidget {
  const QuestionDiagramCard({
    super.key,
    required this.kind,
    this.titleVi,
  });

  final String kind;
  final String? titleVi;

  static String defaultTitleFor(String kind) {
    switch (kind) {
      case 'space_oxyz':
        return 'Hình minh họa hệ trục không gian Oxyz';
      case 'variation_table':
        return 'Bảng xét dấu và chiều biến thiên';
      case 'function_graph':
        return 'Hình minh họa hệ trục Oxy & đồ thị';
      case 'wave_circuit':
        return 'Hình minh họa đồ thị dao động';
      case 'bar_chart':
        return 'Biểu đồ đối chiếu số liệu';
      default:
        return 'Hình minh họa trực quan';
    }
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final String heading = (titleVi != null && titleVi!.trim().isNotEmpty)
        ? titleVi!.trim()
        : defaultTitleFor(kind);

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
          Text(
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

  void _drawLabel(Canvas canvas, String text, Offset pos, Color color,
      {double fontSize = 12, FontWeight weight = FontWeight.w700}) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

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

  @override
  void paint(Canvas canvas, Size size) {
    final Paint axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke;
    final Paint curvePaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    final Paint accentPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    final Paint dashedGrid = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    switch (kind) {
      case 'space_oxyz':
        final Offset o = Offset(size.width * 0.42, size.height * 0.66);
        final Offset oz = Offset(o.dx, 14);
        final Offset oy = Offset(size.width - 24, o.dy);
        final Offset ox = Offset(o.dx - 86, size.height - 14);
        _drawArrow(canvas, o, oz, axisPaint);
        _drawArrow(canvas, o, oy, axisPaint);
        _drawArrow(canvas, o, ox, axisPaint);
        _drawLabel(canvas, 'O', Offset(o.dx - 16, o.dy - 6), axisColor);
        _drawLabel(canvas, 'z', Offset(oz.dx + 6, oz.dy - 4), axisColor);
        _drawLabel(canvas, 'y', Offset(oy.dx - 10, oy.dy + 4), axisColor);
        _drawLabel(canvas, 'x', Offset(ox.dx - 12, ox.dy - 14), axisColor);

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
            ..color = primaryColor.withValues(alpha: 0.14)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(plane, curvePaint);
        final Offset m = Offset(o.dx + 46, o.dy - 36);
        _drawArrow(canvas, o, m, accentPaint);
        canvas.drawCircle(m, 3.5, Paint()..color = accentColor);
        _drawLabel(
            canvas, 'M(x;y;z)', Offset(m.dx + 6, m.dy - 10), primaryColor);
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
        _drawLabel(canvas, 'x', Offset(box.left + 16, box.top + 8), axisColor);
        _drawLabel(canvas, "y'", Offset(box.left + 15, r1 + 8), axisColor);
        _drawLabel(canvas, 'y', Offset(box.left + 16, r2 + 24), axisColor);

        final double w = box.right - c1;
        final List<String> xs = <String>['-∞', 'x₁', 'x₂', '+∞'];
        final List<double> xPos = <double>[
          c1 + 10,
          c1 + w * 0.34,
          c1 + w * 0.67,
          box.right - 28,
        ];
        for (int i = 0; i < xs.length; i++) {
          _drawLabel(canvas, xs[i], Offset(xPos[i], box.top + 8), axisColor);
        }
        _drawLabel(canvas, '+', Offset(c1 + w * 0.16, r1 + 8), primaryColor);
        _drawLabel(canvas, '0', Offset(xPos[1] + 2, r1 + 8), axisColor);
        _drawLabel(canvas, '−', Offset(c1 + w * 0.50, r1 + 8), accentColor);
        _drawLabel(canvas, '0', Offset(xPos[2] + 2, r1 + 8), axisColor);
        _drawLabel(canvas, '+', Offset(c1 + w * 0.82, r1 + 8), primaryColor);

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
        _drawLabel(canvas, 'O', Offset(20, cy + 4), axisColor);
        _drawLabel(canvas, '+A', const Offset(12, 16), primaryColor);
        _drawLabel(canvas, '-A', Offset(12, size.height - 28), primaryColor);
        _drawLabel(canvas, 't', Offset(size.width - 22, cy + 6), axisColor);
        canvas.drawLine(
            const Offset(36, 26), Offset(size.width - 24, 26), dashedGrid);
        canvas.drawLine(Offset(36, size.height - 22),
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
          _drawLabel(
            canvas,
            'N${i + 1}',
            Offset(r.left + 4, base + 4),
            axisColor,
            fontSize: 11,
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
        _drawLabel(canvas, 'O', Offset(cx - 15, cy + 4), axisColor);
        _drawLabel(canvas, 'x', Offset(size.width - 24, cy + 6), axisColor);
        _drawLabel(canvas, 'y', Offset(cx + 6, 10), axisColor);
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
