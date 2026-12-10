import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/core/config/globals.dart';
import 'repository/health_step_counter_repository.dart';
import 'step_counter_diagnostics.dart';
import 'step_counter_engine.dart';
import 'step_counter_permissions.dart';
import 'step_counter_home_bootstrap.dart';
import 'step_counter_page.dart';

/// Refreshes step totals from Health Connect / HealthKit when the app resumes.
class StepCounterLifecycle {
  StepCounterLifecycle._();

  static final _repo = StepCounterRepositoryProvider.instance;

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
      await _repo.refreshTodaySteps();
      StepCounterDiagnostics.log('onAppResumed step refresh done');
    } catch (e) {
      StepCounterDiagnostics.logError('onAppResumed', e);
    }

    if (Get.isRegistered<StepCounterPageController>()) {
      await Get.find<StepCounterPageController>().catchUp();
    }
  }
}