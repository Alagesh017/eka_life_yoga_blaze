import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../styles/themes/app_colors.dart';

class RoutineHeaderBar extends StatelessWidget {
  final bool loading;
  final String? routineName;
  final String? routineLevel;
  final bool hasRoutine;
  final VoidCallback onChangePressed;

  const RoutineHeaderBar({
    super.key,
    required this.loading,
    required this.routineName,
    required this.routineLevel,
    required this.hasRoutine,
    required this.onChangePressed,
  });

  @override
  Widget build(BuildContext context) {
    Widget? levelChip() {
      final level = routineLevel?.trim();
      if (level == null || level.isEmpty) return null;
      final text = level[0].toUpperCase() + level.substring(1);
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
              text,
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
            child: loading
                ? const Row(
                    children: [
                      SizedBox(
                        width: 140,
                        height: 8,
                        child: LinearProgressIndicator(minHeight: 8),
                      ),
                    ],
                  )
                : Tooltip(
                    message: (routineName != null && routineName!.isNotEmpty)
                        ? routineName!
                        : 'No routine selected',
                    child: Semantics(
                      label: (routineName != null && routineName!.isNotEmpty)
                          ? 'Displaying routine ${routineName!}'
                          : 'No routine selected',
                      child: Text(
                        (routineName != null && routineName!.isNotEmpty)
                            ? routineName!
                            : 'No routine selected',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.black.withValues(alpha: 0.82),
                        ),
                      ),
                    ),
                  ),
          ),
          if (!loading && (routineLevel?.isNotEmpty ?? false)) levelChip()!,
          OutlinedButton.icon(
            onPressed: onChangePressed,
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: Text(hasRoutine ? 'Change' : 'Select'),
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              side: const BorderSide(color: AppColors.primaryColor),
              foregroundColor: AppColors.primaryColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}
