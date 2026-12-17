import 'dart:convert';

import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../home_screen/controller/home_controller.dart';
import '../../home_screen/view/helpers/home_screen_utils.dart';

/// Day preference helpers for AI routine apply (aligned with custom routine flow).
abstract final class AskAiDayPrefs {
  static List<int> readCurrent() {
    if (Get.isRegistered<HomeController>()) {
      final live = Get.find<HomeController>().state.userDayPrefs.toList();
      if (live.isNotEmpty) {
        return HomeScreenUtils.normalizeIsoWeekdayList(live);
      }
    }

    final jsonStr = Globals.sharedPreferences.getString('day_list_json');
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          return HomeScreenUtils.normalizeIsoWeekdayList(
            HomeScreenUtils.extractIsoWeekdayList(decoded),
          );
        }
      } catch (_) {}
    }
    final strList = Globals.sharedPreferences.getStringList('day_list') ?? [];
    return HomeScreenUtils.normalizeIsoWeekdayList(
      strList.map((s) => int.tryParse(s) ?? 0).where((e) => e > 0).toList(),
    );
  }

  static bool hasActiveRoutine() {
    final id = Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selected_routine_id') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        0;
    return id > 0;
  }

  static List<int> fromDaysField(dynamic raw) {
    return HomeScreenUtils.normalizeIsoWeekdayList(
      HomeScreenUtils.extractIsoWeekdayList(raw),
    );
  }

  static List<int> fromSuggestion(Map<String, dynamic> item) {
    var days = fromDaysField(item['days_list'] ?? item['daysList']);
    if (days.isNotEmpty) return days;

    final routineJson = item['routine_json'];
    if (routineJson is Map) {
      days = fromRoutineMap(Map<String, dynamic>.from(routineJson));
      if (days.isNotEmpty) return days;
    }

    return days;
  }

  static List<int> fromRoutineMap(Map<String, dynamic> routine) {
    return fromDaysField(routine['days_list'] ?? routine['daysList']);
  }

  static int routineDayCount(Map<String, dynamic> item, List<int> resolvedDays) {
    if (resolvedDays.isNotEmpty) return resolvedDays.length;
    final n = item['routine_day_count'] ?? item['meta_day_count'];
    if (n is num && n.toInt() > 0) return n.toInt();
    return 0;
  }

  static bool shouldSyncDays(
    List<int> oldDays,
    List<int> newDays, {
    Map<String, dynamic>? suggestion,
  }) {
    if (newDays.isNotEmpty) {
      if (oldDays.isEmpty) return true;
      return !areEqual(oldDays, newDays);
    }
    if (suggestion != null && oldDays.isNotEmpty) {
      final count = routineDayCount(suggestion, newDays);
      if (count > 0 && count != oldDays.length) return true;
    }
    return false;
  }

  static bool areEqual(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static String dayCountLabel(int count) =>
      count == 1 ? '1 day' : '$count days';

  static String scheduleSummary(
    Map<String, dynamic> item,
    List<int> resolvedDays,
  ) {
    final days = resolvedDays.isNotEmpty
        ? resolvedDays
        : fromSuggestion(item);
    final count = days.isNotEmpty ? days.length : routineDayCount(item, days);
    if (count <= 0) return 'Weekly schedule from routine';
    final names =
        days.isNotEmpty ? formatDayNames(days) : '$count yoga days / week';
    return '$count-day plan · $names';
  }

  static String formatDayNames(List<int> days) {
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return days.map((d) => names[d] ?? '$d').join(', ');
  }

  /// User-facing line: how many days and which weekdays yoga is scheduled.
  static String workoutDaysDescription(
    Map<String, dynamic> item,
    List<int> resolvedDays,
  ) {
    final days = resolvedDays.isNotEmpty
        ? resolvedDays
        : fromSuggestion(item);
    final count =
        days.isNotEmpty ? days.length : routineDayCount(item, days);
    if (days.isNotEmpty) {
      return '${dayCountLabel(days.length)} per week · ${formatDayNames(days)}';
    }
    if (count > 0) {
      return '${dayCountLabel(count)} per week (weekdays load from routine)';
    }
    return 'Weekly plan from routine data';
  }
}