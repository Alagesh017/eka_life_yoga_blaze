// lib/features/educer_yoga/home/widgets/dialogs/cycle_complete_dialog.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../styles/themes/app_colors.dart';

class CycleCompleteDialog extends StatelessWidget {
  final int cycleNumber;
  final int totalPoses;
  final VoidCallback onLater;
  final VoidCallback onStartNew;

  const CycleCompleteDialog({
    super.key,
    required this.cycleNumber,
    required this.totalPoses,
    required this.onLater,
    required this.onStartNew,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Column(
        children: [
          const Icon(
            Icons.celebration_rounded,
            color: AppColors.green,
            size: 64,
          ),
          const SizedBox(height: 12),
          Text(
            'Cycle $cycleNumber Complete!',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.green,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Congratulations! 🎉',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'You completed all $totalPoses poses in this cycle.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 14),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.green.withValues(alpha: 0.2),
                  AppColors.green.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.green.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Text(
              'Do you want to do this routine again?',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.darkTeal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        TextButton.icon(
          onPressed: onLater,
          icon: const Icon(Icons.schedule, size: 18),
          label: Text(
            'Later',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton.icon(
          onPressed: onStartNew,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: AppColors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          icon: const Icon(Icons.play_arrow, size: 20),
          label: Text(
            'Start Cycle ${cycleNumber + 1}',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
