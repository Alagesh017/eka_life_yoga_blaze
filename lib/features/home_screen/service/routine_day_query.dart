import 'dart:convert';

import '../../../app/common/utils/timezone_utils.dart';
import '../../../app/core/config/globals.dart';

/// Read the user's preferred ISO weekdays (Mon=1 .. Sun=7) from SharedPreferences.
List<int> readUserWeekdayPrefsFromPrefs() {
  final jsonStr = Globals.sharedPreferences.getString('day_list_json');
  List<int> days = [];
  if (jsonStr != null && jsonStr.isNotEmpty) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        days = decoded
            .map((e) {
              if (e is int) return e;
              if (e is num) return e.toInt();
              if (e is String) return int.tryParse(e) ?? -1;
              return -1;
            })
            .where((e) => e >= 1 && e <= 7)
            .toList();
      }
    } catch (_) {}
  }
  if (days.isEmpty) {
    final strList =
        Globals.sharedPreferences.getStringList('day_list') ?? const [];
    days = strList
        .map((s) => int.tryParse(s) ?? -1)
        .where((e) => e >= 1 && e <= 7)
        .toList();
  }
  return days;
}

/// Query params for `/yoga-routines/basic/:id` to return only one day's slot.
Map<String, dynamic> buildRoutineDayQueryParams({
  int? isoWeekday,
  List<int>? dayPrefs,
  bool dayOnly = true,
}) {
  final qp = <String, dynamic>{
    'tz': TimezoneUtils.deviceTz(),
  };
  if (dayOnly) {
    qp['day_only'] = '1';
    qp['iso_weekday'] = isoWeekday ?? DateTime.now().weekday;
  } else if (isoWeekday != null) {
    qp['iso_weekday'] = isoWeekday;
  }
  // Explicit `dayPrefs` (even empty) skips falling back to stored user prefs.
  final prefs =
      dayPrefs != null ? dayPrefs : readUserWeekdayPrefsFromPrefs();
  if (prefs.isNotEmpty) {
    qp['day_prefs'] = prefs.join(',');
  }
  return qp;
}
