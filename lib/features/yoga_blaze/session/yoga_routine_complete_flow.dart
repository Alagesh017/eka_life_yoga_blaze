import 'package:flutter/material.dart';

import '../../home_screen/view/helpers/home_routine_select_opener.dart';
import '../../yoga/yoga_calculation/calculation.dart';
import 'yoga_session_manager.dart';
import 'yoga_timer_manager.dart';
import '../../yoga/camera_view/services/yoga_camera_launcher.dart';
import '../../yoga/voice/yoga_practice_audio.dart';
import '../../yoga/voice/yoga_practice_voice.dart';

/// Legacy [_leaveAfterRoutineComplete] cleanup for Blaze.
Future<void> leaveAfterRoutineComplete({
  required BuildContext context,
  required YogaExerciseLaunchArgs args,
  required YogaSessionManager session,
  required YogaTimerManager timerManager,
  required YogaPracticeAudio audio,
  required YogaPracticeVoice voice,
  required Future<void> Function() logExit,
}) async {
  timerManager.pauseSessionElapsed();
  timerManager.cancelAutoAdvance();
  Calculation.timer.stop();

  try {
    await audio.dispose().timeout(const Duration(milliseconds: 1200));
  } catch (_) {}
  try {
    await voice.dispose();
  } catch (_) {}

  await session.saveProgressBeforeExit();
  await logExit();

  if (!context.mounted) return;
  await navigateHomeAndOpenRoutineSelect();
}
