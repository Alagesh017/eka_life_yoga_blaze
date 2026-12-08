import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import 'day_chips_widget.dart';

/// Dialog shown after routine creation to select if it should be set as active
class SelectRoutineDialog extends StatelessWidget {
  final bool hasSelectedRoutine;
  final String selectedRoutineName;
  final bool daysChanged;
  final List<int> oldDays;
  final List<int> newDays;

  const SelectRoutineDialog({
    super.key,
    required this.hasSelectedRoutine,
    required this.selectedRoutineName,
    required this.daysChanged,
    required this.oldDays,
    required this.newDays,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        // Prevent back button from dismissing the dialog
        if (!didPop) {
          return;
        }
      },
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Material(
            color: cs.surface,
            elevation: 2,
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.teal700, AppColors.teal500],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.check_circle_outline,
                          size: 36,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Routine Created!',
                        style: GoogleFonts.lato(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (!hasSelectedRoutine) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.orange.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline,
                                  color: AppColors.orange, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'You don\'t have any active routine',
                                  style: GoogleFonts.lato(
                                    fontSize: 13,
                                    color:
                                        AppColors.orange.withValues(alpha: 0.9),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Would you like to set this as your active routine?',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            color: cs.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.teal700.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                    AppColors.teal700.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.fitness_center,
                                      color: AppColors.teal700, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Current Active Routine',
                                    style: GoogleFonts.lato(
                                      fontSize: 13,
                                      color: AppColors.teal700,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                selectedRoutineName,
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  color: cs.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (daysChanged && oldDays.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Divider(
                                    height: 1,
                                    color: AppColors.teal700
                                        .withValues(alpha: 0.2)),
                                const SizedBox(height: 8),
                                Text(
                                  'Day Preference Changes:',
                                  style: GoogleFonts.lato(
                                    fontSize: 12,
                                    color: AppColors.teal700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DayChipsWidget(
                                          dayIds: oldDays,
                                          label: 'Old',
                                          color: AppColors.grey),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 8),
                                      child: Icon(Icons.arrow_forward,
                                          size: 16, color: AppColors.teal700),
                                    ),
                                    Expanded(
                                      child: DayChipsWidget(
                                          dayIds: newDays,
                                          label: 'New',
                                          color: AppColors.teal700),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Would you like to replace it with this new routine?',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            color: cs.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryButtonColor,
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        icon: const Icon(Icons.play_arrow),
                        label: Text(hasSelectedRoutine
                            ? 'Replace & Set as Active'
                            : 'Set as Active Routine'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        icon: const Icon(Icons.bookmark_outline),
                        label: Text(hasSelectedRoutine
                            ? 'Keep Current & View All'
                            : 'Save for Later'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
