import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../app/core/config/globals.dart';
import '../../../core/theme/app_colors.dart';
import '../../custom_routines/widgets/day_chips_widget.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../helpers/ask_ai_day_prefs.dart';

enum AskAiRoutineApplyResult {
  cancelled,
  /// Apply routine and replace workout-day preference with the routine schedule.
  applyWithDaySync,
  /// Open custom routine builder (user keeps or sets days manually).
  createCustom,
}

/// Confirms replacing workout days when AI routine schedule ≠ user preference.
class AskAiRoutineApplyDialog {
  AskAiRoutineApplyDialog._();

  static int _targetCount(
    List<int> newDays,
    Map<String, dynamic>? suggestion,
  ) {
    if (newDays.isNotEmpty) return newDays.length;
    if (suggestion != null) {
      final c = AskAiDayPrefs.routineDayCount(suggestion, newDays);
      if (c > 0) return c;
    }
    return 0;
  }

  /// Bottom sheet when preferred days and routine schedule differ.
  static Future<AskAiRoutineApplyResult> showDayMismatch({
    required BuildContext context,
    required String routineName,
    required List<int> oldDays,
    required List<int> newDays,
    Map<String, dynamic>? suggestion,
  }) {
    final targetCount = _targetCount(newDays, suggestion);
    final currentCount = oldDays.length;
    final currentRoutineName =
        Globals.sharedPreferences.getString('selectedRoutineName');

    return showAppModalBottomSheet<AskAiRoutineApplyResult>(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      isScrollControlled: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return BottomSheetSafeBody(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Material(
              color: HomeScreenTheme.cardSurface(ctx),
              elevation: 8,
              shadowColor: Colors.black26,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: cs.outlineVariant.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.teal700,
                                  AppColors.tealCyan,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              color: AppColors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Schedule adjustment',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: HomeScreenTheme.headingText(ctx),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (newDays.isNotEmpty) ...[
                        Text(
                          'This routine includes yoga on',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: HomeScreenTheme.mutedText(ctx),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AskAiDayPrefs.formatDayNames(newDays),
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: HomeScreenTheme.headingText(ctx),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        '"$routineName" is built for '
                        '${AskAiDayPrefs.dayCountLabel(targetCount > 0 ? targetCount : newDays.length)}'
                        ' per week. Your saved preference is '
                        '${AskAiDayPrefs.dayCountLabel(currentCount)}'
                        '${oldDays.isNotEmpty ? ' (${AskAiDayPrefs.formatDayNames(oldDays)}).' : '.'}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          height: 1.5,
                          color: HomeScreenTheme.bodyText(ctx),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'To use this routine as-is, we will replace your workout-day '
                        'preference (same as when you create a custom routine). '
                        'Routines run on that weekly plan until you change routine or days again.',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          height: 1.45,
                          color: HomeScreenTheme.mutedText(ctx),
                        ),
                      ),
                      if (currentRoutineName != null &&
                          currentRoutineName.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.teal700.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.teal700.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.swap_horiz_rounded,
                                color: AppColors.teal700,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Active routine: $currentRoutineName → $routineName',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (oldDays.isNotEmpty || newDays.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Day preference',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.teal700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: DayChipsWidget(
                                dayIds: oldDays,
                                label:
                                    'Your ${AskAiDayPrefs.dayCountLabel(currentCount)}',
                                color: AppColors.grey600,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 28, left: 6, right: 6),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                color: AppColors.teal700.withValues(alpha: 0.8),
                                size: 20,
                              ),
                            ),
                            Expanded(
                              child: DayChipsWidget(
                                dayIds: newDays,
                                label: targetCount > 0
                                    ? 'Routine ${AskAiDayPrefs.dayCountLabel(targetCount)}'
                                    : 'Routine days',
                                color: AppColors.teal700,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(
                          AskAiRoutineApplyResult.applyWithDaySync,
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 52),
                          backgroundColor: AppColors.primaryButtonColor,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: Text(
                          targetCount > 0
                              ? 'Use ${AskAiDayPrefs.dayCountLabel(targetCount)} & apply routine'
                              : 'Apply routine & update days',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(
                          AskAiRoutineApplyResult.createCustom,
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          foregroundColor: AppColors.teal700,
                        ),
                        icon: const Icon(Icons.tune_rounded),
                        label: Text(
                          'Keep my ${AskAiDayPrefs.dayCountLabel(currentCount)} — build custom routine',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(
                          AskAiRoutineApplyResult.cancelled,
                        ),
                        child: Text(
                          'Not now',
                          style: GoogleFonts.poppins(
                            color: HomeScreenTheme.mutedText(ctx),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ).then((v) => v ?? AskAiRoutineApplyResult.cancelled);
  }
}