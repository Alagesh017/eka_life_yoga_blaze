// lib/features/select_dates_page/widgets/selection_summary_card.dart
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class SelectionSummaryCard extends StatelessWidget {
  const SelectionSummaryCard({
    super.key,
    required this.cs,
    required this.isDark,
    required this.selectedCount,
    required this.teal600,
    required this.teal700,
    required this.countFontSize,
    required this.labelFontSize,
    required this.outerRadius,
    required this.padH,
    required this.padV,
  });

  final ColorScheme cs;
  final bool isDark;
  final int selectedCount;
  final Color teal600;
  final Color teal700;

  final double countFontSize;
  final double labelFontSize;
  final double outerRadius;
  final double padH;
  final double padV;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [teal700, teal600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(outerRadius + 2),
      ),
      child: Container(
        margin: const EdgeInsets.all(1.6),
        padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
        decoration: BoxDecoration(
          color: isDark ? cs.surfaceContainer : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(outerRadius),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: isDark ? 0.22 : 0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_month_rounded, color: teal600, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Pick your days",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: labelFontSize,
                      color: cs.onSurface,
                    ),
              ),
            ),
            Semantics(
              label: '$selectedCount days selected',
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Container(
                  key: ValueKey<int>(selectedCount),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [teal600, teal700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: teal600.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const SizedBox(width: 2),
                      Text(
                        '$selectedCount',
                        style: TextStyle(
                          fontSize: countFontSize,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          letterSpacing: -0.5,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'selected',
                          style: TextStyle(
                            fontSize: labelFontSize,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
