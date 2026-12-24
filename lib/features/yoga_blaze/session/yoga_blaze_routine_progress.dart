import 'dart:math' as math;

import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../yoga/camera_view/controllers/camera_view_controller.dart';
import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import '../../home_screen/view/helpers/routine_today_progress_helper.dart';

/// `/routine_progress/mark` from Blaze — matches legacy [CameraView._markSetCompleteWithStatus].
abstract final class YogaBlazeRoutineProgress {
  static String _statusForHold(int hold, int requiredSeconds) {
    if (hold >= requiredSeconds) return 'exceeded';
    return 'partial';
  }

  static Future<bool> markCurrentSet({
    required YogaExerciseLaunchArgs args,
    int? currentYogaId,
    required int currentSet,
    required int totalSets,
    int? capturedHoldTime,
    int? capturedElapsedTime,
    int? capturedAccuracy,
    String? forceStatus,
  }) async {
    if (args.routineId == null) return false;
    if (!Get.isRegistered<CameraViewController>()) return false;

    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    final yogaId = currentYogaId ?? args.yogaId ?? args.yogaCodeId;
    if (userId.isEmpty || yogaId == null) return false;

    final requiredSeconds = args.seconds ?? 20;
    final hold = capturedHoldTime ?? Calculation.timer.elapsed.inSeconds;
    if (hold < 1 &&
        Calculation.maxAccuracy < 1 &&
        (capturedAccuracy ?? 0) < 1) {
      return false;
    }

    final accuracy = (capturedAccuracy ??
            math.max(
              Calculation.maxAccuracy,
              Calculation.accuracy,
            ))
        .toDouble();
    final elapsed = capturedElapsedTime ?? math.max(hold, 1);
    final weight = Globals.sharedPreferences.getDouble('weight') ?? 70.0;
    final calories = (args.metValue * weight * hold) / 3600;
    final status = forceStatus ?? _statusForHold(hold, requiredSeconds);

    final ok = await Get.find<CameraViewController>().markYogaInRoutine(
      userId: userId,
      routineId: args.routineId!,
      yogaId: yogaId,
      categoryId: args.categoryId,
      totalTime: elapsed,
      accuracy: accuracy,
      holdTime: hold,
      calories: calories,
      requiredSets: totalSets,
      achievedSets: currentSet.clamp(1, totalSets),
      requiredSeconds: requiredSeconds,
      achievedSeconds: hold,
      routineCycle: 1,
      allowDuplicate: true,
      completionStatus: status,
    );

    if (ok &&
        currentSet >= totalSets &&
        hold >= requiredSeconds &&
        accuracy >= 65) {
      await RoutineTodayProgressHelper.clearPartialContinueConsumed(
        args.routineId!,
        yogaId,
      );
    }
    return ok;
  }
}
