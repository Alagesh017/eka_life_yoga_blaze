import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';

class RoutineSelectionHeader extends StatelessWidget {
  final bool loadingPrefs;
  final int? selectedRoutineId;
  final String? selectedRoutineName;
  final String? selectedRoutineLevel;
  final VoidCallback onChangeRoutine;
  final bool programLocked;

  const RoutineSelectionHeader({
    super.key,
    required this.loadingPrefs,
    required this.selectedRoutineId,
    required this.selectedRoutineName,
    required this.selectedRoutineLevel,
    required this.onChangeRoutine,
    this.programLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget? levelChip() {
      final level = selectedRoutineLevel?.trim();
      if (level == null || level.isEmpty) return null;
      return Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primaryColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border:
              Border.all(color: AppColors.primaryColor.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.flag_rounded,
                size: 14, color: AppColors.primaryColor),
            const SizedBox(width: 6),
            Text(
              level[0].toUpperCase() + level.substring(1),
              style: GoogleFonts.poppins(
                color: AppColors.primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: (loadingPrefs && (selectedRoutineId != null && selectedRoutineId! > 0))
                ? Shimmer.fromColors(
                    baseColor: HomeScreenTheme.shimmerBase(context),
                    highlightColor: HomeScreenTheme.shimmerHighlight(context),
                    period: const Duration(milliseconds: 1200),
                    child: Container(
                      width: 140,
                      height: 16,
                      decoration: BoxDecoration(
                        color: HomeScreenTheme.shimmerBase(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  )
                : Text(
                    (selectedRoutineName != null && selectedRoutineName!.isNotEmpty)
                        ? selectedRoutineName!
                        : ((selectedRoutineId != null && selectedRoutineId! > 0)
                            ? 'Your yoga program'
                            : 'No routine selected'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: HomeScreenTheme.primaryText(context),
                    ),
                  ),
          ),
          if (!loadingPrefs && (selectedRoutineLevel?.isNotEmpty ?? false)) levelChip()!,
          if (programLocked)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Tooltip(
                message: 'Routine is set by your organisation',
                child: Icon(
                  Icons.lock_outline,
                  size: 20,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            )
          else
          OutlinedButton.icon(
            onPressed: onChangeRoutine,
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: Text((selectedRoutineId ?? 0) > 0 ? 'Change' : 'Select'),
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              side: const BorderSide(color: AppColors.primaryColor),
              foregroundColor: AppColors.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
