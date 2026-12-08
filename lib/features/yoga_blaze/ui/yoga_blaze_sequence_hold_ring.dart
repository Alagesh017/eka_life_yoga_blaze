import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';

/// Sequence step / hold ring — matches legacy camera timer slot.
class YogaBlazeSequenceHoldRing extends StatelessWidget {
  const YogaBlazeSequenceHoldRing({
    super.key,
    required this.accuracy,
  });

  final double accuracy;

  @override
  Widget build(BuildContext context) {
    final total = Calculation.totalSteps > 1
        ? Calculation.totalSteps
        : YogaSequenceRuntime.sessionTotalSteps;
    final completed = YogaSequenceRuntime.stepAccuracies.length;
    final progress = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
    final holdingStep =
        Calculation.accuracy >= Calculation.sequenceGoodAccuracyMin;
    final holdProgress = Calculation.sequenceStepHoldProgress;
    final stepTitle = YogaSequenceRuntime.config
        .stepTitle(Calculation.currentPoseIndex);

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkTeal.withValues(alpha: 0.9),
            AppColors.teal900.withValues(alpha: 0.95),
          ],
        ),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 90,
            height: 90,
            child: CircularProgressIndicator(
              value: holdingStep ? holdProgress : progress,
              strokeWidth: 4,
              backgroundColor: AppColors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                holdingStep ? AppColors.orange : AppColors.green,
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                holdingStep
                    ? '${(YogaSequenceRuntime.secondsPerStepHold * (1 - holdProgress)).ceil()}s'
                    : '$completed/$total',
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Text(
                holdingStep ? 'hold' : '${accuracy.round()}%',
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                stepTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.65),
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}