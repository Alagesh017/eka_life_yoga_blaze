import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../controller/home_controller.dart';
import '../../../view/helpers/home_screen_theme.dart';
import 'day_details_dialog.dart';
import 'weekly_mini_chart_kind.dart';

class MiniBarGraph extends StatelessWidget {
  final Color color;
  final bool hasData;
  final WeeklyMiniChartKind kind;

  const MiniBarGraph({
    super.key,
    required this.color,
    required this.hasData,
    required this.kind,
  });

  @override
  Widget build(BuildContext context) {
    final controller = HomeController.to;

    return Obx(() {
      final dates = controller.state.dailyDates;
      final dailyYogaKcal = controller.state.dailyYogaKcalData;
      final dailyKcal = controller.state.dailyKcalData;
      final dailyStepKcal = controller.state.dailyStepKcalData;
      final dailySteps = controller.state.dailyStepsData;
      final dailyHoldTime = controller.state.dailyHoldTimeData;
      final dailyMeditation = controller.state.dailyMeditationSecondsData;

      final List<num> dailyData = switch (kind) {
        WeeklyMiniChartKind.yogaKcal => dailyYogaKcal,
        WeeklyMiniChartKind.yogaHoldTime => dailyHoldTime,
        WeeklyMiniChartKind.steps => dailySteps,
        WeeklyMiniChartKind.meditationSeconds => dailyMeditation,
      };

      final maxValue =
          dailyData.fold<double>(0, (max, val) => val > max ? val.toDouble() : max);

      final List<double> weekData = maxValue > 0
          ? dailyData
              .map((val) => (val.toDouble() / maxValue).clamp(0.0, 1.0))
              .toList()
          : List<double>.filled(7, 0);

      const graphHeight = 46.0;
      const maxBarHeight = 22.0;

      return SizedBox(
        height: graphHeight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (index) {
            final height = weekData[index];
            final date = dates.length > index ? dates[index] : null;
            final isToday = date != null &&
                date.year == DateTime.now().year &&
                date.month == DateTime.now().month &&
                date.day == DateTime.now().day;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  if (date == null) return;
                  switch (kind) {
                    case WeeklyMiniChartKind.yogaKcal:
                      DayDetailsDialog.show(
                        date,
                        dailyKcal[index].toDouble(),
                        dailyHoldTime[index].toInt(),
                        color,
                        yogaKcal: dailyYogaKcal[index].toDouble(),
                        stepKcal: dailyStepKcal[index].toDouble(),
                        steps: dailySteps[index],
                      );
                    case WeeklyMiniChartKind.yogaHoldTime:
                      DayDetailsDialog.show(
                        date,
                        dailyKcal[index].toDouble(),
                        dailyHoldTime[index].toInt(),
                        color,
                        yogaKcal: dailyYogaKcal[index].toDouble(),
                        stepKcal: dailyStepKcal[index].toDouble(),
                        steps: dailySteps[index],
                      );
                    case WeeklyMiniChartKind.steps:
                      DayDetailsDialog.show(
                        date,
                        dailyStepKcal[index].toDouble(),
                        0,
                        color,
                        yogaKcal: 0,
                        stepKcal: dailyStepKcal[index].toDouble(),
                        steps: dailySteps[index],
                      );
                    case WeeklyMiniChartKind.meditationSeconds:
                      DayDetailsDialog.showMeditationDay(
                        date,
                        dailyMeditation[index],
                        color,
                      );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: height > 0
                            ? (maxBarHeight * height).clamp(2.0, maxBarHeight)
                            : 2.0,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: height > 0
                              ? (isToday ? color : color.withValues(alpha: 0.72))
                              : (isToday
                                  ? color.withValues(alpha: 0.28)
                                  : color.withValues(alpha: 0.12)),
                          borderRadius: BorderRadius.circular(2),
                          border: isToday
                              ? Border.all(color: color, width: 1)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ['M', 'T', 'W', 'T', 'F', 'S', 'S'][index],
                        style: GoogleFonts.poppins(
                          fontSize: 6.5,
                          color: isToday
                              ? HomeScreenTheme.primaryText(context)
                              : HomeScreenTheme.secondaryText(context),
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                          height: 1,
                        ),
                      ),
                      Text(
                        date != null ? '${date.day}' : '-',
                        style: GoogleFonts.poppins(
                          fontSize: 5.5,
                          color: isToday
                              ? color
                              : HomeScreenTheme.secondaryText(context)
                                  .withValues(alpha: 0.7),
                          fontWeight:
                              isToday ? FontWeight.w600 : FontWeight.w400,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      );
    });
  }
}
