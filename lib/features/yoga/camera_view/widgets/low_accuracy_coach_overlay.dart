import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';

/// Full-screen reference pose with a soft, blended pulsing red glow
/// (0–50% coach bursts).
class LowAccuracyCoachOverlay extends StatefulWidget {
  const LowAccuracyCoachOverlay({
    super.key,
    required this.poseImage,
  });

  final Widget poseImage;

  @override
  State<LowAccuracyCoachOverlay> createState() =>
      _LowAccuracyCoachOverlayState();
}

class _LowAccuracyCoachOverlayState extends State<LowAccuracyCoachOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink;

  @override
  void initState() {
    super.initState();
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Same layout as the original (known to work).
        ColoredBox(
          color: AppColors.black.withValues(alpha: 0.55),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 140),
              child: widget.poseImage,
            ),
          ),
        ),

        // Soft blended red glow around the screen edges.
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _blink,
              builder: (context, child) {
                final t = Curves.easeInOut.transform(_blink.value);
                final strong = 0.35 + (0.30 * t);
                final soft = 0.10 + (0.12 * t);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Radial vignette: transparent centre -> red edges.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          radius: 1.0,
                          colors: [
                            AppColors.red.withValues(alpha: 0.0),
                            AppColors.red.withValues(alpha: 0.0),
                            AppColors.red.withValues(alpha: soft),
                            AppColors.red.withValues(alpha: strong),
                          ],
                          stops: const [0.0, 0.6, 0.85, 1.0],
                        ),
                      ),
                    ),
                    // Soft gradient strips on each edge (smooth, no hard line).
                    _edge(Alignment.topCenter, Alignment.bottomCenter,
                        strong, top: true),
                    _edge(Alignment.bottomCenter, Alignment.topCenter,
                        strong, bottom: true),
                    _edge(Alignment.centerLeft, Alignment.centerRight,
                        strong, left: true),
                    _edge(Alignment.centerRight, Alignment.centerLeft,
                        strong, right: true),
                  ],
                );
              },
            ),
          ),
        ),

        // Small warning pill (no layout impact on the pose).
        Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: AnimatedBuilder(
                animation: _blink,
                builder: (context, child) {
                  final t = Curves.easeInOut.transform(_blink.value);
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: AppColors.red.withValues(alpha: 0.5 + 0.3 * t),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.red.withValues(alpha: 0.25 * t),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: AppColors.red.withValues(alpha: 0.7 + 0.3 * t),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Match the pose',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _edge(
    Alignment begin,
    Alignment end,
    double alpha, {
    bool top = false,
    bool bottom = false,
    bool left = false,
    bool right = false,
  }) {
    const size = 70.0;
    return Positioned(
      top: (top || left || right) ? 0 : null,
      bottom: (bottom || left || right) ? 0 : null,
      left: (left || top || bottom) ? 0 : null,
      right: (right || top || bottom) ? 0 : null,
      width: (left || right) ? size : null,
      height: (top || bottom) ? size : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: end,
            colors: [
              AppColors.red.withValues(alpha: alpha * 0.8),
              AppColors.red.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}