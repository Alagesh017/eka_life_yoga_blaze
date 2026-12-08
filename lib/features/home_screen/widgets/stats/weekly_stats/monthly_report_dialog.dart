import 'package:flutter/material.dart';
import '../../../../../styles/themes/app_colors.dart';
import '../../../controller/home_controller.dart';
import 'widgets/dialog_header.dart';
import 'widgets/summary_cards.dart';
import 'widgets/trend_graph.dart';
import 'widgets/weekly_breakdown_section.dart';
import 'widgets/premium_week_card.dart';

class MonthlyReportDialog {
  static String _formatHoldTime(int seconds) {
    if (seconds < 60) {
      return '${seconds}s';
    } else if (seconds < 3600) {
      final minutes = seconds ~/ 60;
      final remainingSeconds = seconds % 60;
      return remainingSeconds > 0
          ? '${minutes}m ${remainingSeconds}s'
          : '${minutes}m';
    } else {
      final hours = seconds ~/ 3600;
      final minutes = (seconds % 3600) ~/ 60;
      return minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
    }
  }

  static void show(
    BuildContext context,
    double currentWeekKcal,
    int currentWeekHoldTime,
  ) {
    final controller = HomeController.to;

    // Get real 4-week data from controller
    final List<Map<String, dynamic>> fourWeeksData =
        List<Map<String, dynamic>>.from(controller.state.fourWeeksData);

    final totalKcal = fourWeeksData.fold<double>(
      0,
      (sum, week) => sum + (week['kcal'] as double),
    );
    final totalHoldTime = fourWeeksData.fold<int>(
      0,
      (sum, week) => sum + (week['holdTime'] as int),
    );

    final maxKcal = fourWeeksData.fold<double>(
      0,
      (max, week) =>
          (week['kcal'] as double) > max ? (week['kcal'] as double) : max,
    );

    final avgKcal = totalKcal / 4;
    final avgHoldTime = totalHoldTime ~/ 4;

    showDialog(
      context: context,
      barrierColor: AppColors.black.withValues(alpha: 0.7),
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: AppColors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.white,
                  AppColors.teal50,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.teal600.withValues(alpha: 0.2),
                  blurRadius: 30,
                  spreadRadius: 0,
                  offset: const Offset(0, 15),
                ),
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  spreadRadius: -5,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Premium Header
                  DialogHeader(
                    avgKcal: avgKcal.toStringAsFixed(0),
                    avgHoldTime: _formatHoldTime(avgHoldTime),
                  ),

                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Premium Summary Cards
                          SummaryCards(
                            totalKcal: totalKcal,
                            totalHoldTime: totalHoldTime,
                            formatHoldTime: _formatHoldTime,
                          ),
                          const SizedBox(height: 24),

                          // Enhanced Trend Graph
                          TrendGraph(
                            fourWeeksData: fourWeeksData,
                            maxKcal: maxKcal,
                          ),
                          const SizedBox(height: 26),

                          // Weekly Breakdown Section
                          const WeeklyBreakdownSection(),
                          const SizedBox(height: 18),

                          // Enhanced Week Cards
                          ...fourWeeksData.asMap().entries.map((entry) {
                            final index = entry.key;
                            final weekData = entry.value;
                            return PremiumWeekCard(
                              week: weekData['week'] as String,
                              dates: weekData['dates'] as String,
                              kcal: weekData['kcal'] as double,
                              holdTime: weekData['holdTime'] as int,
                              maxKcal: maxKcal > 0 ? maxKcal : 1,
                              weekIndex: index,
                              formatHoldTime: _formatHoldTime,
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
