import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';

/// Current yoga program + change / select action (above the day carousel).
class HomeRoutineStrip extends StatelessWidget {
  const HomeRoutineStrip({
    super.key,
    required this.loading,
    required this.hasRoutine,
    this.routineName,
    this.routineLevel,
    required this.onChangeRoutine,
    this.programLocked = false,
  });

  final bool loading;
  final bool hasRoutine;
  final String? routineName;
  final String? routineLevel;
  final VoidCallback onChangeRoutine;
  final bool programLocked;

  @override
  Widget build(BuildContext context) {
    final dark = HomeScreenTheme.isDark(context);
    final title = _routineTitle();
    final showLevel =
        !loading && hasRoutine && (routineLevel?.trim().isNotEmpty ?? false);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: HomeScreenTheme.cardSurface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.fromBorderSide(
              HomeScreenTheme.lightThemeCardBorder(context),
            ),
            boxShadow: dark
                ? null
                : [
                    BoxShadow(
                      color: AppColors.deepIndigo.withValues(alpha: 0.07),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _leadingIcon(context),
              const SizedBox(width: 14),
              Expanded(
                child: loading && hasRoutine
                    ? Shimmer.fromColors(
                        baseColor: HomeScreenTheme.shimmerBase(context),
                        highlightColor:
                            HomeScreenTheme.shimmerHighlight(context),
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: HomeScreenTheme.shimmerBase(context),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR PROGRAM',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: HomeScreenTheme.mutedText(context),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              color: HomeScreenTheme.headingText(context),
                            ),
                          ),
                          if (showLevel) ...[
                            const SizedBox(height: 6),
                            _levelChip(),
                          ],
                        ],
                      ),
              ),
              const SizedBox(width: 8),
              _trailingAction(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _leadingIcon(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: hasRoutine
            ? const LinearGradient(
                colors: [AppColors.lavenderPurple, AppColors.tealCyan],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: hasRoutine ? null : HomeScreenTheme.elevatedSurface(context),
        border: hasRoutine ? null : Border.all(color: AppColors.borderLight),
      ),
      child: Icon(
        hasRoutine
            ? Icons.self_improvement_rounded
            : Icons.add_circle_outline_rounded,
        color: hasRoutine ? AppColors.white : AppColors.primaryColor,
        size: 26,
      ),
    );
  }

  Widget _levelChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primaryColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded,
              size: 13, color: AppColors.primaryColor),
          const SizedBox(width: 3),
          Text(
            _formatLevel(routineLevel!),
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _trailingAction(BuildContext context) {
    if (programLocked) {
      return Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: HomeScreenTheme.elevatedSurface(context),
        ),
        child: Icon(
          Icons.lock_outline_rounded,
          size: 18,
          color: HomeScreenTheme.mutedText(context),
        ),
      );
    }

    return InkWell(
      onTap: onChangeRoutine,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryColor.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasRoutine ? 'Change' : 'Select',
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryColor,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  String _routineTitle() {
    if (!hasRoutine) return 'No program selected yet';
    final name = routineName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return 'Your yoga program';
  }

  String _formatLevel(String level) {
    final t = level.trim();
    if (t.isEmpty) return t;
    return '${t[0].toUpperCase()}${t.substring(1)} level';
  }
}