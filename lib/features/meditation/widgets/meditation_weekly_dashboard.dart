import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../styles/themes/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../home_screen/view/helpers/meditation_duration_format.dart';

/// Compact weekly meditation summary with line graph.
class MeditationWeeklyDashboard extends StatelessWidget {
  const MeditationWeeklyDashboard({
    super.key,
    required this.isLoading,
    required this.dailySeconds,
    required this.weekTotalSeconds,
    required this.totalSessions,
    required this.averageSessionLabel,
    this.onViewDetails,
  });

  final bool isLoading;
  final List<int> dailySeconds;
  final int weekTotalSeconds;
  final int totalSessions;
  final String averageSessionLabel;
  final VoidCallback? onViewDetails;

  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  int get _todayIndex {
    final w = DateTime.now().weekday;
    return (w - 1).clamp(0, 6);
  }

  @override
  Widget build(BuildContext context) {
    final hasData =
        weekTotalSeconds > 0 || dailySeconds.any((seconds) => seconds > 0);
    final showLoader = isLoading && !hasData;
    final accent = HomeScreenTheme.isDark(context)
        ? AppColors.teal400
        : AppColors.tealStart;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onViewDetails,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: HomeScreenTheme.cardSurface(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomeScreenTheme.border(context)),
            boxShadow: [
              BoxShadow(
                color: HomeScreenTheme.cardShadow(context),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderRow(context, accent),
                const SizedBox(height: 10),
                _buildStatsRow(context, showLoader),
                const SizedBox(height: 12),
                SizedBox(
                  height: 142,
                  child: showLoader
                      ? Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: accent,
                            ),
                          ),
                        )
                      : _WeeklyLineGraph(
                          dailySeconds: dailySeconds,
                          todayIndex: _todayIndex,
                          accent: accent,
                          dayLabels: _dayLabels,
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap card for full history · Y-axis: minutes',
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    color: HomeScreenTheme.subtleText(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow(BuildContext context, Color accent) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.show_chart_rounded, size: 18, color: accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Weekly overview',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: HomeScreenTheme.headingText(context),
                ),
              ),
              Text(
                'Time spent each day this week',
                style: GoogleFonts.poppins(
                  fontSize: 10.5,
                  color: HomeScreenTheme.mutedText(context),
                ),
              ),
            ],
          ),
        ),
        if (onViewDetails != null)
          Icon(
            Icons.chevron_right_rounded,
            color: HomeScreenTheme.mutedText(context),
            size: 22,
          ),
      ],
    );
  }

  Widget _buildStatsRow(BuildContext context, bool showLoader) {
    final total = showLoader && weekTotalSeconds <= 0
        ? '—'
        : MeditationDurationFormat.display(weekTotalSeconds);
    final sessions =
        showLoader && totalSessions <= 0 ? '—' : '$totalSessions';
    final avg = showLoader && weekTotalSeconds <= 0
        ? '—'
        : averageSessionLabel;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: HomeScreenTheme.isDark(context)
            ? HomeScreenTheme.elevatedSurface(context)
            : HomeScreenTheme.accentSurface(context).withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HomeScreenTheme.border(context).withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MiniStat(
              label: 'Total',
              value: total,
              icon: Icons.timelapse_rounded,
            ),
          ),
          _divider(context),
          Expanded(
            child: _MiniStat(
              label: 'Sessions',
              value: sessions,
              icon: Icons.self_improvement_outlined,
            ),
          ),
          _divider(context),
          Expanded(
            child: _MiniStat(
              label: 'Avg / session',
              value: avg,
              icon: Icons.speed_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(BuildContext context) {
    return Container(
      width: 1,
      height: 32,
      color: HomeScreenTheme.border(context),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 14, color: HomeScreenTheme.mutedText(context)),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: HomeScreenTheme.bodyText(context),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 9,
            color: HomeScreenTheme.mutedText(context),
          ),
        ),
      ],
    );
  }
}

class _WeeklyLineGraph extends StatelessWidget {
  const _WeeklyLineGraph({
    required this.dailySeconds,
    required this.todayIndex,
    required this.accent,
    required this.dayLabels,
  });

  final List<int> dailySeconds;
  final int todayIndex;
  final Color accent;
  final List<String> dayLabels;

  @override
  Widget build(BuildContext context) {
    final minutes = List<double>.generate(7, (i) {
      if (i >= dailySeconds.length) return 0;
      return dailySeconds[i] / 60.0;
    });

    final hasData = minutes.any((m) => m > 0);
    if (!hasData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.multiline_chart_rounded,
              size: 28,
              color: HomeScreenTheme.mutedText(context).withValues(alpha: 0.4),
            ),
            const SizedBox(height: 6),
            Text(
              'No meditation logged this week',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: HomeScreenTheme.mutedText(context),
              ),
            ),
          ],
        ),
      );
    }

    final rawMax = minutes.reduce((a, b) => a > b ? a : b);
    final rangeMax = (rawMax * 1.2).clamp(5.0, double.infinity);
    // Pad below 0 so dots + curved segments are not clipped at the baseline.
    final minY = -rangeMax * 0.1;
    final maxY = rangeMax * 1.06;
    final muted = HomeScreenTheme.mutedText(context);
    final border = HomeScreenTheme.border(context);

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: LineChart(
      LineChartData(
        minX: 0,
        maxX: 6,
        minY: minY,
        maxY: maxY,
        clipData: const FlClipData(
          top: true,
          bottom: false,
          left: false,
          right: false,
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: rangeMax / 3,
          checkToShowHorizontalLine: (value) => value >= 0,
          getDrawingHorizontalLine: (_) => FlLine(
            color: border.withValues(alpha: 0.55),
            strokeWidth: 1,
            dashArray: [4, 4],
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
              reservedSize: 28,
              interval: rangeMax / 3,
              getTitlesWidget: (value, meta) {
                if (value < 0 || value > rangeMax + 0.01) {
                  return const SizedBox.shrink();
                }
                return Text(
                  value.round().toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    color: muted,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i > 6) return const SizedBox.shrink();
                final isToday = i == todayIndex;
                final label =
                    i < dayLabels.length ? dayLabels[i] : '';
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight:
                          isToday ? FontWeight.w700 : FontWeight.w500,
                      color: isToday ? accent : muted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          enabled: true,
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            tooltipRoundedRadius: 8,
            getTooltipColor: (_) => HomeScreenTheme.headingText(context),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final i = spot.x.round().clamp(0, 6);
                final mins = spot.y;
                final day =
                    i < dayLabels.length ? dayLabels[i] : '';
                final label = mins < 1
                    ? '${(mins * 60).round()}s'
                    : '${mins.round()} min';
                return LineTooltipItem(
                  '$day\n$label',
                  GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(
              7,
              (i) => FlSpot(i.toDouble(), minutes[i]),
            ),
            isCurved: true,
            curveSmoothness: 0.22,
            preventCurveOverShooting: true,
            preventCurveOvershootingThreshold: 8,
            color: accent,
            barWidth: 2.8,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                final isToday = index == todayIndex;
                final hasValue = minutes[index] > 0;
                return FlDotCirclePainter(
                  radius: isToday ? 4.5 : (hasValue ? 3.2 : 2),
                  color: isToday ? accent : HomeScreenTheme.cardSurface(context),
                  strokeWidth: isToday ? 2.5 : 2,
                  strokeColor: accent,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accent.withValues(alpha: 0.28),
                  accent.withValues(alpha: 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    ),
    );
  }
}