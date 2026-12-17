import 'package:flutter/material.dart';

/// Fixed base line + moving tilt line (bottom calibration strip).
class PhonePlacementTiltLines extends StatelessWidget {
  const PhonePlacementTiltLines({
    super.key,
    required this.barPosition,
    required this.isAligned,
    required this.brightness,
  });

  final double barPosition;
  final bool isAligned;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TiltLinesPainter(
        barPosition: barPosition,
        isAligned: isAligned,
        brightness: brightness,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _TiltLinesPainter extends CustomPainter {
  _TiltLinesPainter({
    required this.barPosition,
    required this.isAligned,
    required this.brightness,
  });

  final double barPosition;
  final bool isAligned;
  final Brightness brightness;

  static const _green = Color(0xFF5EE87A);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pad = w * 0.06;
    final x0 = pad;
    final x1 = w - pad;

    final baseY = h * 0.42;
    final wire = brightness == Brightness.dark
        ? const Color(0xFF8A8A8A)
        : const Color(0xFFCFCFCF);

    final basePaint = Paint()
      ..color = wire
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawLine(Offset(x0, baseY), Offset(x1, baseY), basePaint);

    final travel = h * 0.48;
    final moveY = (h * 0.70) - barPosition.clamp(0.0, 1.0) * travel;
    final movePaint = Paint()
      ..color = isAligned ? _green : (brightness == Brightness.dark ? Colors.white : Colors.black)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawLine(Offset(x0, moveY), Offset(x1, moveY), movePaint);
  }

  @override
  bool shouldRepaint(covariant _TiltLinesPainter old) {
    return old.barPosition != barPosition ||
        old.isAligned != isAligned ||
        old.brightness != brightness;
  }
}