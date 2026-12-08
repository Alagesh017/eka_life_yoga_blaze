import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../helpers/custom_routine_theme.dart';

/// Shown when the user opens a day tab that has no poses yet, but earlier days do.
class CopyDayYogaSuggestionDialog extends StatelessWidget {
  final SelectDaysEntity targetDay;
  final List<({SelectDaysEntity day, int poseCount})> sourceDays;

  const CopyDayYogaSuggestionDialog({
    super.key,
    required this.targetDay,
    required this.sourceDays,
  });

  static Future<int?> show(
    BuildContext context, {
    required SelectDaysEntity targetDay,
    required List<({SelectDaysEntity day, int poseCount})> sourceDays,
  }) {
    return showDialog<int>(
      context: context,
      barrierDismissible: true,
      builder: (_) => CopyDayYogaSuggestionDialog(
        targetDay: targetDay,
        sourceDays: sourceDays,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = CustomRoutineTheme.primaryTeal(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Use same yoga as another day?',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${targetDay.dayName} has no poses yet. You can copy from a day you already set up, or add poses manually.',
              style: GoogleFonts.poppins(
                fontSize: 14,
                height: 1.45,
                color: CustomRoutineTheme.mutedText(context),
              ),
            ),
            const SizedBox(height: 16),
            ...sourceDays.map((entry) {
              final d = entry.day;
              final label = d.id == sourceDays.first.day.id &&
                      sourceDays.length > 1
                  ? 'Follow ${d.dayName} (first day)'
                  : 'Follow ${d.dayName}';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(d.id),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  label: Text(
                    '$label · ${entry.poseCount} pose${entry.poseCount == 1 ? '' : 's'}',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 12,
                    ),
                    alignment: Alignment.centerLeft,
                  ),
                ),
              );
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            'Pick poses manually',
            style: GoogleFonts.poppins(
              color: AppColors.grey600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
