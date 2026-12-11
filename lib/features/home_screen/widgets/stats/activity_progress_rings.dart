import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../view/helpers/home_screen_theme.dart';

/// Triple activity rings (calories / meditation / steps) from the legacy home dashboard.
class ActivityProgressRingPalette {
  ActivityProgressRingPalette._();

  static const yogaDark = Color(0xFFFF2D55);
  static const medDark = Color(0xFF7CFF3A);
  static const stepsDark = Color(0xFF00D4FF);
  static const accentDark = Color(0xFF4DA3FF);

  static const yogaLight = Color(0xFFD81B4A);
  static const medLight = Color(0xFF3F9400);
  static const stepsLight = Color(0xFF007C9E);
  static const accentLight = Color(0xFF1558C0);

  static bool ringIsDark(BuildContext context, {bool onDarkOverlay = false}) {
    return onDarkOverlay || HomeScreenTheme.isDark(context);
  }

  static List<Color> ringColors(
    BuildContext context, {
    bool onDarkOverlay = false,
  }) {
    final dark = ringIsDark(context, onDarkOverlay: onDarkOverlay);
    return dark
        ? const [yogaDark, medDark, stepsDark]
        : const [yogaLight, medLight, stepsLight];
  }

  static Color accent(
    BuildContext context, {
    bool onDarkOverlay = false,
  }) {
    final dark = ringIsDark(context, onDarkOverlay: onDarkOverlay);
    return dark ? accentDark : accentLight;
  }
}

class ActivityProgressRings extends StatefulWidget {
  const ActivityProgressRings({
    super.key,
    required this.size,
    required this.isDark,
    required this.centerColor,
    required this.colors,
    required this.progress,
    this.centerPercent,
    this.vivid = false,
  });

  final double size;
  final bool isDark;
  final Color centerColor;
  final List<Color> colors;
  final List<double> progress;
  final int? centerPercent;
  final bool vivid;

  @override
  State<ActivityProgressRings> createState() => _ActivityProgressRingsState();
}

class _ActivityProgressRingsState extends State<ActivityProgressRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late List<double> _from;
  late List<double> _to;

  @override
  void initState() {
    super.initState();
    _from = List<double>.filled(widget.progress.length, 0);
    _to = List<double>.from(widget.progress);
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant ActivityProgressRings oldWidget) {
    super.didUpdateWidget(oldWidget);
    var changed = false;
    for (var i = 0; i < widget.progress.length; i++) {
      if ((widget.progress[i] - _to[i]).abs() > 0.001) changed = true;
    }
    if (changed) {
      _from = _current();
      _to = List<double>.from(widget.progress);
      final bigDelta = _to.asMap().entries.any(
            (e) => (e.value - _from[e.key]).abs() > 0.08,
          );
      if (bigDelta) {
        _c.forward(from: 0);
      } else {
        _c.value = 1;
      }
    }
  }

  List<double> _current() {
    final t = Curves.easeOutCubic.transform(_c.value);
    return List<double>.generate(
      _to.length,
      (i) => _from[i] + (_to[i] - _from[i]) * t,
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(s, s),
                painter: ActivityProgressRingsPainter(
                  colors: widget.colors,
                  progress: _current(),
                  isDark: widget.isDark,
                  vivid: widget.vivid,
                ),
              ),
              if (widget.centerPercent != null)
                _RingCenterPercent(
                  percent: widget.centerPercent!,
                  size: s,
                  color: widget.centerColor,
                )
              else
                Icon(
                  Icons.self_improvement_rounded,
                  size: s * 0.24,
                  color: widget.centerColor,
                  shadows: widget.isDark || widget.vivid
                      ? [
                          Shadow(
                            color: widget.centerColor.withValues(alpha: 0.9),
                            blurRadius: 14,
                          ),
                        ]
                      : null,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RingCenterPercent extends StatelessWidget {
  const _RingCenterPercent({
    required this.percent,
    required this.size,
    required this.color,
  });

  final int percent;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final clamped = percent.clamp(0, 100);
  final mainSize = size * 0.22;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$clamped%',
          style: TextStyle(
            fontSize: mainSize.clamp(16.0, 24.0),
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: size * 0.02),
        Text(
          'today',
          style: TextStyle(
            fontSize: (size * 0.09).clamp(8.0, 11.0),
            fontWeight: FontWeight.w600,
            color: color,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class ActivityProgressRingsPainter extends CustomPainter {
  ActivityProgressRingsPainter({
    required this.colors,
    required this.progress,
    required this.isDark,
    this.vivid = false,
  });

  final List<Color> colors;
  final List<double> progress;
  final bool isDark;
  final bool vivid;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = size.width * 0.072;
    final gap = size.width * 0.05;
    final outerR = size.width / 2 - stroke / 2 - 3;

    final trackAlpha = vivid ? 0.32 : (isDark ? 0.16 : 0.14);
    final glow = vivid || isDark;

    final innerFree = outerR - 2 * (stroke + gap) - stroke / 2 - 4;
    if (!vivid) {
      canvas.drawCircle(
        center,
        innerFree,
        Paint()
          ..color = (isDark ? Colors.white : const Color(0xFF0F172A))
              .withValues(alpha: isDark ? 0.04 : 0.03),
      );
      canvas.drawCircle(
        center,
        innerFree,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = colors.last.withValues(alpha: isDark ? 0.18 : 0.14),
      );
    }

    for (var i = 0; i < colors.length; i++) {
      final r = outerR - i * (stroke + gap);
      final color = colors[i];
      final p = progress[i].clamp(0.0, 1.0);

      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = color.withValues(alpha: trackAlpha),
      );

      final sweep = 2 * math.pi * math.max(p, 0.02);
      final rect = Rect.fromCircle(center: center, radius: r);

      if (glow) {
        canvas.drawArc(
          rect,
          -math.pi / 2,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = stroke + (vivid ? 3 : 2)
            ..color = color.withValues(alpha: vivid ? 0.75 : 0.55)
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              vivid ? 8 : 6,
            ),
        );
      }

      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ActivityProgressRingsPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.vivid != vivid ||
      oldDelegate.isDark != isDark;
}