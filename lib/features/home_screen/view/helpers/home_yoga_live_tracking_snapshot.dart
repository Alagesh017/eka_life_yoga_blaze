import '../../../yoga/yoga_calculation/calculation.dart';
import '../../controller/home_controller.dart';
import 'home_profile_vitals_helper.dart';
import 'home_today_progress_snapshot.dart';

/// Data for [HomeYogaLiveTrackingCard] (home + controllers).
class HomeYogaLiveTrackingSnapshot {
  const HomeYogaLiveTrackingSnapshot({
    required this.elapsedSeconds,
    required this.yogaKcal,
    required this.bmiLabel,
    required this.bmrLabel,
    required this.poseLabel,
    required this.sessionProgress,
    required this.isLiveSession,
  });

  final int elapsedSeconds;
  final int yogaKcal;
  final String bmiLabel;
  final String bmrLabel;
  final String poseLabel;
  final double sessionProgress;
  final bool isLiveSession;

  static String formatDuration(int totalSeconds) {
    final s = totalSeconds.clamp(0, 24 * 3600);
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${sec.toString().padLeft(2, '0')}';
  }

  static int _todayHoldSeconds(HomeController controller) {
    final dates = controller.state.dailyDates;
    final holds = controller.state.dailyHoldTimeData;
    final now = DateTime.now();
    for (var i = 0; i < dates.length && i < holds.length; i++) {
      final d = dates[i];
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        return holds[i];
      }
    }
    return 0;
  }

  static String _poseLabel(HomeController controller) {
    final livePose = Calculation.currentPose.trim();
    if (livePose.isNotEmpty) return 'Pose: $livePose';

    final todayIso = DateTime.now().weekday;
    final list = controller.state.routinesByDayId[todayIso];
    if (list != null && list.isNotEmpty) {
      final y = list.first;
      final raw = y['yoga_name'] ?? y['name'] ?? y['title'];
      if (raw != null && '$raw'.trim().isNotEmpty) {
        return 'Pose: ${raw.toString().trim()}';
      }
    }

    final routine = controller.state.selectedRoutineName.value.trim();
    if (routine.isNotEmpty) return 'Routine: $routine';
    return 'Pose: —';
  }

  static HomeYogaLiveTrackingSnapshot fromController(HomeController controller) {
    HomeTodayProgressSnapshot.watchReactiveValues(controller);
    final snap = HomeTodayProgressSnapshot.fromController(controller);

    final isLive = Calculation.timer.isRunning;
    var elapsed = _todayHoldSeconds(controller);
    if (isLive) {
      elapsed += Calculation.timer.elapsed.inSeconds;
    }

    const sessionGoalSec = 30 * 60;
    final progress =
        (elapsed / sessionGoalSec).clamp(0.08, 1.0).toDouble();

    final (bmiLabel, bmrLabel) = HomeProfileVitalsHelper.read();

    return HomeYogaLiveTrackingSnapshot(
      elapsedSeconds: elapsed,
      yogaKcal: snap.yogaKcal,
      bmiLabel: bmiLabel,
      bmrLabel: bmrLabel,
      poseLabel: _poseLabel(controller),
      sessionProgress: progress,
      isLiveSession: isLive,
    );
  }
}