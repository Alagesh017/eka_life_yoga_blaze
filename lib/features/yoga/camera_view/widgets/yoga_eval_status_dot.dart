import 'package:flutter/material.dart';
import '../../yoga_calculation/calculation.dart';
import '../../../../styles/themes/app_colors.dart';

/// Bottom-corner dot: green = dart logic running, red = eval / load failed.
class YogaEvalStatusDot extends StatelessWidget {
  const YogaEvalStatusDot({super.key, this.alignment = Alignment.bottomRight});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Calculation.evalHealthy,
      builder: (context, healthy, _) {
        final color = healthy ? AppColors.green : AppColors.red;
        return Semantics(
          label: healthy ? 'Yoga AI active' : 'Yoga AI not reading',
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: AppColors.white, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.65),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
