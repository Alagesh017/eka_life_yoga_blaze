import 'package:get/get.dart';

import '../../../../app/common/utils/timezone_utils.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../step_counter/step_counter_service.dart';
import '../../service/home_service.dart';
import '../../service/meditation_service.dart';
import 'activity_share_metrics_helper.dart';
import 'home_weekly_progress_helper.dart';
import 'weekly_steps_chart_cache.dart';

/// Merges step-counter history into the home "This Week" charts.
class WeeklyStepStatsHelper {
  WeeklyStepStatsHelper._();

  static const double kCaloriesPerStep = 0.04;

  static String _dateKey(DateTime d) {
    return MeditationService.normalizeDateKey(d);
  }

  static String _resolveUserId(String? preferredUserId) {
    final trimmed = preferredUserId?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    return Globals.sharedPreferences.getString('user_id')?.trim() ??
        Globals.sharedPreferences.getString('email')?.trim() ??
        Globals.sharedPreferences.getString('uid')?.trim() ??
        '';
  }

  static StepCounterService? _resolveStepService() {
    try {
      if (!Get.isRegistered<StepCounterService>() &&
          Get.isRegistered<APIClient>()) {
        Get.put(StepCounterService(Get.find<APIClient>()), permanent: true);
      }
      return Get.find<StepCounterService>();
    } catch (_) {
      return null;
    }
  }

  static int _readSteps(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    return int.tryParse('$raw') ?? 0;
  }

  static double _readCalories(Map<String, dynamic> row, int steps) {
    final raw = row['calories'];
    if (raw is num) return raw.toDouble();
    return steps * kCaloriesPerStep;
  }

  static String _normalizeRowDate(dynamic raw) {
    final key = MeditationService.normalizeDateKey(raw);
    return key;
  }

  /// Fills [dailySteps] and [dailyStepKcal] (length 7, Mon–Sun) and returns
  /// total step calories for the week.
  static Future<double> loadWeekStepBreakdown({
    required String userId,
    required DateTime weekStart,
    required List<int> dailySteps,
    required List<double> dailyStepKcal,
  }) async {
    for (var i = 0; i < 7; i++) {
      dailySteps[i] = 0;
      dailyStepKcal[i] = 0;
    }

    final uid = _resolveUserId(userId);
    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    final from = _dateKey(normalizedStart);
    final to = _dateKey(normalizedStart.add(const Duration(days: 6)));

    var loadedFromApi = false;
    final tz = TimezoneUtils.deviceTz();

    if (Get.isRegistered<HomeService>()) {
      try {
        final home = Get.find<HomeService>();
        final res = await home.getHomeStepsWeek(
          tz: tz,
          weekStart: normalizedStart,
        );
        if (res != null) {
          HomeWeeklyProgressHelper.applyStepsDailyList(
            stepsRaw: res['steps_daily'],
            weekStart: normalizedStart,
            dailySteps: dailySteps,
            dailyStepKcal: dailyStepKcal,
          );
          loadedFromApi = true;
        }
      } catch (_) {}
    }

    final service = _resolveStepService();
    if (!loadedFromApi && uid.isNotEmpty && service != null) {
      try {
        final history = await service.getStepHistory(
          userId: uid,
          fromDate: from,
          toDate: to,
          limit: 14,
        );
        for (final row in history) {
          final map = Map<String, dynamic>.from(row);
          final dateStr = _normalizeRowDate(map['date']);
          if (dateStr.isEmpty) continue;
          final parsed = DateTime.tryParse(dateStr);
          if (parsed == null) continue;
          final idx = DateTime(parsed.year, parsed.month, parsed.day)
              .difference(normalizedStart)
              .inDays;
          if (idx < 0 || idx > 6) continue;
          final steps = _readSteps(map['steps']);
          final kcal = _readCalories(map, steps);
          if (steps >= dailySteps[idx]) {
            dailySteps[idx] = steps;
            dailyStepKcal[idx] = kcal;
          }
        }
        loadedFromApi = dailySteps.any((s) => s > 0);
      } catch (_) {}
    }

    _overlayLocalTodayOnly(
      dailySteps: dailySteps,
      dailyStepKcal: dailyStepKcal,
      weekStart: normalizedStart,
    );

    double totalStepKcal = 0;
    for (var i = 0; i < 7; i++) {
      totalStepKcal += dailyStepKcal[i];
    }

    WeeklyStepsChartCache.write(
      weekStart: normalizedStart,
      dailySteps: List<int>.from(dailySteps),
      dailyStepKcal: List<double>.from(dailyStepKcal),
    );

    return totalStepKcal;
  }

  /// One GET /step_data/{user}?from_date=&to_date= (not bundled with yoga metadata).
  static Future<void> fetchWeekStepsChartOnly({
    required String userId,
    required DateTime weekStart,
    required List<int> dailySteps,
    required List<double> dailyStepKcal,
  }) async {
    await loadWeekStepBreakdown(
      userId: userId,
      weekStart: weekStart,
      dailySteps: dailySteps,
      dailyStepKcal: dailyStepKcal,
    );
  }

  static void _overlayLocalTodayOnly({
    required List<int> dailySteps,
    required List<double> dailyStepKcal,
    required DateTime weekStart,
  }) {
    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final idx = todayOnly.difference(normalizedStart).inDays;
    if (idx < 0 || idx > 6) return;

    final localSteps = ActivityShareMetricsHelper.readDisplaySteps();
    if (localSteps <= dailySteps[idx]) return;
    dailySteps[idx] = localSteps;
    dailyStepKcal[idx] = localSteps * kCaloriesPerStep;
  }

  /// Keeps on-device step count in sync when API bundle is slightly behind.
  static void overlayLocalTodaySteps({
    required List<int> dailySteps,
    required List<double> dailyStepKcal,
    required DateTime weekStart,
  }) {
    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    final today = DateTime.now();
    final idx = DateTime(today.year, today.month, today.day)
        .difference(normalizedStart)
        .inDays;
    if (idx < 0 || idx > 6) return;
    final localSteps = ActivityShareMetricsHelper.readDisplaySteps();
    if (localSteps <= dailySteps[idx]) return;
    dailySteps[idx] = localSteps;
    dailyStepKcal[idx] = localSteps * kCaloriesPerStep;
  }

  static double sumStepKcal(List<double> dailyStepKcal) {
    var total = 0.0;
    for (final k in dailyStepKcal) {
      total += k;
    }
    return total;
  }
}
