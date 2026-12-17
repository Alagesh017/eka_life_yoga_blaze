import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';

/// Asks how many calendar days the user will follow this routine (7–365).
/// Returns null if cancelled.
Future<int?> showRoutineProgramDurationDialog(
  BuildContext context, {
  String? weeklyScheduleNote,
}) async {
  const minDays = 7;
  const maxDays = 365;
  var days = 30;

  return showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Program length',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How many days will you follow this routine? When the period ends, '
                  'you\'ll choose a new routine.',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.grey600,
                    height: 1.4,
                  ),
                ),
                if (weeklyScheduleNote != null &&
                    weeklyScheduleNote.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primaryColor.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Text(
                      weeklyScheduleNote,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  '$days days',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryColor,
                  ),
                ),
                Slider(
                  value: days.toDouble(),
                  min: minDays.toDouble(),
                  max: maxDays.toDouble(),
                  divisions: maxDays - minDays,
                  label: '$days',
                  activeColor: AppColors.primaryColor,
                  onChanged: (v) => setState(() => days = v.round()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$minDays', style: GoogleFonts.poppins(fontSize: 11)),
                    Text('$maxDays', style: GoogleFonts.poppins(fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [7, 14, 30, 60, 90, 180, 365].map((preset) {
                    final selected = days == preset;
                    return ChoiceChip(
                      label: Text('$preset d'),
                      selected: selected,
                      onSelected: (_) => setState(() => days = preset),
                      selectedColor: AppColors.primaryColor.withValues(alpha: 0.2),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(days),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryButtonColor,
                  foregroundColor: AppColors.white,
                ),
                child: const Text('Continue'),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Inclusive calendar window: day 1 = today, day N ends on today + (N - 1).
Map<String, String> routineProgramDatesFromDays(int programDays) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final end = start.add(Duration(days: programDays - 1));
  String fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
  return {'start_date': fmt(start), 'end_date': fmt(end)};
}
