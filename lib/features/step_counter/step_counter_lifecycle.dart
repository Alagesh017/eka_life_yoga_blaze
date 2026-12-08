import 'dart:io';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/core/config/globals.dart';
import 'step_background_service.dart';
import 'step_counter_diagnostics.dart';
import 'step_counter_engine.dart';
import 'step_counter_permissions.dart';
import 'step_counter_home_bootstrap.dart';
import 'step_counter_page.dart';
import 'step_tracker.dart';

/// Keeps step totals fresh when the app returns from background / after kill.
class StepCounterLifecycle {
  StepCounterLifecycle._();

  static Future<void> onAppResumed() async {
    final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!loggedIn) return;

    final userId = Globals.sharedPreferences.getString('user_id') ?? '';
    if (userId.isEmpty) return;

    if (!await StepCounterPermissions.isActivityGranted()) return;

    final prefs = await SharedPreferences.getInstance();
    await StepEngine.maintainDailyState(prefs);

    await StepCounterHomeBootstrap.startWhenHomeVisible();

    try {
      if (Platform.isIOS) {
        await IosStepTracker().getTodaySteps();
      } else {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.getBool(StepKeys.bgEnabled) ?? false) {
          await StepBackgroundService.ensureTrackingAfterPermission();
        }
        await prefs.reload();
      }
      StepCounterDiagnostics.log('onAppResumed step sync done');
    } catch (e) {
      StepCounterDiagnostics.logError('onAppResumed', e);
    }

    if (Get.isRegistered<StepCounterPageController>()) {
      await Get.find<StepCounterPageController>().catchUp();
    }
  }
}
