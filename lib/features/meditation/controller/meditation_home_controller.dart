import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app/core/config/product_ui_config.dart';
import '../../home_screen/model/meditation_model.dart';
import '../../home_screen/service/meditation_service.dart';
import '../../home_screen/view/helpers/meditation_duration_format.dart';
import '../../home_screen/view/helpers/weekly_meditation_stats_helper.dart';
import '../../subscription/controller/subscription_controller.dart';

/// Meditation tab: feature unlock state and pull-to-refresh for plan sync.
class MeditationHomeController extends GetxController {
  final RxBool refreshingFeatures = false.obs;
  final RxBool weeklyLoading = true.obs;
  final RxList<int> dailySeconds = List<int>.filled(7, 0).obs;
  final RxInt weekTotalSeconds = 0.obs;
  final RxInt weekTotalSessions = 0.obs;
  final RxString weekAverageLabel = '—'.obs;

  static const Duration _weeklyApiTimeout = Duration(seconds: 14);

  @override
  void onInit() {
    super.onInit();
    Future.microtask(refreshFeatures);
    Future.microtask(loadWeeklyReport);
  }

  static DateTime _weekStartMonday(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  static bool _hasDailyActivity(MeditationWeeklyStats stats) {
    if (stats.totalDurationSeconds > 0 || stats.totalSessions > 0) {
      return true;
    }
    return stats.dailyData.any(
      (d) =>
          d.totalDurationSeconds > 0 ||
          d.sessions.isNotEmpty,
    );
  }

  /// One weekly `/meditation/weekly-data` fetch (with timeout), cache-first UI.
  Future<void> loadWeeklyReport() async {
    final weekStart = _weekStartMonday(DateTime.now());
    final hasUiData =
        weekTotalSeconds.value > 0 || dailySeconds.any((s) => s > 0);
    if (!hasUiData) {
      weeklyLoading.value = true;
    }

    try {
      final cached = await MeditationService.loadCachedWeeklyStats();
      if (cached != null) {
        await _applyWeeklyStats(weekStart, cached);
        weeklyLoading.value = false;
      }

      MeditationWeeklyStats? live = await _fetchWeeklyStats(weekStart);
      if (live == null || !_hasDailyActivity(live)) {
        final fallback = await _fetchWeeklyStats(null);
        if (fallback != null && _hasDailyActivity(fallback)) {
          live = fallback;
        }
      }

      if (live != null) {
        await _applyWeeklyStats(weekStart, live);
      }
    } catch (e, st) {
      debugPrint('[MeditationHome] loadWeeklyReport failed: $e\n$st');
    } finally {
      weeklyLoading.value = false;
    }
  }

  Future<MeditationWeeklyStats?> _fetchWeeklyStats(DateTime? weekStart) async {
    try {
      return await MeditationService.getWeeklyStats(weekStart: weekStart)
          .timeout(_weeklyApiTimeout);
    } on TimeoutException {
      debugPrint(
        '[MeditationHome] weekly-data timed out '
        '(weekStart=${weekStart?.toIso8601String() ?? "default"})',
      );
      return null;
    } catch (e) {
      debugPrint('[MeditationHome] weekly-data error: $e');
      return null;
    }
  }

  Future<void> _applyWeeklyStats(
    DateTime weekStart,
    MeditationWeeklyStats stats,
  ) async {
    final breakdown = List<int>.filled(7, 0);
    WeeklyMeditationStatsHelper.fillDailySecondsFromWeekly(
      stats: stats,
      weekStart: weekStart,
      dailySeconds: breakdown,
    );
    await WeeklyMeditationStatsHelper.mergeInProgressSession(
      breakdown,
      weekStart,
    );

    dailySeconds.assignAll(breakdown);

    var totalSec = stats.totalDurationSeconds;
    final summed = breakdown.fold<int>(0, (a, b) => a + b);
    if (summed > totalSec) totalSec = summed;

    var sessions = stats.totalSessions;
    if (sessions <= 0 && stats.dailyData.isNotEmpty) {
      sessions = stats.dailyData.fold<int>(
        0,
        (a, d) => a + d.totalSessions,
      );
    }

    weekTotalSeconds.value = totalSec;
    weekTotalSessions.value = sessions;

    if (sessions > 0 && totalSec > 0) {
      weekAverageLabel.value = MeditationDurationFormat.display(
        totalSec ~/ sessions,
      );
    } else {
      weekAverageLabel.value = '—';
    }
  }

  Future<void> refreshFeatures() async {
    if (!Get.isRegistered<SubscriptionController>()) return;
    if (refreshingFeatures.value) return;
    refreshingFeatures.value = true;
    try {
      final controller = SubscriptionController.to;
      await Future.wait([
        controller.loadPlans(),
        controller.refreshMeditationFeatures(),
      ], eagerError: false);
    } finally {
      refreshingFeatures.value = false;
    }
  }

  bool isFeatureUnlocked(String featureKey) {
    if (ProductUiConfig.hideSubscriptionUi) return true;
    if (!Get.isRegistered<SubscriptionController>()) return false;
    final features = SubscriptionController.to.meditationFeatures;
    return features[featureKey] == true;
  }

  /// Clears meditation weekly cache (e.g. after logout); used by shell.
  static Future<void> clearWeeklyCache() =>
      MeditationService.clearCachedWeeklyData();
}