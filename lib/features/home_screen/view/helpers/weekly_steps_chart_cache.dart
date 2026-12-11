import 'dart:convert';

import '../../../../app/core/config/globals.dart';

/// Disk cache so the home 7-day steps chart can paint before network returns.
class WeeklyStepsChartCache {
  WeeklyStepsChartCache._();

  static const _key = 'home_week_steps_chart_v1';

  static String _weekKey(DateTime weekStart) {
    final d = DateTime(weekStart.year, weekStart.month, weekStart.day);
    return '${d.year}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static void write({
    required DateTime weekStart,
    required List<int> dailySteps,
    required List<double> dailyStepKcal,
  }) {
    try {
      final payload = jsonEncode({
        'week_start': _weekKey(weekStart),
        'steps': dailySteps,
        'kcal': dailyStepKcal.map((e) => e.toDouble()).toList(),
        'saved_at': DateTime.now().toIso8601String(),
      });
      Globals.sharedPreferences.setString(_key, payload);
    } catch (_) {}
  }

  static ({
    DateTime weekStart,
    List<int> steps,
    List<double> kcal,
  })? read() {
    try {
      final raw = Globals.sharedPreferences.getString(_key);
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final weekStr = map['week_start'] as String?;
      if (weekStr == null || weekStr.isEmpty) return null;
      final parsed = DateTime.tryParse(weekStr);
      if (parsed == null) return null;
      final weekStart =
          DateTime(parsed.year, parsed.month, parsed.day);
      final stepsRaw = map['steps'];
      final kcalRaw = map['kcal'];
      if (stepsRaw is! List || kcalRaw is! List) return null;
      final steps = List<int>.generate(7, (i) {
        if (i >= stepsRaw.length) return 0;
        final v = stepsRaw[i];
        if (v is int) return v;
        if (v is num) return v.round();
        return int.tryParse('$v') ?? 0;
      });
      final kcal = List<double>.generate(7, (i) {
        if (i >= kcalRaw.length) return 0.0;
        final v = kcalRaw[i];
        if (v is num) return v.toDouble();
        return double.tryParse('$v') ?? 0.0;
      });
      return (weekStart: weekStart, steps: steps, kcal: kcal);
    } catch (_) {
      return null;
    }
  }
}