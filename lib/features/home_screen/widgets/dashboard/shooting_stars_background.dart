import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Subtle shooting-star field for the home screen dark theme only.
class ShootingStarsBackground extends StatefulWidget {
  const ShootingStarsBackground({super.key});

  @override
  State<ShootingStarsBackground> createState() => _ShootingStarsBackgroundState();
}

class _ShootingStar {
  _ShootingStar({
    required this.startX,
    required this.startY,
    required this.speed,
    required this.length,
    required this.phase,
    required this.brightness,
  });

  final double startX;
  final double startY;
  final double speed;
  final double length;
  final double phase;
  final double brightness;
}

class _ShootingStarsBackgroundState extends State<ShootingStarsBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ShootingStar> _stars;
  final math.Random _random = math.Random(42);

  @override
  void initState() {
    super.initState();
    _stars = List.generate(6, (_) {
      return _ShootingStar(
        startX: _random.nextDouble(),
        startY: _random.nextDouble() * 0.55,
        speed: 0.12 + _random.nextDouble() * 0.22,
        length: 48 + _random.nextDouble() * 72,
        phase: _random.nextDouble(),
        brightness: 0.35 + _random.nextDouble() * 0.55,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ShootingStarsPainter(
              progress: _controller.value,
              stars: _stars,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _ShootingStarsPainter extends CustomPainter {
  _ShootingStarsPainter({
    required this.progress,
    required this.stars,
  });

  final double progress;
  final List<_ShootingStar> stars;

  @override
  void paint(Canvas canvas, Size size) {
    for (final star in stars) {
      final t = (progress * star.speed + star.phase) % 1.0;
      if (t < 0.05 || t > 0.92) continue;

      final fade = t < 0.2
          ? t / 0.2
          : t > 0.75
              ? (1.0 - t) / 0.25
              : 1.0;

      final headX = size.width * (star.startX + t * 0.55);
      final headY = size.height * (star.startY + t * 0.38);
      final tailX = headX - star.length * 0.85;
      final tailY = headY - star.length * 0.35;

      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF5AD6CE).withValues(alpha: 0.0),
            const Color(0xFF8EEAE4)
                .withValues(alpha: 0.18 * star.brightness * fade),
            const Color(0xFFFFFFFF)
                .withValues(alpha: 0.75 * star.brightness * fade),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromPoints(
          Offset(tailX, tailY),
          Offset(headX, headY),
        ))
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(Offset(tailX, tailY), Offset(headX, headY), paint);

      canvas.drawCircle(
        Offset(headX, headY),
        1.2,
        Paint()
          ..color = const Color(0xFFFFFFFF)
              .withValues(alpha: 0.55 * star.brightness * fade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ShootingStarsPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
