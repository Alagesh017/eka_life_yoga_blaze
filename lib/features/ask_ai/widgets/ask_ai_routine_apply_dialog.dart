import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../app/core/config/globals.dart';
import '../../../core/theme/app_colors.dart';
import '../../custom_routines/helpers/custom_routine_theme.dart';
import '../../custom_routines/widgets/day_chips_widget.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../helpers/ask_ai_day_prefs.dart';

/// Confirms replacing active routine / workout days (aligned with custom routine create).
class AskAiRoutineApplyDialog {
  AskAiRoutineApplyDialog._();

  /// Returns `true` = set routine (and sync days if needed), `false` = cancel, `null` = dismissed.
  static Future<bool?> confirm({
    required BuildContext context,
    required String routineName,
    required List<int> oldDays,
    required List<int> newDays,
    Map<String, dynamic>? suggestion,
  }) async {
    final hasActive = AskAiDayPrefs.hasActiveRoutine();
    final daysChanged = AskAiDayPrefs.shouldSyncDays(
      oldDays,
      newDays,
      suggestion: suggestion,
    );

    if (!hasActive && !daysChanged) {
      return _confirmSimple(context, routineName);
    }

    final currentRoutineName =
        Globals.sharedPreferences.getString('selectedRoutineName') ??
            'Current Routine';

    return showAppModalBottomSheet<bool>(
      context: context,
      backgroundColor: CustomRoutineTheme.cardSurface(context),
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (ctx) {
        return PopScope(
          canPop: false,
          child: BottomSheetSafeBody(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Material(
                color: CustomRoutineTheme.cardSurface(ctx),
                elevation: 2,
                borderRadius: BorderRadius.circular(16),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: hasActive
                                ? const [
                                    AppColors.teal700,
                                    AppColors.teal500,
                                  ]
                                : [
                                    AppColors.orange,
                                    AppColors.orange.withValues(alpha: 0.75),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          hasActive
                              ? Icons.fitness_center_rounded
                              : Icons.calendar_month_rounded,
                          size: 36,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        hasActive
                            ? 'Replace active routine?'
                            : 'Update workout days?',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: CustomRoutineTheme.headingText(ctx),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (hasActive) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.teal700.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.teal700.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Current active routine',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.teal700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currentRoutineName,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: HomeScreenTheme.bodyText(ctx),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Use "$routineName" as your active routine instead?',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            height: 1.45,
                            color: HomeScreenTheme.mutedText(ctx),
                          ),
                        ),
                      ] else ...[
                        Text(
                          'Your existing day preference is '
                          '${AskAiDayPrefs.dayCountLabel(oldDays.length)} '
                          '(${AskAiDayPrefs.formatDayNames(oldDays)}).',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            height: 1.45,
                            color: HomeScreenTheme.mutedText(ctx),
                          ),
                        ),
                      ],
                      if (daysChanged &&
                          (newDays.isNotEmpty ||
                              AskAiDayPrefs.routineDayCount(
                                      suggestion ?? const {}, newDays) >
                                  0)) ...[
                        const SizedBox(height: 12),
                        Text(
                          '"$routineName" is designed for '
                          '${AskAiDayPrefs.dayCountLabel(
                            newDays.isNotEmpty
                                ? newDays.length
                                : AskAiDayPrefs.routineDayCount(
                                    suggestion ?? const {},
                                    newDays,
                                  ),
                          )}'
                          '${newDays.isNotEmpty ? ' (${AskAiDayPrefs.formatDayNames(newDays)}).' : '.'}',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: HomeScreenTheme.bodyText(ctx),
                          ),
                        ),
                        if (oldDays.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            'Day preference changes',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.teal700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DayChipsWidget(
                                  dayIds: oldDays,
                                  label: 'Current',
                                  color: AppColors.grey600,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: AppColors.teal700,
                                ),
                              ),
                              Expanded(
                                child: DayChipsWidget(
                                  dayIds: newDays,
                                  label: 'New',
                                  color: AppColors.teal700,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          oldDays.isEmpty
                              ? 'Set your workout days to match this routine?'
                              : 'Replace your day preference so this routine fits '
                                  'your schedule (same as custom routine create).',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            height: 1.4,
                            color: HomeScreenTheme.mutedText(ctx),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          backgroundColor: AppColors.primaryButtonColor,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          hasActive
                              ? 'Replace & set as active'
                              : 'Replace & use routine',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<bool?> _confirmSimple(
    BuildContext context,
    String routineName,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Use $routineName?', style: GoogleFonts.poppins()),
        content: Text(
          'Set this as your active yoga routine?',
          style: GoogleFonts.poppins(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}