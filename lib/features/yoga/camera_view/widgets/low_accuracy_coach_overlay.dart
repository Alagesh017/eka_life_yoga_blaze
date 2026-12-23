import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';

/// Red alert: exactly **three** blinks, then [onFinished].
class LowAccuracyCoachOverlay extends StatefulWidget {
  const LowAccuracyCoachOverlay({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  State<LowAccuracyCoachOverlay> createState() =>
      _LowAccuracyCoachOverlayState();
}

class _LowAccuracyCoachOverlayState extends State<LowAccuracyCoachOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink;
  bool _completed = false;

  static const int _blinks = 3;
  static const Duration _halfBlink = Duration(milliseconds: 320);

  @override
  void initState() {
    super.initState();
    _blink = AnimationController(vsync: this, duration: _halfBlink);
    WidgetsBinding.instance.addPostFrameCallback((_) => _runBlinkCycle());
  }

  Future<void> _runBlinkCycle() async {
    for (var i = 0; i < _blinks; i++) {
      if (!mounted) return;
      await _blink.forward(from: 0);
      if (!mounted) return;
      await _blink.reverse(from: 1);
    }
    if (!mounted || _completed) return;
    _completed = true;
    widget.onFinished?.call();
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
          final borderAlpha = 0.55 + (0.4 * t);
          final glowBlur = 10.0 + (14 * t);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.red.withValues(alpha: borderAlpha),
                      width: 5,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.red.withValues(alpha: 0.45 * t),
                        blurRadius: glowBlur,
                        spreadRadius: 3,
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
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: AppColors.red.withValues(alpha: 0.65 + 0.3 * t),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 22,
                          color: AppColors.red.withValues(alpha: 0.85 + 0.15 * t),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Adjust your pose',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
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
    final strong = 0.28 + (0.32 * t);
    final soft = 0.08 + (0.12 * t);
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