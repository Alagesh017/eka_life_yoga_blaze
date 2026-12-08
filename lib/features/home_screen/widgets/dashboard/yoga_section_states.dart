import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';

class YogaSectionLoadingState extends StatelessWidget {
  const YogaSectionLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              'Loading yogas...',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: HomeScreenTheme.secondaryText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when a routine is active but the weekday selected on the strip
/// has no mapped session (e.g. 4-day Mon–Thu plan on a Friday).
class YogaSectionRestDayState extends StatelessWidget {
  const YogaSectionRestDayState({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: HomeScreenTheme.accentSurface(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primaryColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.event_busy_outlined,
                  size: 48,
                  color: AppColors.primaryColor.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 12),
                Text(
                  'No session this weekday',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'This routine only includes certain weekdays. Pick a day that has poses in your plan, or wait for your next scheduled day.',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: HomeScreenTheme.secondaryText(context),
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class YogaSectionEmptyState extends StatelessWidget {
  final bool hasRoutine;

  const YogaSectionEmptyState({
    super.key,
    required this.hasRoutine,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: HomeScreenTheme.accentSurface(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primaryColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  !hasRoutine
                      ? Icons.assignment_outlined
                      : Icons.calendar_today_outlined,
                  size: 48,
                  color: AppColors.primaryColor.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 12),
                Text(
                  !hasRoutine ? 'No Routine Selected' : 'Pick a Day',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  !hasRoutine
                      ? 'Select a routine from the pop up modal by clicking select.'
                      : 'Choose a day from the calendar to view its yogas.',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: HomeScreenTheme.secondaryText(context),
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
