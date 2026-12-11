import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/core/config/globals.dart';
import '../../controller/daily_calorie_goal_controller.dart';
import '../../controller/home_controller.dart';
import '../../view/helpers/activity_share_metrics_helper.dart';
import '../../view/helpers/meditation_duration_format.dart';
import '../../view/helpers/weekly_step_stats_helper.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../../step_counter/step_counter_page.dart';
import 'activity_progress_rings.dart';

/// Today's progress: header + glowing activity rings + metric tiles.
class WeeklyStatsDashboard extends StatefulWidget {
  const WeeklyStatsDashboard({super.key});

  @override
  State<WeeklyStatsDashboard> createState() => _WeeklyStatsDashboardState();
}

class _WeeklyStatsDashboardState extends State<WeeklyStatsDashboard> {
  static const int _defaultMeditationMinGoal = 20;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!Get.isRegistered<HomeController>()) return;
      HomeController.to.fetchWeeklyStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HomeScreenTheme.isDark(context);

    final goalCtrl = Get.isRegistered<DailyCalorieGoalController>()
        ? Get.find<DailyCalorieGoalController>()
        : null;

    return Obx(() {
      final state = HomeController.to.state;
      goalCtrl?.dailyGoalKcal.value;
      state.progressRefreshTrigger.value;
      if (Get.isRegistered<StepCounterPageController>()) {
        final sc = Get.find<StepCounterPageController>();
        sc.todaySteps.value;
        sc.calibFactor.value;
      }

      return RepaintBoundary(
        child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: _cardDecoration(isDark),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(isDark),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) => _content(
                      context,
                      HomeController.to,
                      maxWidth: constraints.maxWidth,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      );
    });
  }

  // ───────────────────────── Decorations ─────────────────────────

  static BoxDecoration _cardDecoration(bool isDark) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      color: isDark ? const Color(0xFF121820) : const Color(0xFFFAFBFC),
      border: Border.all(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE8ECF1),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // ───────────────────────── Header ─────────────────────────

  Widget _header(bool isDark) {
    final accent = ActivityProgressRingPalette.accent(context);
    final muted = isDark
        ? const Color(0xFFB4BFD6)
        : const Color(0xFF64748B);
    final strong = isDark ? Colors.white : const Color(0xFF0F172A);
    final sub = isDark
        ? Colors.white.withValues(alpha: 0.6)
        : const Color(0xFF64748B);

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF123A66), Color(0xFF0A1626)]
                  : const [Color(0xFFE6F0FF), Color(0xFFFFFFFF)],
            ),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Icon(Icons.data_usage_rounded, color: accent, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Today’s ',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: muted,
                          height: 1.15,
                        ),
                      ),
                      TextSpan(
                        text: 'Progress',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: strong,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Small steps. Big changes.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  color: sub,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────────────────── Data helpers ─────────────────────────

  int _todayIndex(HomeController controller) {
    final now = DateTime.now();
    final dates = controller.state.dailyDates;
    for (var i = 0; i < dates.length && i < 7; i++) {
      final d = dates[i];
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        return i;
      }
    }
    return now.weekday - 1;
  }

  /// Splits "540/10000" → ("540", "/10000").
  (String, String) _split(String v) {
    final i = v.indexOf('/');
    if (i < 0) return (v, '');
    return (v.substring(0, i), v.substring(i));
  }

  String _formatStepsCompact(int steps, int goal, double maxWidth) {
    if (maxWidth < 300 && goal >= 10000) {
      final s =
          steps >= 1000 ? '${(steps / 1000).toStringAsFixed(1)}k' : '$steps';
      final g = '${(goal / 1000).toStringAsFixed(0)}k';
      return '$s/$g';
    }
    return '$steps/$goal';
  }

  // ───────────────────────── Content ─────────────────────────

  Widget _content(
    BuildContext context,
    HomeController controller, {
    required double maxWidth,
  }) {
    final isDark = HomeScreenTheme.isDark(context);

    final yogaColor = ActivityProgressRingPalette.ringColors(context)[0];
    final medColor = ActivityProgressRingPalette.ringColors(context)[1];
    final stepsColor = ActivityProgressRingPalette.ringColors(context)[2];
    final accent = ActivityProgressRingPalette.accent(context);

    final idx = _todayIndex(controller);
    final yogaKcal = controller.state.dailyYogaKcalData.length > idx
        ? controller.state.dailyYogaKcalData[idx].round()
        : 0;
    final stepKcal = controller.state.dailyStepKcalData.length > idx
        ? controller.state.dailyStepKcalData[idx].round()
        : 0;
    var totalBurnKcal = yogaKcal + stepKcal;
    final meditationSec =
        controller.state.dailyMeditationSecondsData.length > idx
            ? controller.state.dailyMeditationSecondsData[idx]
            : 0;
    final liveSteps = ActivityShareMetricsHelper.readDisplaySteps();
    final steps = liveSteps;
    final chartSteps = controller.state.dailyStepsData.length > idx
        ? controller.state.dailyStepsData[idx]
        : 0;
    if (liveSteps > chartSteps) {
      totalBurnKcal +=
          ((liveSteps - chartSteps) * WeeklyStepStatsHelper.kCaloriesPerStep)
              .round();
    }

    final stepGoal =
        Globals.sharedPreferences.getInt('sc_goal')?.clamp(2000, 50000) ??
            10000;
    final calorieGoal = Get.isRegistered<DailyCalorieGoalController>()
        ? Get.find<DailyCalorieGoalController>().dailyGoalKcal.value
        : DailyCalorieGoalController.defaultGoalKcal;
    const meditationGoalMin = _defaultMeditationMinGoal;

    final calProgress = calorieGoal > 0
        ? (totalBurnKcal / calorieGoal).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final medProgress = MeditationDurationFormat.progress(
      meditationSec,
      meditationGoalMin,
    ).clamp(0.0, 1.0).toDouble();
    final stepsProgress = (steps / stepGoal).clamp(0.0, 1.0).toDouble();

    final ringBox = (maxWidth * 0.40).clamp(96.0, 128.0).toDouble();

    final medValue = _split(
      MeditationDurationFormat.ringValue(meditationSec, meditationGoalMin),
    );
    final stepsValue = _split(_formatStepsCompact(steps, stepGoal, maxWidth));

    final valueSize = maxWidth < 300 ? 13.0 : 15.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        RepaintBoundary(
          child: ActivityProgressRings(
            size: ringBox,
            isDark: isDark,
            centerColor: accent,
            colors: [yogaColor, medColor, stepsColor],
            progress: [calProgress, medProgress, stepsProgress],
          ),
        ),
        SizedBox(width: maxWidth < 300 ? 8 : 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MetricTile(
                isDark: isDark,
                icon: Icons.local_fire_department_rounded,
                color: yogaColor,
                label: 'Calories',
                current: '$totalBurnKcal',
                goal: '/$calorieGoal',
                unit: 'CAL',
                progress: calProgress,
                valueSize: valueSize,
              ),
              const SizedBox(height: 8),
              _MetricTile(
                isDark: isDark,
                icon: Icons.spa_rounded,
                color: medColor,
                label: 'Meditation',
                current: medValue.$1,
                goal: medValue.$2,
                unit: '',
                progress: medProgress,
                valueSize: valueSize,
              ),
              const SizedBox(height: 8),
              _MetricTile(
                isDark: isDark,
                icon: Icons.directions_run_rounded,
                color: stepsColor,
                label: 'Steps',
                current: stepsValue.$1,
                goal: stepsValue.$2,
                unit: '',
                progress: stepsProgress,
                valueSize: valueSize,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════ Metric tile ═══════════════════════════

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.isDark,
    required this.icon,
    required this.color,
    required this.label,
    required this.current,
    required this.goal,
    required this.unit,
    required this.progress,
    required this.valueSize,
  });

  final bool isDark;
  final IconData icon;
  final Color color;
  final String label;
  final String current;
  final String goal;
  final String unit;
  final double progress;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    final labelColor = isDark
        ? const Color(0xFFB4BFD6)
        : const Color(0xFF475569);
    final valueColor = isDark ? Colors.white : const Color(0xFF0F172A);

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: isDark ? 0.14 : 0.10),
            border: Border.all(color: color.withValues(alpha: 0.65), width: 1.2),
            boxShadow: isDark
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: labelColor,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: current,
                        style: GoogleFonts.poppins(
                          fontSize: valueSize,
                          fontWeight: FontWeight.w700,
                          color: valueColor,
                          height: 1.15,
                        ),
                      ),
                      TextSpan(
                        text: goal,
                        style: GoogleFonts.poppins(
                          fontSize: valueSize,
                          fontWeight: FontWeight.w700,
                          color: color,
                          height: 1.15,
                        ),
                      ),
                      if (unit.isNotEmpty)
                        TextSpan(
                          text: ' $unit',
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 3),
              _ProgressBar(color: color, progress: progress, isDark: isDark),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.color,
    required this.progress,
    required this.isDark,
  });

  final Color color;
  final double progress;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        return Container(
          height: 4,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: math.max(v, 0.04),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isDark
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.55),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
