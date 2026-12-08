import 'dart:math' as math;

import 'package:flutter/material.dart';

class ActivityRingSpec {
  const ActivityRingSpec({
    required this.color,
    required this.progress,
    required this.radius,
    this.strokeWidth = 11,
  });

  final Color color;
  final double progress;
  final double radius;
  final double strokeWidth;
}

class ActivityRingsPainter extends CustomPainter {
  ActivityRingsPainter({required this.rings});

  final List<ActivityRingSpec> rings;

  static const double _startAngle = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    for (final ring in rings) {
      final rect = Rect.fromCircle(center: center, radius: ring.radius);
      final track = Paint()
        ..color = ring.color.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring.strokeWidth
        ..strokeCap = StrokeCap.round;

      final progress = ring.progress.clamp(0.0, 1.0);
      final arc = Paint()
        ..color = ring.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring.strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, _startAngle, math.pi * 2, false, track);
      if (progress > 0) {
        canvas.drawArc(
          rect,
          _startAngle,
          math.pi * 2 * progress,
          false,
          arc,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant ActivityRingsPainter oldDelegate) {
    return oldDelegate.rings != rings;
  }
}

Offset ringKnobPosition({
  required Offset center,
  required double radius,
  required double progress,
}) {
  const start = -math.pi / 2;
  final angle = start + math.pi * 2 * progress.clamp(0.0, 1.0);
  return Offset(
    center.dx + radius * math.cos(angle),
    center.dy + radius * math.sin(angle),
  );
}

Offset pointOnRing({
  required Offset center,
  required double radius,
  required double angleRadians,
}) {
  return Offset(
    center.dx + radius * math.cos(angleRadians),
    center.dy + radius * math.sin(angleRadians),
  );
}

/// Curved leader lines from each ring to metric labels (with arrowheads).
class RingLeaderLinesPainter extends CustomPainter {
  RingLeaderLinesPainter({
    required this.ringCenter,
    required this.radii,
    required this.targetYs,
    required this.colors,
    required this.arrowEndX,
  });

  final Offset ringCenter;
  final List<double> radii;
  final List<double> targetYs;
  final List<Color> colors;
  /// X coordinate where the arrow tip stops (left of the metric text).
  final double arrowEndX;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < radii.length && i < targetYs.length; i++) {
      final color = colors[i];
      final radius = radii[i];
      final targetY = targetYs[i];

      final dy = targetY - ringCenter.dy;
      final sinT = (dy / radius).clamp(-0.95, 0.95);
      final angle = math.asin(sinT);

      final start = pointOnRing(
        center: ringCenter,
        radius: radius,
        angleRadians: angle,
      );
      final end = Offset(arrowEndX, targetY);

      final path = Path();
      path.moveTo(start.dx, start.dy);
      final midX = start.dx + (end.dx - start.dx) * 0.55;
      final cp1 = Offset(midX, start.dy);
      final cp2 = Offset(end.dx - 10, end.dy);
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, end.dx, end.dy);

      final linePaint = Paint()
        ..color = color.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(path, linePaint);

      final dir = math.atan2(end.dy - cp2.dy, end.dx - cp2.dx);
      _drawArrowhead(canvas, end, color, dir);
    }
  }

  void _drawArrowhead(Canvas canvas, Offset tip, Color color, double dir) {
    const len = 6.5;
    final p1 = Offset(
      tip.dx - len * math.cos(dir - 0.5),
      tip.dy - len * math.sin(dir - 0.5),
    );
    final p2 = Offset(
      tip.dx - len * math.cos(dir + 0.5),
      tip.dy - len * math.sin(dir + 0.5),
    );
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(path, fill);
  }

  @override
  bool shouldRepaint(covariant RingLeaderLinesPainter oldDelegate) {
    return oldDelegate.ringCenter != ringCenter ||
        oldDelegate.arrowEndX != arrowEndX ||
        oldDelegate.targetYs != targetYs;
  }
}
