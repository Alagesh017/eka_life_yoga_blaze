import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../view/helpers/home_screen_theme.dart';
import '../../view/helpers/home_today_progress_snapshot.dart';
import '../../view/helpers/home_activity_navigation.dart';

/// Dark readiness panel with segmented arc (B/W friendly).
class HomeTrainingReadinessCard extends StatelessWidget {
  const HomeTrainingReadinessCard({
    super.key,
    required this.snapshot,
  });

  final HomeTodayProgressSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);
    final cardBg = isDark ? const Color(0xFF0A0A0A) : const Color(0xFF2C3344);
    final (label, subtitle) = snapshot.readinessLabel;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => HomeActivityNavigation.openActivity(context),
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.directions_run_rounded,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Training Readiness',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  _OpenChip(onTap: () => HomeActivityNavigation.openActivity(context)),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: CustomPaint(
                  painter: _ReadinessArcPainter(
                    progress: snapshot.readinessScore / 100,
                    activeColor: Colors.white,
                    trackColor: Colors.white.withValues(alpha: 0.18),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${snapshot.readinessScore}',
                            style: GoogleFonts.poppins(
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          Text(
                            subtitle,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenChip extends StatelessWidget {
  const _OpenChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.12),
          ),
          child: const Icon(
            Icons.north_east_rounded,
            size: 18,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ReadinessArcPainter extends CustomPainter {
  _ReadinessArcPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  static const _segments = 28;
  static const _startAngle = math.pi * 0.85;
  static const _sweep = math.pi * 1.3;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.72);
    final radius = math.min(size.width, size.height) * 0.42;
    final segSweep = _sweep / _segments;
    final filled = (progress.clamp(0.0, 1.0) * _segments).round();

    for (var i = 0; i < _segments; i++) {
      final angle = _startAngle + segSweep * i + segSweep * 0.15;
      final paint = Paint()
        ..color = i < filled ? activeColor : trackColor
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final inner = radius - 4;
      final outer = radius + 4;
      final p1 = Offset(
        center.dx + inner * math.cos(angle),
        center.dy + inner * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + outer * math.cos(angle),
        center.dy + outer * math.sin(angle),
      );
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ReadinessArcPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}