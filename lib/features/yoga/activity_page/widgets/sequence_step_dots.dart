import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';
import '../helpers/sequence_activity_helpers.dart';
import '../helpers/activity_page_theme.dart';

/// Per-step rings: green/red by accuracy when completed; hollow when not done.
class SequenceStepDots extends StatelessWidget {
  const SequenceStepDots({
    super.key,
    required this.activity,
    this.ringSize = 40,
    this.showLabels = true,
  });

  final Map<String, dynamic> activity;
  final double ringSize;
  final bool showLabels;

  static const int _goodThreshold = 70;

  @override
  Widget build(BuildContext context) {
    final total = SequenceActivityHelpers.totalSteps(activity);
    if (total <= 0) return const SizedBox.shrink();

    final names = SequenceActivityHelpers.stepNames(activity);
    final byStep = SequenceActivityHelpers.accuracyByStepNumber(activity);
    final muted = ActivityPageTheme.mutedText(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StepAccuracyRing(
                  stepNumber: i + 1,
                  accuracy: byStep[i + 1],
                  size: ringSize,
                ),
                if (showLabels) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: ringSize + 8,
                    child: Text(
                      i < names.length ? names[i] : 'Step ${i + 1}',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                        color: byStep.containsKey(i + 1)
                            ? (byStep[i + 1]! >= _goodThreshold
                                ? AppColors.green
                                : AppColors.red)
                            : muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StepAccuracyRing extends StatelessWidget {
  const _StepAccuracyRing({
    required this.stepNumber,
    required this.accuracy,
    required this.size,
  });

  final int stepNumber;
  final int? accuracy;
  final double size;

  @override
  Widget build(BuildContext context) {
    final done = accuracy != null;
    final good = done && accuracy! >= SequenceStepDots._goodThreshold;
    final color = !done
        ? AppColors.grey400
        : good
            ? AppColors.green
            : AppColors.red;

    if (!done) {
      return Semantics(
        label: 'Step $stepNumber not completed',
        child: Icon(Icons.circle_outlined, size: size * 0.55, color: color),
      );
    }

    final pct = accuracy!.clamp(0, 100);
    return Semantics(
      label: 'Step $stepNumber $pct percent',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: pct / 100,
              strokeWidth: 3,
              backgroundColor: color.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
            Text(
              '$pct%',
              style: GoogleFonts.poppins(
                fontSize: size * 0.26,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
