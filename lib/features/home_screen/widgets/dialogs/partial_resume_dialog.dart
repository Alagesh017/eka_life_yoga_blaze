import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/routine_today_progress_helper.dart';

/// Shown before a partial pose "Continue" attempt (limited per day via .env).
class PartialResumeDialog extends StatelessWidget {
  final PoseDayProgressSummary summary;
  final String poseName;

  const PartialResumeDialog({
    super.key,
    required this.summary,
    required this.poseName,
  });

  static Future<bool> show(
    BuildContext context, {
    required String poseName,
    required PoseDayProgressSummary summary,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PartialResumeDialog(
        poseName: poseName,
        summary: summary,
      ),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Theme-aware colors (fixed black90/black60 were invisible on dark).
    final primaryText = theme.colorScheme.onSurface;
    final secondaryText = theme.colorScheme.onSurface.withValues(alpha: 0.7);
    final dialogBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final tealAccent = isDark ? AppColors.teal600.withValues(alpha: 1) : AppColors.teal600;

    final timePct = summary.timePercent.round();
    final accuracy = summary.accuracyPercent?.round();

    return AlertDialog(
      backgroundColor: dialogBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.play_circle_outline,
                color: AppColors.orange, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Continue session?',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: primaryText,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            poseName,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: primaryText,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            summary.partialContinueAttemptsRemaining <= 1
                ? 'You left this pose incomplete earlier today. This is your last continue try for today.'
                : 'You left this pose incomplete earlier today. '
                    'You have ${summary.partialContinueAttemptsRemaining} continue '
                    'tries left today.',
            style: GoogleFonts.poppins(
              fontSize: 13,
              height: 1.45,
              color: secondaryText,
            ),
          ),
          const SizedBox(height: 16),
          _metricRow(
            label: 'Hold progress',
            value: '$timePct%',
            progress: summary.timePercent / 100,
            color: AppColors.orange,
            labelColor: secondaryText,
          ),
          if (accuracy != null) ...[
            const SizedBox(height: 12),
            _metricRow(
              label: 'Best accuracy',
              value: '$accuracy%',
              progress: (accuracy / 100).clamp(0.0, 1.0),
              color: tealAccent,
              labelColor: secondaryText,
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Sets: ${summary.setsCompleted}/${summary.setsRequired} · '
            '${summary.achievedSecondsTotal}s / ${summary.requiredSecondsTotal}s',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: secondaryText,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Not now',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : AppColors.teal600,
            ),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryButtonColor,
            foregroundColor: AppColors.white,
          ),
          child: Text(
            'Continue once',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _metricRow({
    required String label,
    required String value,
    required double progress,
    required Color color,
    required Color labelColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: labelColor,
                ),
              ),
            ),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}