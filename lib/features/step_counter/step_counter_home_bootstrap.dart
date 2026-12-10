import 'dart:async';

import 'package:get/get.dart';

import '../../app/core/config/globals.dart';
import 'step_counter_page.dart';

/// Starts step tracking when the home shell is visible (no need to open Steps tab).
class StepCounterHomeBootstrap {
  StepCounterHomeBootstrap._();

  static bool _inFlight = false;

  static StepCounterPageController controller() {
    if (!Get.isRegistered<StepCounterPageController>()) {
      return Get.put(StepCounterPageController(), permanent: true);
    }
    return Get.find<StepCounterPageController>();
  }

  static Future<void> startWhenHomeVisible() async {
    if (_inFlight) return;

    final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!loggedIn) return;

    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    if (userId.isEmpty) return;

    _inFlight = true;
    try {
      final ctrl = controller();
      ctrl.wireHomeDashboardRefresh();
      await ctrl.ensureStarted(forceRefresh: true);
    } finally {
      _inFlight = false;
    }
  }
}
