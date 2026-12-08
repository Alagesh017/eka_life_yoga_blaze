import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/core/config/globals.dart';
import '../../../../widgets/share/share_preview_bottom_sheet.dart';
import '../../controller/home_controller.dart';
import 'activity_share_metrics_helper.dart';

class HomeSharePreviewOpener {
  static Future<void> open({
    required BuildContext context,
    required String userName,
  }) async {
    final controller = Get.find<HomeController>();
    try {
      await controller.fetchWeeklyStats();
    } catch (_) {}

    final steps = ActivityShareMetricsHelper.readDisplaySteps();
    final stepGoal = Globals.sharedPreferences.getInt('sc_goal') ?? 10000;
    final yogaKcal = ActivityShareMetricsHelper.todayYogaKcal(controller);

    final progress =
        await ActivityShareMetricsHelper.fetchTodayRoutineProgress(controller);

    final totalCalories = ActivityShareMetricsHelper.totalShareCalories(
      steps: steps,
      yogaKcal: yogaKcal,
    );

    if (!context.mounted) return;

    await SharePreviewBottomSheet.show(
      context,
      userName: userName,
      steps: steps,
      stepGoal: stepGoal,
      calories: totalCalories,
      distanceKm: steps * 0.000762,
      activeMinutes: (steps / 100).round(),
      yogaDone: progress.done,
      yogaTotal: progress.total,
    );
  }
}
