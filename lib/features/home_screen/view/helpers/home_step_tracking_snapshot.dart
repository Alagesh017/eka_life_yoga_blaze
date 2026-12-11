import '../../../step_counter/step_counter_home_bootstrap.dart';

/// Live step-counter stats for the home activity carousel (page 2).
class HomeStepTrackingSnapshot {
  const HomeStepTrackingSnapshot({
    required this.steps,
    required this.stepKcal,
    required this.distanceKm,
    required this.goal,
    required this.progress,
    required this.activeMinutes,
  });

  final int steps;
  final int stepKcal;
  final double distanceKm;
  final int goal;
  final double progress;
  final int activeMinutes;

  static const empty = HomeStepTrackingSnapshot(
    steps: 0,
    stepKcal: 0,
    distanceKm: 0,
    goal: 10000,
    progress: 0,
    activeMinutes: 0,
  );

  static HomeStepTrackingSnapshot live() {
    final c = StepCounterHomeBootstrap.controller();
    c.todaySteps.value;
    c.calibFactor.value;
    c.goal.value;
    return HomeStepTrackingSnapshot(
      steps: c.displaySteps,
      stepKcal: c.calories.round().clamp(0, 99999),
      distanceKm: c.distanceKm,
      goal: c.goal.value,
      progress: c.progress,
      activeMinutes: c.activeMinutes,
    );
  }
}