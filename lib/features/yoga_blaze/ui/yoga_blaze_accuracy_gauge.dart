import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';

/// Syncfusion-free clone of legacy [AccuracyGaugeWidget] (needle + colored arc).
class YogaBlazeAccuracyGauge extends StatelessWidget {
  const YogaBlazeAccuracyGauge({
    super.key,
    required this.displayedAccuracy,
    this.showSkip = false,
    this.onSkip,
    this.skipLabel = 'Skip pose',
  });

  final double displayedAccuracy;
  final bool showSkip;
  final VoidCallback? onSkip;
  final String skipLabel;

  @override
  Widget build(BuildContext context) {
    final value = displayedAccuracy.clamp(0, 100);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryColor.withValues(alpha: 0.4),
                AppColors.black90.withValues(alpha: 0.6),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.3),
                spreadRadius: 2,
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.white.withValues(alpha: 0.8),
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'Accuracy',
                    style: TextStyle(
                      color: AppColors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 70,
                width: 70,
                child: CustomPaint(
                  painter: _NeedleGaugePainter(value.toDouble()),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.black.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${value.round()}%',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showSkip && onSkip != null) ...[
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onSkip,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.white,
              backgroundColor: AppColors.black.withValues(alpha: 0.45),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: AppColors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
            icon: const Icon(Icons.skip_next_rounded, size: 20),
            label: Text(
              skipLabel,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _NeedleGaugePainter extends CustomPainter {
  _NeedleGaugePainter(this.value);

  final double value;

  static const _start = math.pi * 0.75;
  static const _sweep = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const stroke = 9.0;

    void arcSegment(double startV, double endV, Color color) {
      final a0 = _start + (startV / 100) * _sweep;
      final a1 = _start + (endV / 100) * _sweep;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, a0, a1 - a0, false, paint);
    }

    arcSegment(0, 60, AppColors.red);
    arcSegment(60, 80, AppColors.orange);
    arcSegment(80, 100, AppColors.green);

    final needleAngle = _start + (value.clamp(0, 100) / 100) * _sweep;
    final needleEnd = Offset(
      center.dx + math.cos(needleAngle) * radius * 0.62,
      center.dy + math.sin(needleAngle) * radius * 0.62,
    );
    final needle = Paint()
      ..color = AppColors.white
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, needleEnd, needle);

    final knob = Paint()..color = AppColors.primaryColor;
    canvas.drawCircle(center, 5, knob);
    final knobBorder = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 5, knobBorder);
  }

  @override
  bool shouldRepaint(covariant _NeedleGaugePainter oldDelegate) {
    return (oldDelegate.value - value).abs() > 0.4;
  }
}
