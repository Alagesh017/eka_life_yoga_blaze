import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/core/config/globals.dart';
import 'step_counter_engine.dart';
import 'step_counter_page.dart';

/// Single source for "steps today" on home / share cards (matches Steps tab).
class StepCounterDisplayHelper {
  StepCounterDisplayHelper._();

  static int readTodayDisplaySteps() {
    if (Get.isRegistered<StepCounterPageController>()) {
      final c = Get.find<StepCounterPageController>();
      return c.displaySteps;
    }
    return _clampSuspicious(
      StepEngine.clampForDisplay(
        StepEngine.readDisplaySteps(Globals.sharedPreferences),
      ),
    );
  }

  static int _clampSuspicious(int steps) {
    if (steps >= kSuspectPinnedDisplaySteps) return 0;
    return steps;
  }

  static Future<int> readTodayDisplayStepsReloaded() async {
    if (Get.isRegistered<StepCounterPageController>()) {
      return Get.find<StepCounterPageController>().displaySteps;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    await StepEngine.maintainDailyState(prefs);
    return StepEngine.clampForDisplay(StepEngine.readDisplaySteps(prefs));
  }
}
