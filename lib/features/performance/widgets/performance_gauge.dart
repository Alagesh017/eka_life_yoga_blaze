import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../helpers/performance_theme.dart';
import '../models/camera_performance_level.dart';

class PerformanceGauge extends StatelessWidget {
  final CameraPerformanceLevel selected;
  final ValueChanged<CameraPerformanceLevel> onSelected;

  const PerformanceGauge({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const _lowColor = Color(0xFF2E9E44);
  static const _mediumColor = Color(0xFFE0B100);
  static const _highColor = Color(0xFFD64545);

  @override
  Widget build(BuildContext context) {
    final labelColor = PerformanceTheme.headingText(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = width * 0.72;

        return SizedBox(
          width: width,
          height: height,
          child: GestureDetector(
            onTapUp: (details) => _handleTap(details.localPosition, width, height),
            child: CustomPaint(
              painter: _PerformanceGaugePainter(
                selected: selected,
                labelColor: labelColor,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    );
  }

  void _handleTap(Offset position, double width, double height) {
    final center = Offset(width / 2, height * 0.92);
    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance < width * 0.12) return;

    var angle = math.atan2(dy, dx);
    if (angle < 0) angle += math.pi * 2;

    const start = math.pi;
    const sweep = math.pi;
    if (angle < start || angle > start + sweep) return;

    final relative = angle - start;
    if (relative < sweep / 3) {
      onSelected(CameraPerformanceLevel.low);
    } else if (relative < (2 * sweep) / 3) {
      onSelected(CameraPerformanceLevel.medium);
    } else {
      onSelected(CameraPerformanceLevel.high);
    }
  }
}

class _PerformanceGaugePainter extends CustomPainter {
  final CameraPerformanceLevel selected;
  final Color labelColor;

  _PerformanceGaugePainter({
    required this.selected,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.92);
    final radius = size.width * 0.36;
    final stroke = size.width * 0.11;
    final rect = Rect.fromCircle(center: center, radius: radius);

    _drawSegment(
      canvas,
      rect,
      stroke,
      math.pi,
      math.pi / 3,
      PerformanceGauge._lowColor,
      'LOW',
      _labelAngle(CameraPerformanceLevel.low),
    );
    _drawSegment(
      canvas,
      rect,
      stroke,
      math.pi + math.pi / 3,
      math.pi / 3,
      PerformanceGauge._mediumColor,
      'MEDIUM',
      _labelAngle(CameraPerformanceLevel.medium),
    );
    _drawSegment(
      canvas,
      rect,
      stroke,
      math.pi + (2 * math.pi) / 3,
      math.pi / 3,
      PerformanceGauge._highColor,
      'HIGH',
      _labelAngle(CameraPerformanceLevel.high),
    );

    _drawNeedle(canvas, center, radius * 0.72, _needleAngle(selected));
    _drawHub(canvas, center, stroke * 0.42);
  }

  double _needleAngle(CameraPerformanceLevel level) => _labelAngle(level);

  double _labelAngle(CameraPerformanceLevel level) {
    switch (level) {
      case CameraPerformanceLevel.low:
        return math.pi + math.pi / 6;
      case CameraPerformanceLevel.medium:
        return math.pi + math.pi / 2;
      case CameraPerformanceLevel.high:
        return math.pi + (5 * math.pi) / 6;
    }
  }

  void _drawSegment(
    Canvas canvas,
    Rect rect,
    double stroke,
    double startAngle,
    double sweepAngle,
    Color color,
    String label,
    double labelAngle,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

    final labelRadius = rect.width / 2 + stroke * 0.95;
    final labelCenter = Offset(
      rect.center.dx + math.cos(labelAngle) * labelRadius,
      rect.center.dy + math.sin(labelAngle) * labelRadius,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: GoogleFonts.poppins(
          fontSize: stroke * 0.34,
          fontWeight: FontWeight.w700,
          color: labelColor,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rotation = label == 'MEDIUM' ? 0.0 : labelAngle + math.pi / 2;
    canvas.save();
    canvas.translate(labelCenter.dx, labelCenter.dy);
    canvas.rotate(rotation);
    textPainter.paint(
      canvas,
      Offset(-textPainter.width / 2, -textPainter.height / 2),
    );
    canvas.restore();
  }

  void _drawNeedle(Canvas canvas, Offset center, double length, double angle) {
    final tip = Offset(
      center.dx + math.cos(angle) * length,
      center.dy + math.sin(angle) * length,
    );

    final needlePaint = Paint()
      ..color = AppColors.black
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        center.dx + math.cos(angle + math.pi / 2) * 10,
        center.dy + math.sin(angle + math.pi / 2) * 10,
      )
      ..lineTo(
        center.dx + math.cos(angle - math.pi / 2) * 10,
        center.dy + math.sin(angle - math.pi / 2) * 10,
      )
      ..close();

    canvas.drawPath(path, needlePaint);
  }

  void _drawHub(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius, Paint()..color = AppColors.black);
    canvas.drawCircle(
      center,
      radius * 0.55,
      Paint()..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _PerformanceGaugePainter oldDelegate) {
    return oldDelegate.selected != selected ||
        oldDelegate.labelColor != labelColor;
  }
}
