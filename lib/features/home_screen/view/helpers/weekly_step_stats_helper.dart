import 'package:get/get.dart';

import '../../../../app/core/http_client_interface/api_client.dart';
import '../../../step_counter/step_counter_service.dart';
import '../../service/meditation_service.dart';
import 'activity_share_metrics_helper.dart';
import 'routine_today_progress_helper.dart';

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
    return RoutineTodayProgressHelper.resolveProgressUserId();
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

    final byDate = <String, ({int steps, double kcal})>{};

    final service = _resolveStepService();
    if (uid.isNotEmpty && service != null) {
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
          final steps = _readSteps(map['steps']);
          final kcal = _readCalories(map, steps);
          final existing = byDate[dateStr];
          if (existing == null || steps > existing.steps) {
            byDate[dateStr] = (steps: steps, kcal: kcal);
          }
        }
      } catch (_) {}

      final todayKey = _dateKey(DateTime.now());
      try {
        final todayRow = await service.getStepDataByDate(
          userId: uid,
          date: todayKey,
        );
        if (todayRow != null) {
          final map = Map<String, dynamic>.from(todayRow);
          final steps = _readSteps(map['steps']);
          final kcal = _readCalories(map, steps);
          final existing = byDate[todayKey];
          if (existing == null || steps > existing.steps) {
            byDate[todayKey] = (steps: steps, kcal: kcal);
          }
        }
      } catch (_) {}
    }

    final localSteps = ActivityShareMetricsHelper.readDisplaySteps();
    final todayKey = _dateKey(DateTime.now());
    final localEntry = byDate[todayKey];
    if (localSteps > (localEntry?.steps ?? 0)) {
      byDate[todayKey] = (
        steps: localSteps,
        kcal: localSteps * kCaloriesPerStep,
      );
    }

    double totalStepKcal = 0;
    for (var i = 0; i < 7; i++) {
      final day = normalizedStart.add(Duration(days: i));
      final key = _dateKey(day);
      final entry = byDate[key];
      if (entry == null) continue;
      dailySteps[i] = entry.steps;
      dailyStepKcal[i] = entry.kcal;
      totalStepKcal += entry.kcal;
    }

    return totalStepKcal;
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
