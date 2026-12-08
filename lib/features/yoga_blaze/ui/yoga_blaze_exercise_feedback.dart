import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../yoga/yoga_sequence/yoga_sequence_runtime.dart';

/// Feedback row under the status card — mirrors legacy [CameraView] details.
class YogaBlazeExerciseFeedback {
  const YogaBlazeExerciseFeedback({
    required this.headline,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String headline;
  final String subtitle;
  final IconData icon;
  final Color color;

  static YogaBlazeExerciseFeedback resolve({
    required double accuracy,
    required int requiredSeconds,
  }) {
    final hold = Calculation.timer.isRunning
        ? Calculation.timer.elapsed.inSeconds
        : 0;
    final beyond = hold > requiredSeconds;

    if (YogaSequenceRuntime.isActiveSession) {
      final stepName = YogaSequenceRuntime.config
          .stepTitle(Calculation.currentPoseIndex);
      final stepLabel =
          'Step ${Calculation.currentPoseIndex + 1} of ${Calculation.totalSteps}';
      final seqMin = Calculation.sequenceGoodAccuracyMin;
      if (accuracy >= seqMin) {
        return YogaBlazeExerciseFeedback(
          headline: '$stepName · $stepLabel',
          subtitle: 'Good',
          icon: Icons.linear_scale_rounded,
          color: AppColors.green,
        );
      }
      if (accuracy >= seqMin - 25) {
        return YogaBlazeExerciseFeedback(
          headline: '$stepName · Almost there',
          subtitle: 'Approaching',
          icon: Icons.linear_scale_rounded,
          color: AppColors.orange,
        );
      }
      return YogaBlazeExerciseFeedback(
        headline: '$stepName · Adjust posture',
        subtitle: 'Fix Position',
        icon: Icons.linear_scale_rounded,
        color: AppColors.red,
      );
    }

    var headline = 'Align with the reference pose';
    var subtitle = 'Fix Position';
    IconData icon = Icons.sentiment_dissatisfied;
    Color color = AppColors.red;

    if (beyond && accuracy >= 65) {
      headline =
          '\u{1F31F} Holding strong! +${hold - requiredSeconds}s extra';
      subtitle = 'Excellent';
      icon = Icons.stars;
      color = AppColors.purple;
    } else if (accuracy >= 65) {
      headline = 'Great!';
      subtitle = 'Good';
      icon = Icons.favorite;
      color = AppColors.green;
    } else if (accuracy >= 45) {
      headline = 'Almost there';
      subtitle = 'Approaching';
      icon = Icons.self_improvement;
      color = AppColors.orange;
    }

    final annotationType = Calculation.annotationType;
    final annotationText = Calculation.annotation.trim();
    if (annotationType == 'false') {
      subtitle = Calculation.annotationLabel.trim().isNotEmpty
          ? Calculation.annotationLabel.trim()
          : 'Fix Position';
      icon = Icons.warning_amber_rounded;
      color = AppColors.red;
      if (annotationText.isNotEmpty) headline = annotationText;
    } else if (annotationType == 'good' && annotationText.isNotEmpty) {
      headline = annotationText;
    } else if (Calculation.res.trim().isNotEmpty) {
      headline = Calculation.res.trim();
    }

    return YogaBlazeExerciseFeedback(
      headline: headline,
      subtitle: subtitle,
      icon: icon,
      color: color,
    );
  }
}