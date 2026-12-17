import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';

/// Pulsing red border warning when form accuracy is low (no center image).
class LowAccuracyCoachOverlay extends StatefulWidget {
  const LowAccuracyCoachOverlay({super.key});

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
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _blink,
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_blink.value);
          final borderAlpha = 0.45 + (0.45 * t);
          final glowBlur = 8.0 + (12 * t);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.red.withValues(alpha: borderAlpha),
                      width: 4,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.red.withValues(alpha: 0.35 * t),
                        blurRadius: glowBlur,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
              _edgeGlow(t),
              Positioned(
                top: MediaQuery.of(context).padding.top + 16,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: AppColors.red.withValues(alpha: 0.5 + 0.3 * t),
                      ),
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
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _edgeGlow(double t) {
    final strong = 0.22 + (0.28 * t);
    final soft = 0.06 + (0.10 * t);
    return Stack(
      fit: StackFit.expand,
      children: [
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
              stops: const [0.0, 0.55, 0.82, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}