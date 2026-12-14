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

  static String? resolveLoggedInUserId() {
    final p = Globals.sharedPreferences;
    final uid = p.getString('user_id')?.trim();
    if (uid != null && uid.isNotEmpty) return uid;
    final alt = p.getString('userId')?.trim();
    if (alt != null && alt.isNotEmpty) return alt;
    final email = p.getString('email')?.trim();
    if (email != null && email.isNotEmpty) return email;
    return null;
  }

  static Future<void> startWhenHomeVisible() async {
    final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!loggedIn) return;

    final userId = resolveLoggedInUserId();
    if (userId == null) return;

    final ctrl = controller();
    ctrl.wireHomeDashboardRefresh();

    if (_inFlight) {
      if (ctrl.permissionGranted.value) {
        await ctrl.catchUp();
      }
      return;
    }

    _inFlight = true;
    try {
      await ctrl.ensureStarted(forceRefresh: true);
    } finally {
      _inFlight = false;
    }
  }
}
