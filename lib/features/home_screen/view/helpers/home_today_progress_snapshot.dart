import 'package:get/get.dart';

import '../../../../app/core/config/globals.dart';
import '../../../step_counter/step_counter_page.dart';
import '../../controller/daily_calorie_goal_controller.dart';
import '../../controller/home_controller.dart';
import 'activity_share_metrics_helper.dart';
import 'meditation_duration_format.dart';
import 'weekly_step_stats_helper.dart';

/// Today's calorie / meditation / step metrics (same sources as [WeeklyStatsDashboard]).
class HomeTodayProgressSnapshot {
  const HomeTodayProgressSnapshot({
    required this.totalBurnKcal,
    required this.calorieGoal,
    required this.calProgress,
    required this.meditationSec,
    required this.meditationGoalMin,
    required this.medProgress,
    required this.steps,
    required this.stepGoal,
    required this.stepsProgress,
    required this.yogaKcal,
    required this.stepKcal,
  });

  final int totalBurnKcal;
  final int calorieGoal;
  final double calProgress;
  final int meditationSec;
  final int meditationGoalMin;
  final double medProgress;
  final int steps;
  final int stepGoal;
  final double stepsProgress;
  final int yogaKcal;
  final int stepKcal;

  static const defaultMeditationGoalMin = 20;

  static final empty = HomeTodayProgressSnapshot(
    totalBurnKcal: 0,
    calorieGoal: DailyCalorieGoalController.defaultGoalKcal,
    calProgress: 0,
    meditationSec: 0,
    meditationGoalMin: defaultMeditationGoalMin,
    medProgress: 0,
    steps: 0,
    stepGoal: 10000,
    stepsProgress: 0,
    yogaKcal: 0,
    stepKcal: 0,
  );

  int get stepsRemaining => (stepGoal - steps).clamp(0, stepGoal);

  int get meditationMinutes => meditationSec ~/ 60;

  int get meditationMinutesRemaining =>
      (meditationGoalMin - meditationMinutes).clamp(0, meditationGoalMin);

  /// 0–100 composite used for the readiness arc.
  int get readinessScore =>
      (((calProgress + medProgress + stepsProgress) / 3) * 100).round().clamp(0, 100);

  (String title, String subtitle) get readinessLabel {
    final s = readinessScore;
    if (s >= 70) return ('High', 'You’re on track today');
    if (s >= 40) return ('Balanced', 'Keep your momentum');
    return ('Low', 'Time to slow down');
  }

  static int _todayIndex(HomeController controller) {
    final dates = controller.state.dailyDates;
    final now = DateTime.now();
    for (var i = 0; i < dates.length && i < 7; i++) {
      final d = dates[i];
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        return i;
      }
    }
    return now.weekday - 1;
  }

  static HomeTodayProgressSnapshot fromController(HomeController controller) {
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
    const meditationGoalMin = defaultMeditationGoalMin;

    final calProgress = calorieGoal > 0
        ? (totalBurnKcal / calorieGoal).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final medProgress = MeditationDurationFormat.progress(
      meditationSec,
      meditationGoalMin,
    ).clamp(0.0, 1.0).toDouble();
    final stepsProgress =
        (liveSteps / stepGoal).clamp(0.0, 1.0).toDouble();

    return HomeTodayProgressSnapshot(
      totalBurnKcal: totalBurnKcal,
      calorieGoal: calorieGoal,
      calProgress: calProgress,
      meditationSec: meditationSec,
      meditationGoalMin: meditationGoalMin,
      medProgress: medProgress,
      steps: liveSteps,
      stepGoal: stepGoal,
      stepsProgress: stepsProgress,
      yogaKcal: yogaKcal,
      stepKcal: (totalBurnKcal - yogaKcal).clamp(0, totalBurnKcal),
    );
  }

  /// Rebuild when home progress or live steps change.
  static void watchReactiveValues(HomeController controller) {
    controller.state.progressRefreshTrigger.value;
    controller.state.dailyStepsData.length;
    for (var i = 0; i < controller.state.dailyStepsData.length && i < 7; i++) {
      controller.state.dailyStepsData[i];
    }
    controller.state.dailyDates.length;
    if (Get.isRegistered<DailyCalorieGoalController>()) {
      Get.find<DailyCalorieGoalController>().dailyGoalKcal.value;
    }
    if (Get.isRegistered<StepCounterPageController>()) {
      final sc = Get.find<StepCounterPageController>();
      sc.todaySteps.value;
      sc.calibFactor.value;
    }
  }
}