import '../../service/meditation_service.dart';
import 'weekly_step_stats_helper.dart';

/// Parsed meditation + steps from GET /home/weekly-progress.
class HomeWeeklyProgressBundle {
  const HomeWeeklyProgressBundle({
    required this.dailyMeditationSeconds,
    required this.meditationWeekSeconds,
    required this.dailySteps,
    required this.dailyStepKcal,
    required this.stepWeekKcal,
  });

  final List<int> dailyMeditationSeconds;
  final int meditationWeekSeconds;
  final List<int> dailySteps;
  final List<double> dailyStepKcal;
  final double stepWeekKcal;
}

class HomeWeeklyProgressHelper {
  HomeWeeklyProgressHelper._();

  /// Fills 7-day step arrays from API `steps_daily` list (Mon–Sun).
  static void applyStepsDailyList({
    required dynamic stepsRaw,
    required DateTime weekStart,
    required List<int> dailySteps,
    required List<double> dailyStepKcal,
  }) {
    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    for (var i = 0; i < 7; i++) {
      dailySteps[i] = 0;
      dailyStepKcal[i] = 0;
    }
    if (stepsRaw is! List) return;

    for (final row in stepsRaw) {
      if (row is! Map) continue;
      final map = Map<String, dynamic>.from(row);
      final key = MeditationService.normalizeDateKey(map['date']);
      if (key.isEmpty) continue;
      final parsed = DateTime.tryParse(key);
      if (parsed == null) continue;
      final idx = DateTime(parsed.year, parsed.month, parsed.day)
          .difference(normalizedStart)
          .inDays;
      if (idx < 0 || idx > 6) continue;
      final steps = (map['steps'] as num?)?.toInt() ?? 0;
      final kcal = (map['calories'] as num?)?.toDouble() ??
          steps * WeeklyStepStatsHelper.kCaloriesPerStep;
      if (steps >= dailySteps[idx]) {
        dailySteps[idx] = steps;
        dailyStepKcal[idx] = kcal;
      }
    }
  }

  static String _dateKey(DateTime d) {
    return '${d.year}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static int _daySecondsFromMap(Map<String, dynamic> dayMap) {
    var total = (dayMap['total_duration'] as num?)?.toInt() ??
        (dayMap['totalDurationSeconds'] as num?)?.toInt() ??
        (dayMap['duration'] as num?)?.toInt() ??
        0;
    if (total > 0) return total;
    final sessions = dayMap['sessions'];
    if (sessions is! List || sessions.isEmpty) return 0;
    var sum = 0;
    for (final raw in sessions) {
      if (raw is! Map) continue;
      final s = Map<String, dynamic>.from(raw);
      sum += (s['duration'] as num?)?.toInt() ??
          (s['durationSeconds'] as num?)?.toInt() ??
          0;
    }
    return sum;
  }

  static HomeWeeklyProgressBundle? fromApiResponse(
    Map<String, dynamic> response,
    DateTime weekStart,
  ) {
    if (response['success'] != true) return null;

    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day);

    final dailyMeditation = List<int>.filled(7, 0);
    final meditationRaw = response['meditation_weekly'];
    var meditationWeekTotal = 0;
    if (meditationRaw is Map) {
      final weekly = Map<String, dynamic>.from(meditationRaw);
      meditationWeekTotal = (weekly['duration'] as num?)?.toInt() ?? 0;
      final daily = weekly['daily'];
      final byDate = <String, int>{};
      if (daily is Map) {
        for (final entry in daily.entries) {
          if (entry.value is! Map) continue;
          final dayMap = Map<String, dynamic>.from(entry.value as Map);
          final key = MeditationService.normalizeDateKey(
            dayMap['date'] ?? entry.key,
          );
          if (key.isEmpty) continue;
          final sec = _daySecondsFromMap(dayMap);
          if (sec > (byDate[key] ?? 0)) byDate[key] = sec;
        }
      }
      for (var i = 0; i < 7; i++) {
        final key = _dateKey(normalizedStart.add(Duration(days: i)));
        dailyMeditation[i] = byDate[key] ?? 0;
      }
    }

    final dailySteps = List<int>.filled(7, 0);
    final dailyStepKcal = List<double>.filled(7, 0);
    applyStepsDailyList(
      stepsRaw: response['steps_daily'],
      weekStart: normalizedStart,
      dailySteps: dailySteps,
      dailyStepKcal: dailyStepKcal,
    );

    var stepWeekKcal = 0.0;
    for (final k in dailyStepKcal) {
      stepWeekKcal += k;
    }

    var medSum = 0;
    for (final s in dailyMeditation) {
      medSum += s;
    }
    if (medSum > 0) {
      meditationWeekTotal = medSum;
    }

    return HomeWeeklyProgressBundle(
      dailyMeditationSeconds: dailyMeditation,
      meditationWeekSeconds: meditationWeekTotal,
      dailySteps: dailySteps,
      dailyStepKcal: dailyStepKcal,
      stepWeekKcal: stepWeekKcal,
    );
  }
}
