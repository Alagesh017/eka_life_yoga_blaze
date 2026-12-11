import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../home_screen/view/helpers/home_screen_theme.dart';

/// Top performers bar chart (calories burned today).
class LeaderboardCaloriesChart extends StatelessWidget {
  const LeaderboardCaloriesChart({
    super.key,
    required this.players,
    this.maxBars = 8,
  });

  final List<Map<String, dynamic>> players;
  final int maxBars;

  @override
  Widget build(BuildContext context) {
    final slice = players.take(maxBars).toList();
    if (slice.isEmpty) return const SizedBox.shrink();

    final maxCal = slice
        .map((p) => (p['calories'] as num?)?.toDouble() ?? 0)
        .fold<double>(0, (a, b) => a > b ? a : b);
    final chartMax = maxCal <= 0 ? 10.0 : maxCal * 1.15;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeScreenTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: HomeScreenTheme.cardShadow(context),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.insights_rounded,
                size: 20,
                color: HomeScreenTheme.tabSelected(context),
              ),
              const SizedBox(width: 8),
              Text(
                'Calories today',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: HomeScreenTheme.headingText(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: chartMax,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: chartMax / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: HomeScreenTheme.border(context),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (v, _) => Text(
                        v.toInt().toString(),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: HomeScreenTheme.mutedText(context),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= slice.length) {
                          return const SizedBox.shrink();
                        }
                        final name =
                            (slice[i]['userName'] ?? 'U').toString();
                        final short = name.length > 6
                            ? '${name.substring(0, 5)}…'
                            : name;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            short,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              color: HomeScreenTheme.mutedText(context),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(slice.length, (i) {
                  final cal =
                      (slice[i]['calories'] as num?)?.toDouble() ?? 0;
                  final rank = (slice[i]['rank'] as num?)?.toInt() ?? (i + 1);
                  final Color barColor = rank == 1
                      ? const Color(0xFFFFD54F)
                      : rank == 2
                          ? const Color(0xFFB0BEC5)
                          : rank == 3
                              ? const Color(0xFFCD7F32)
                              : HomeScreenTheme.tabSelected(context);
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: cal,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            barColor.withValues(alpha: 0.75),
                            barColor,
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
              duration: const Duration(milliseconds: 450),
            ),
          ),
        ],
      ),
    );
  }
}
