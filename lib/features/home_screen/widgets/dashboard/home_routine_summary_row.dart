import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../view/helpers/routine_program_remaining_helper.dart';

/// Routine name + days left + change — below day strip on home.
class HomeRoutineSummaryRow extends StatelessWidget {
  const HomeRoutineSummaryRow({
    super.key,
    required this.loading,
    required this.hasRoutine,
    this.routineName,
    this.routineLevel,
    required this.onChange,
  });

  final bool loading;
  final bool hasRoutine;
  final String? routineName;
  final String? routineLevel;
  final VoidCallback onChange;

  static final _detailBase = GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  @override
  Widget build(BuildContext context) {
    final heading = HomeScreenTheme.headingText(context);
    final muted = HomeScreenTheme.mutedText(context);
    final isDark = HomeScreenTheme.isDark(context);

    final title = loading
        ? 'Loading routine…'
        : (hasRoutine && (routineName?.trim().isNotEmpty ?? false))
            ? routineName!.trim()
            : 'No routine selected';

    final daysLeft = RoutineProgramRemainingHelper.daysRemaining();
    final level = routineLevel?.trim();

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: heading,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                _RoutineDetailLine(
                  daysLeft: daysLeft,
                  hasRoutine: hasRoutine,
                  level: level,
                  muted: muted,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          TextButton(
            onPressed: loading ? null : onChange,
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor:
                  isDark ? Colors.white : AppColors.headingColor,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : AppColors.tealCyan.withValues(alpha: 0.12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: AppColors.tealCyan.withValues(alpha: isDark ? 0.35 : 0.45),
                ),
              ),
            ),
            child: Text(
              'Change',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineDetailLine extends StatelessWidget {
  const _RoutineDetailLine({
    required this.daysLeft,
    required this.hasRoutine,
    required this.muted,
    this.level,
  });

  final int? daysLeft;
  final bool hasRoutine;
  final Color muted;
  final String? level;

  @override
  Widget build(BuildContext context) {
    final highlight = GoogleFonts.poppins(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      color: AppColors.tealCyan,
      height: 1.3,
    );

    final children = <InlineSpan>[];

    if (daysLeft != null) {
      final unit = daysLeft == 1 ? 'day' : 'days';
      children.addAll([
        TextSpan(text: '$daysLeft', style: highlight),
        TextSpan(
          text: ' $unit left',
          style: HomeRoutineSummaryRow._detailBase.copyWith(
            color: AppColors.tealCyan,
            fontWeight: FontWeight.w600,
          ),
        ),
      ]);
    } else if (hasRoutine) {
      children.add(
        TextSpan(
          text: 'Program in progress',
          style: HomeRoutineSummaryRow._detailBase.copyWith(color: muted),
        ),
      );
    } else {
      children.add(
        TextSpan(
          text: 'Pick a routine to start',
          style: HomeRoutineSummaryRow._detailBase.copyWith(color: muted),
        ),
      );
    }

    if (level != null && level!.isNotEmpty) {
      if (children.isNotEmpty) {
        children.add(
          TextSpan(
            text: ' · ',
            style: HomeRoutineSummaryRow._detailBase.copyWith(color: muted),
          ),
        );
      }
      children.add(
        TextSpan(
          text: level,
          style: HomeRoutineSummaryRow._detailBase.copyWith(color: muted),
        ),
      );
    }

    if (children.isEmpty) return const SizedBox.shrink();

    return Text.rich(
      TextSpan(children: children),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}