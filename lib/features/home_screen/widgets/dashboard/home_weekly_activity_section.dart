import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../controller/home_controller.dart';
import '../../view/helpers/activity_share_metrics_helper.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../view/helpers/home_today_progress_snapshot.dart';
import 'home_dashboard_content.dart';

/// Steps-this-week chart for the home scroll area.
class HomeWeeklyActivitySection extends StatelessWidget {
  const HomeWeeklyActivitySection({super.key, this.edgeInset = true});

  final bool edgeInset;

  @override
  Widget build(BuildContext context) {
    final heading = HomeScreenTheme.headingText(context);
    final hPad = edgeInset ? 16.0 : HomeDashboardContentAlign.horizontal;

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
      child: Obx(() {
        if (!Get.isRegistered<HomeController>()) {
          return _emptyStats(context);
        }
        final controller = Get.find<HomeController>();
        HomeTodayProgressSnapshot.watchReactiveValues(controller);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Steps this week',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: heading,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 8),
            const _StepsWeekChart(accent: AppColors.tealCyan),
          ],
        );
      }),
    );
  }

  static Widget _emptyStats(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Steps this week',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: HomeScreenTheme.headingText(context),
          ),
        ),
        const SizedBox(height: 10),
        const _StepsWeekChart(accent: AppColors.tealCyan),
      ],
    );
  }

  static String _compactSteps(int steps) {
    if (steps >= 10000) {
      return '${(steps / 1000).toStringAsFixed(1)}k';
    }
    if (steps >= 1000) {
      return '${(steps / 1000).toStringAsFixed(1)}k';
    }
    return '$steps';
  }
}

class _StepsWeekChart extends StatelessWidget {
  const _StepsWeekChart({required this.accent});

  final Color accent;

  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _chartHeight = 128.0;
  static const _plotHeight = 72.0;
  static const _labelRowHeight = 32.0;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<HomeController>()) {
      return SizedBox(height: _chartHeight + 24);
    }

    return Obx(() {
    final controller = HomeController.to;
    HomeTodayProgressSnapshot.watchReactiveValues(controller);
    final dates = controller.state.dailyDates;
    final dailySteps = controller.state.dailyStepsData;

    final stepsPerDay = List<int>.generate(7, (index) {
      var steps = dailySteps.length > index ? dailySteps[index] : 0;
      final date = dates.length > index ? dates[index] : null;
      final isToday = date != null &&
          date.year == DateTime.now().year &&
          date.month == DateTime.now().month &&
          date.day == DateTime.now().day;
      if (isToday) {
        final live = ActivityShareMetricsHelper.readDisplaySteps();
        if (live > steps) steps = live;
      }
      return steps;
    });

    var maxValue = stepsPerDay.fold<int>(0, (m, v) => v > m ? v : m);
    if (maxValue <= 0) maxValue = 1;

    final isDark = HomeScreenTheme.isDark(context);
    final gridColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.deepIndigo.withValues(alpha: 0.07);
    final axisLabelColor = HomeScreenTheme.mutedText(context);
    final peakLabel = HomeWeeklyActivitySection._compactSteps(maxValue);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.fromBorderSide(HomeScreenTheme.lightThemeCardBorder(context)),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.deepIndigo.withValues(alpha: 0.06),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '7-day trend',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: axisLabelColor,
                ),
              ),
              const Spacer(),
              Text(
                'Peak $peakLabel steps',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: _chartHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        peakLabel,
                        style: GoogleFonts.poppins(
                          fontSize: 8,
                          fontWeight: FontWeight.w500,
                          color: axisLabelColor,
                          height: 1,
                        ),
                      ),
                      Text(
                        HomeWeeklyActivitySection._compactSteps(maxValue ~/ 2),
                        style: GoogleFonts.poppins(
                          fontSize: 8,
                          fontWeight: FontWeight.w500,
                          color: axisLabelColor.withValues(alpha: 0.75),
                          height: 1,
                        ),
                      ),
                      Text(
                        '0',
                        style: GoogleFonts.poppins(
                          fontSize: 8,
                          fontWeight: FontWeight.w500,
                          color: axisLabelColor.withValues(alpha: 0.75),
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: _plotHeight,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _ChartGridPainter(
                                  lineColor: gridColor,
                                  lineCount: 4,
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _StepsAreaLinePainter(
                                  values: stepsPerDay,
                                  maxValue: maxValue,
                                  lineColor: accent,
                                  fillTop: accent.withValues(alpha: 0.22),
                                  fillBottom: accent.withValues(alpha: 0.02),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: List.generate(7, (index) {
                                  final steps = stepsPerDay[index];
                                  final ratio =
                                      (steps / maxValue).clamp(0.0, 1.0);
                                  final barH = math.max(
                                    ratio * (_plotHeight - 14),
                                    steps > 0 ? 5.0 : 2.0,
                                  );
                                  final isToday = dates.length > index &&
                                      dates[index].year == DateTime.now().year &&
                                      dates[index].month ==
                                          DateTime.now().month &&
                                      dates[index].day == DateTime.now().day;

                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          if (steps > 0)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 2,
                                              ),
                                              child: Text(
                                                HomeWeeklyActivitySection
                                                    ._compactSteps(steps),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 7,
                                                  fontWeight: FontWeight.w600,
                                                  color: isToday
                                                      ? accent
                                                      : HomeScreenTheme
                                                          .secondaryText(
                                                          context,
                                                        ),
                                                  height: 1,
                                                ),
                                              ),
                                            ),
                                          Container(
                                            height: barH,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                top: Radius.circular(5),
                                              ),
                                              gradient: LinearGradient(
                                                begin: Alignment.bottomCenter,
                                                end: Alignment.topCenter,
                                                colors: isToday
                                                    ? [
                                                        accent.withValues(
                                                          alpha: 0.85,
                                                        ),
                                                        accent,
                                                      ]
                                                    : [
                                                        accent.withValues(
                                                          alpha: 0.35,
                                                        ),
                                                        accent.withValues(
                                                          alpha: 0.72,
                                                        ),
                                                      ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: _labelRowHeight,
                        child: Row(
                          children: List.generate(7, (index) {
                            final date =
                                dates.length > index ? dates[index] : null;
                            final isToday = date != null &&
                                date.year == DateTime.now().year &&
                                date.month == DateTime.now().month &&
                                date.day == DateTime.now().day;
                            return Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _dayLetters[index],
                                    style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      fontWeight: isToday
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isToday
                                          ? accent
                                          : HomeScreenTheme.mutedText(context),
                                      height: 1,
                                    ),
                                  ),
                                  if (date != null)
                                    Text(
                                      '${date.day}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 8,
                                        fontWeight: isToday
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: isToday
                                            ? accent
                                            : axisLabelColor.withValues(
                                                alpha: 0.8,
                                              ),
                                        height: 1,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    });
  }
}

class _ChartGridPainter extends CustomPainter {
  _ChartGridPainter({required this.lineColor, required this.lineCount});

  final Color lineColor;
  final int lineCount;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    for (var i = 0; i <= lineCount; i++) {
      final y = size.height * (i / lineCount);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartGridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

class _StepsAreaLinePainter extends CustomPainter {
  _StepsAreaLinePainter({
    required this.values,
    required this.maxValue,
    required this.lineColor,
    required this.fillTop,
    required this.fillBottom,
  });

  final List<int> values;
  final int maxValue;
  final Color lineColor;
  final Color fillTop;
  final Color fillBottom;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || maxValue <= 0) return;

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = (i + 0.5) / values.length * size.width;
      final ratio = (values[i] / maxValue).clamp(0.0, 1.0);
      final y = size.height - ratio * size.height;
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, size.height);
    for (final p in points) {
      path.lineTo(p.dx, p.dy);
    }
    path.lineTo(points.last.dx, size.height);
    path.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fillTop, fillBottom],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(path, fillPaint);

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final midX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final linePaint = Paint()
      ..color = lineColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _StepsAreaLinePainter oldDelegate) => true;
}
