import 'package:flutter/material.dart';

import '../../../styles/themes/app_colors.dart';

/// Legacy [CameraView._showRoutineCompleteDialog] parity.
Future<void> showYogaRoutineCompleteDialog(
  BuildContext context, {
  required int poseCount,
  required int totalSets,
  required VoidCallback onPracticeAgain,
  required VoidCallback onContinue,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.check_circle_rounded, color: AppColors.green, size: 32),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Routine completed successfully',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Great work! You finished every pose in this routine.',
            style: TextStyle(fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 12),
          Text(
            '$poseCount poses × $totalSets sets',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Next, choose which routine you want to practice on the home screen.',
            style: TextStyle(fontSize: 13, color: AppColors.grey600),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            onPracticeAgain();
          },
          child: const Text('Practice again'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            onContinue();
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
          ),
          child: const Text('Continue'),
        ),
      ],
    ),
  );
}
