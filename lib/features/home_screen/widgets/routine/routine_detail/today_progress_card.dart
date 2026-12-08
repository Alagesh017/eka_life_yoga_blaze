import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../styles/themes/app_colors.dart';
import '../../../view/helpers/home_screen_theme.dart';

class TodayProgressCard extends StatelessWidget {
  final int completed;
  final int total;
  final Duration? timeRemaining;

  const TodayProgressCard({
    super.key,
    required this.completed,
    required this.total,
    this.timeRemaining,
  });

  static const _bgDark = Color(0xFF14282C);
  static const _bgMid = Color(0xFF1A3438);
  static const _glowCyan = Color(0xFF7AFFF2);
  static const _glowCyanSoft = Color(0xFF4FD1C5);
  static const _trackDark = Color(0xFF0E1F23);

  @override
  Widget build(BuildContext context) {
    final progressPercent = total > 0 ? completed / total : 0.0;
    final percentLabel = (progressPercent * 100).round();
    final isComplete = completed >= total && total > 0;
    final isDark = HomeScreenTheme.isDark(context);
    final accent = HomeScreenTheme.detailPrimary(context);

    final titleColor = isDark
        ? Colors.white.withValues(alpha: 0.95)
        : AppColors.teal900;
    final headlineColor = isDark ? Colors.white : AppColors.headingColor;
    final iconColor = isDark ? Colors.white.withValues(alpha: 0.95) : accent;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_bgDark, _bgMid, Color(0xFF1E3D42)],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.teal50,
                  AppColors.white,
                  AppColors.teal50.withValues(alpha: 0.35),
                ],
              ),
        border: isDark
            ? null
            : Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.35)
                : AppColors.black.withValues(alpha: 0.06),
            blurRadius: isDark ? 14 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: _AnimatedWaveBackground(
              color: isDark
                  ? _glowCyanSoft.withValues(alpha: 0.14)
                  : accent.withValues(alpha: 0.12),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      isComplete
                          ? Icons.celebration_outlined
                          : Icons.show_chart_rounded,
                      color: iconColor,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isComplete
                          ? "Today's Routine Complete!"
                          : "Today's Progress",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                        letterSpacing: -0.15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$completed of $total poses',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: headlineColor,
                              height: 1,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _GlowingProgressBar(
                            progress: progressPercent,
                            isDark: isDark,
                            accent: accent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _GlowPercentRing(
                      percent: percentLabel,
                      progress: progressPercent,
                      isComplete: isComplete,
                      isDark: isDark,
                      accent: accent,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowingProgressBar extends StatelessWidget {
  const _GlowingProgressBar({
    required this.progress,
    required this.isDark,
    required this.accent,
  });

  final double progress;
  final bool isDark;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fillWidth = width * progress.clamp(0.0, 1.0);
        final trackColor = isDark
            ? TodayProgressCard._trackDark
            : AppColors.grey200;

        return SizedBox(
          height: 6,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              if (fillWidth > 0)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: fillWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: isDark
                            ? const [
                                TodayProgressCard._glowCyanSoft,
                                TodayProgressCard._glowCyan,
                              ]
                            : [
                                accent.withValues(alpha: 0.85),
                                accent,
                              ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isDark
                                  ? TodayProgressCard._glowCyan
                                  : accent)
                              .withValues(alpha: 0.35),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _GlowPercentRing extends StatelessWidget {
  const _GlowPercentRing({
    required this.percent,
    required this.progress,
    required this.isComplete,
    required this.isDark,
    required this.accent,
  });

  final int percent;
  final double progress;
  final bool isComplete;
  final bool isDark;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const size = 58.0;
    final ringColor = isComplete
        ? (isDark ? const Color(0xFF7DFF9A) : AppColors.green600)
        : (isDark ? TodayProgressCard._glowCyan : accent);
    final trackColor =
        isDark ? const Color(0xFF1A3238) : AppColors.grey200;
    final textColor = isDark ? Colors.white : AppColors.headingColor;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(size, size),
            painter: _GlowRingPainter(
              progress: progress,
              ringColor: ringColor,
              trackColor: trackColor,
              strokeWidth: 4,
            ),
          ),
          Text(
            '$percent%',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: textColor,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowRingPainter extends CustomPainter {
  _GlowRingPainter({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
    this.strokeWidth = 4,
  });

  final double progress;
  final Color ringColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - strokeWidth - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final arcSweep = math.max(progress, 0.04) * math.pi * 2;
    final arcPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      arcSweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GlowRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.ringColor != ringColor;
  }
}

class _AnimatedWaveBackground extends StatefulWidget {
  const _AnimatedWaveBackground({required this.color});

  final Color color;

  @override
  State<_AnimatedWaveBackground> createState() => _AnimatedWaveBackgroundState();
}

class _AnimatedWaveBackgroundState extends State<_AnimatedWaveBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _WaveBackgroundPainter(
            color: widget.color,
            phase: _controller.value * math.pi * 2,
          ),
        );
      },
    );
  }
}

class _WaveBackgroundPainter extends CustomPainter {
  _WaveBackgroundPainter({
    required this.color,
    required this.phase,
  });

  final Color color;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    for (var i = 0; i < 3; i++) {
      final path = Path();
      final yBase = size.height * (0.35 + i * 0.12);
      path.moveTo(0, yBase);
      for (double x = 0; x <= size.width; x += 6) {
        final y = yBase +
            math.sin((x / size.width) * math.pi * 4 + i * 0.9 + phase) *
                (8 + i * 2);
        path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveBackgroundPainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.color != color;
  }
}
