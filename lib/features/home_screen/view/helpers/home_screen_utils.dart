import 'dart:convert';

import '../../../../app/core/config/globals.dart';

class HomeScreenUtils {
  /// JSON round-trip so nested maps/lists are safe to mutate (prefs / GetX cache).
  static Map<String, dynamic> deepCloneJsonMap(Map<String, dynamic> source) {
    return jsonDecode(jsonEncode(source)) as Map<String, dynamic>;
  }

  static Uri buildRoutinesUri({
    required String routinesEndpoint,
    required String? userId,
    bool includeYoga = false,
  }) {
    final base = Uri.parse(routinesEndpoint);
    final qp = <String, String>{};
    if ((userId ?? '').isNotEmpty) qp['user_id'] = userId!;
    if (includeYoga) qp['include_yoga'] = '1';
    final isTestUser = Globals.sharedPreferences.getBool('is_test_user') ?? false;
    qp['is_test_user'] = isTestUser.toString();
    return base.replace(queryParameters: qp.isEmpty ? null : qp);
  }

  static String? extractFieldFromJson(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final k in keys) {
      final v = map[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    if (map.containsKey('data') && map['data'] is Map<String, dynamic>) {
      return extractFieldFromJson(map['data'] as Map<String, dynamic>, keys);
    }
    return null;
  }

  static List<int> extractIsoWeekdayList(dynamic raw) {
    final out = <int>[];
    if (raw is List) {
      for (final e in raw) {
        final v = int.tryParse(e.toString());
        if (v != null && v >= 1 && v <= 7) out.add(v);
      }
    }
    return out;
  }

  /// Sorted unique ISO weekdays (Mon=1 … Sun=7).
  static List<int> normalizeIsoWeekdayList(List<int> days) {
    final seen = <int>{};
    final out = <int>[];
    for (final d in days) {
      if (d < 1 || d > 7) continue;
      if (seen.add(d)) out.add(d);
    }
    out.sort();
    return out;
  }

  /// Maps routine `days_list` → weekday for each `yoga_metadata` slot (`day 1`, `day 2`, …).
  /// Custom routines store real ISO weekdays in `days_list`, not ordinal 1,2,3…
  static List<int> scheduleWeekdaysForRoutine(
    Map<String, dynamic> routine, {
    required int metaSlotCount,
    List<int> userPrefs = const [],
  }) {
    final prefRaw = routine['day_preference'] ?? routine['dayPreference'];
    final pref =
        (prefRaw is String) ? prefRaw.toLowerCase().trim() : '';
    final listRaw = routine['days_list'] ?? routine['daysList'];

    if (pref == 'selected' || pref == 'custom') {
      final fromRoutine = normalizeIsoWeekdayList(extractIsoWeekdayList(listRaw));
      if (fromRoutine.isNotEmpty) {
        final n = metaSlotCount > 0 ? metaSlotCount : fromRoutine.length;
        if (fromRoutine.length >= n) {
          return fromRoutine.take(n).toList();
        }
        return fromRoutine;
      }
    }

    if (listRaw is List) {
      final iso = normalizeIsoWeekdayList(extractIsoWeekdayList(listRaw));
      if (iso.isNotEmpty) {
        final n = metaSlotCount > 0 ? metaSlotCount : iso.length;
        return iso.take(n).toList();
      }
    }

    final prefs = normalizeIsoWeekdayList(userPrefs);
    if (prefs.isNotEmpty && metaSlotCount > 0) {
      return prefs.take(metaSlotCount).toList();
    }
    if (metaSlotCount > 0) {
      return List<int>.generate(metaSlotCount, (i) => i + 1);
    }
    return prefs;
  }

  static int countMetaDays(Map<String, dynamic> meta) {
    if (meta.isEmpty) return 0;
    var maxIndex = 0;
    for (final k in meta.keys) {
      final m = RegExp(r'(\d+)').firstMatch(k);
      if (m != null) {
        final v = int.tryParse(m.group(1)!);
        if (v != null && v > maxIndex) maxIndex = v;
      }
    }
    if (maxIndex > 0) return maxIndex;
    return meta.length;
  }
}
