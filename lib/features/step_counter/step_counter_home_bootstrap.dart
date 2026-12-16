import 'dart:async';

import 'package:get/get.dart';

import '../../app/core/config/globals.dart';
import 'step_counter_page.dart';

/// Starts step tracking when the home shell is visible (no need to open Steps tab).
class StepCounterHomeBootstrap {
  StepCounterHomeBootstrap._();

  static Future<void>? _ongoingStart;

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

    if (_ongoingStart != null) {
      await _ongoingStart;
      return;
    }

    _ongoingStart = _startInternal();
    try {
      await _ongoingStart;
    } finally {
      _ongoingStart = null;
    }
  }

  static Future<void> _startInternal() async {
    final ctrl = controller();
    ctrl.wireHomeDashboardRefresh();
    await ctrl.ensureStarted(forceRefresh: true);
  }

  /// Starts the step counter, reads today's count, pushes to the API, then returns.
  static Future<void> ensureSyncedForLeaderboard() async {
    await startWhenHomeVisible();
    if (!Get.isRegistered<StepCounterPageController>()) return;
    await Get.find<StepCounterPageController>().syncNow();
  }
}
