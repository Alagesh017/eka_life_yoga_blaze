import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../app/core/config/globals.dart';
import '../../../core/theme/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';

/// Warns when applying a suggestion replaces an existing selected routine.
abstract final class AskAiReplaceRoutineDialog {
  AskAiReplaceRoutineDialog._();

  static int? _currentRoutineId() {
    return Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id');
  }

  static bool shouldPrompt(int newRoutineId) {
    final current = _currentRoutineId();
    if (current == null || current <= 0) return false;
    return current != newRoutineId;
  }

  static Future<bool> show({
    required BuildContext context,
    required String newRoutineName,
    required int newRoutineId,
  }) async {
    if (!shouldPrompt(newRoutineId)) return true;

    final currentName =
        Globals.sharedPreferences.getString('selectedRoutineName') ??
            'your current routine';

    final result = await showAppModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final surface = HomeScreenTheme.cardSurface(ctx);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            16 + MediaQuery.viewPaddingOf(ctx).bottom,
          ),
          child: Material(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        color: AppColors.teal700,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Change routine?',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: HomeScreenTheme.headingText(ctx),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You are on «$currentName». Applying «$newRoutineName» '
                    'will replace it. Next you will pick workout days and '
                    'program length.',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      height: 1.45,
                      color: HomeScreenTheme.bodyText(ctx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.orange.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'This will replace your current selection.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.deepIndigo,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryButtonColor,
                            foregroundColor: AppColors.white,
                          ),
                          child: const Text('Continue'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    return result == true;
  }
}