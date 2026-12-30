import 'dart:math' as math;
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/ui.dart';

/// Animated ring (like the "78% Overall progress" ring). value is 0..1.
class Donut extends StatelessWidget {
  final double value;
  final double size;
  final double stroke;
  final String? label;
  final String? sub;
  const Donut(
      {super.key,
      required this.value,
      this.size = 150,
      this.stroke = 16,
      this.label,
      this.sub});

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    final v = value.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: v),
      duration:
          liteMode.value ? Duration.zero : const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, f, __) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DonutPainter(
              f, stroke, t.accentBright, t.accent, t.muted.withOpacity(.22)),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(label ?? '${(f * 100).round()}%',
                  style: TextStyle(
                      fontSize: size * .24,
                      fontWeight: FontWeight.w800,
                      color: context.cs.onSurface)),
              if (sub != null)
                Text(sub!,
                    style:
                        TextStyle(fontSize: size * .085, color: context.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double f, stroke;
  final Color a, b, track;
  _DonutPainter(this.f, this.stroke, this.a, this.b, this.track);

  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(
        stroke / 2, stroke / 2, s.width - stroke, s.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (f <= 0) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2,
        colors: [b, a, b],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(r);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * f, false, p);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) =>
      o.f != f || o.a != a || o.b != b || o.track != track;
}
