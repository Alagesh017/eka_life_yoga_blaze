import '../../model/meditation_model.dart';
import '../../service/meditation_service.dart';

/// Loads meditation minutes/seconds for the home "This Week" mini charts
/// (same source as [MeditationTrackingScreen]).
class WeeklyMeditationStatsHelper {
  WeeklyMeditationStatsHelper._();

  static String _dateKey(DateTime d) {
    return '${d.year}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static int _secondsForDay(MeditationDayData day) {
    var seconds = day.totalDurationSeconds;
    if (seconds > 0) return seconds;
    if (day.sessions.isEmpty) return 0;
    return day.sessions.fold<int>(
      0,
      (sum, s) => sum + s.durationSeconds,
    );
  }

  static bool _hasDailyData(MeditationWeeklyStats stats) {
    return stats.dailyData.any((d) => _secondsForDay(d) > 0);
  }

  static Future<MeditationWeeklyStats> _loadWeeklyStats(
    DateTime weekStart,
  ) async {
    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);

    // Match [MeditationTrackingScreen]: default API call has no week_start.
    MeditationWeeklyStats stats =
        await MeditationService.getWeeklyStats(weekStart: null);

    if (!_hasDailyData(stats)) {
      final withWeek = await MeditationService.getWeeklyStats(
        weekStart: normalizedStart,
      );
      if (_hasDailyData(withWeek)) {
        stats = withWeek;
      }
    }

    if (!_hasDailyData(stats)) {
      final cached = await MeditationService.loadCachedWeeklyStats();
      if (cached != null && _hasDailyData(cached)) {
        stats = cached;
      }
    }

    return stats;
  }

  static Future<void> mergeInProgressSession(
    List<int> dailySeconds,
    DateTime weekStart,
  ) async {
    final current = await MeditationService.getCurrentSession();
    if (current == null) return;

    final today = DateTime.now();
    final todayKey = _dateKey(today);
    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    final dayIndex = DateTime(today.year, today.month, today.day)
        .difference(normalizedStart)
        .inDays;
    if (dayIndex < 0 || dayIndex > 6) return;

    final elapsed =
        DateTime.now().difference(current.startTime).inSeconds.clamp(0, 86400);
    final inProgressSeconds =
        current.durationSeconds > 0 ? current.durationSeconds : elapsed;
    if (inProgressSeconds <= 0) return;

    if (MeditationService.normalizeDateKey(current.startTime) == todayKey) {
      if (inProgressSeconds > dailySeconds[dayIndex]) {
        dailySeconds[dayIndex] = inProgressSeconds;
      }
    }
  }

  /// Maps [stats.dailyData] into [dailySeconds] for Mon–Sun of [weekStart].
  static void fillDailySecondsFromWeekly({
    required MeditationWeeklyStats stats,
    required DateTime weekStart,
    required List<int> dailySeconds,
  }) {
    for (var i = 0; i < 7; i++) {
      dailySeconds[i] = 0;
    }
    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    final byDate = <String, int>{};
    for (final day in stats.dailyData) {
      if (day.sessions.isEmpty && day.totalDurationSeconds <= 0) continue;
      final key = MeditationService.normalizeDateKey(day.date);
      if (key.isEmpty) continue;
      final sec = _secondsForDay(day);
      if (sec > (byDate[key] ?? 0)) {
        byDate[key] = sec;
      }
    }
    for (var i = 0; i < 7; i++) {
      final key = _dateKey(normalizedStart.add(Duration(days: i)));
      dailySeconds[i] = byDate[key] ?? 0;
    }
  }

  /// Fills [dailySeconds] (Mon–Sun) and returns total seconds for the week.
  static Future<int> loadWeekMeditationBreakdown({
    required DateTime weekStart,
    required List<int> dailySeconds,
  }) async {
    for (var i = 0; i < 7; i++) {
      dailySeconds[i] = 0;
    }

    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);

    try {
      final stats = await _loadWeeklyStats(normalizedStart);

      fillDailySecondsFromWeekly(
        stats: stats,
        weekStart: normalizedStart,
        dailySeconds: dailySeconds,
      );

      await mergeInProgressSession(dailySeconds, normalizedStart);

      var total = 0;
      for (final s in dailySeconds) {
        total += s;
      }
      if (total > 0) return total;
      return stats.totalDurationSeconds;
    } catch (_) {
      await mergeInProgressSession(dailySeconds, normalizedStart);
      return dailySeconds.fold<int>(0, (a, b) => a + b);
    }
  }
}
