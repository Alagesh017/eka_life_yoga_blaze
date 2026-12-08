import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../styles/themes/app_colors.dart';
import '../../../view/helpers/home_screen_theme.dart';
import 'mini_bar_graph.dart';
import 'weekly_mini_chart_kind.dart';

class StatCardWithGraph extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;
  final Color graphColor;
  final bool hasData;
  final WeeklyMiniChartKind chartKind;

  const StatCardWithGraph({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
    required this.graphColor,
    required this.hasData,
    required this.chartKind,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 6),
      decoration: BoxDecoration(
        color: HomeScreenTheme.statCardSurface(context),
        borderRadius: BorderRadius.circular(9),
        border: isDark
            ? Border.all(color: HomeScreenTheme.statCardBorder(context))
            : null,
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: AppColors.black12,
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(icon, color: iconColor, size: 14),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: HomeScreenTheme.secondaryText(context),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: HomeScreenTheme.primaryText(context),
                    height: 1.05,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 2),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: Text(
                    unit,
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: HomeScreenTheme.secondaryText(context),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          MiniBarGraph(
            color: graphColor,
            hasData: hasData,
            kind: chartKind,
          ),
        ],
      ),
    );
  }
}
