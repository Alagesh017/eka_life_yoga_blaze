import 'dart:convert';

import '../../../../app/core/config/globals.dart';

/// Days left in the user's N-day routine program (from [end_date] in prefs).
class RoutineProgramRemainingHelper {
  static int? daysRemaining() {
    final raw = Globals.sharedPreferences.getString('selectedRoutineJson');
    if (raw == null || raw.isEmpty) return null;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final endStr = map['end_date'] as String?;
      if (endStr == null || endStr.isEmpty) return null;

      final end = DateTime.tryParse(endStr);
      if (end == null) return null;

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final endDay = DateTime(end.year, end.month, end.day);
      final remaining = endDay.difference(today).inDays + 1;
      if (remaining <= 0) return null;
      return remaining;
    } catch (_) {
      return null;
    }
  }
}
