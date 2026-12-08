// lib/features/educer_yoga/home/widgets/dialogs/partial_completion_dialog.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../styles/themes/app_colors.dart';

class PartialCompletionDialog extends StatelessWidget {
  final int achievedSeconds;
  final int requiredSeconds;
  final VoidCallback onRetry;
  final VoidCallback onContinue;

  const PartialCompletionDialog({
    super.key,
    required this.achievedSeconds,
    required this.requiredSeconds,
    required this.onRetry,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (achievedSeconds / requiredSeconds * 100).toInt();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppColors.orange, size: 28),
          const SizedBox(width: 12),
          Text(
            'Partial Completion',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.orange,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You did ${achievedSeconds}s but ${requiredSeconds}s was needed.',
            style: GoogleFonts.poppins(fontSize: 15),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 12,
              backgroundColor: AppColors.grey300,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.orange),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percentage% completed',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.grey600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.lightblue.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline,
                    color: AppColors.darkTeal, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Good progress! Try again to complete fully.',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.darkTeal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onContinue,
          child: Text(
            'Continue',
            style: GoogleFonts.poppins(
              color: AppColors.grey600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton.icon(
          onPressed: onRetry,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.orange,
            foregroundColor: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          icon: const Icon(Icons.refresh, size: 18),
          label: Text(
            'Retry',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
