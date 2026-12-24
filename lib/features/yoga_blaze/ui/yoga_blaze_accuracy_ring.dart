import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';

/// Lightweight accuracy ring (no Syncfusion).
class YogaBlazeAccuracyRing extends StatelessWidget {
  const YogaBlazeAccuracyRing({super.key, required this.accuracy});

  final int accuracy;

  @override
  Widget build(BuildContext context) {
    final clamped = accuracy.clamp(0, 100);
    final color = clamped >= 80
        ? AppColors.green
        : clamped >= 60
            ? AppColors.orange
            : AppColors.red;

    return SizedBox(
      width: 120,
      height: 120,
      child: CustomPaint(
        painter: _RingPainter(progress: clamped / 100, color: color),
        child: Center(
          child: Text(
            '$clamped%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(blurRadius: 8, color: Colors.black87),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 6.0;
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2 - stroke;

    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
