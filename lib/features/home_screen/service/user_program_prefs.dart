import 'dart:convert';

import '../../../app/core/config/globals.dart';

/// Apply server user fields (day_list, selected_routine, details) to local prefs.
/// Same shape as login response or GET /users/:id `user` object.
Future<void> applyUserProgramFromServer(Map<String, dynamic> response) async {
  final dynamic srRaw =
      response['selected_routine'] ?? response['selected_routine_id'];
  int? selectedRoutine;
  if (srRaw is int) {
    selectedRoutine = srRaw;
  } else if (srRaw is num) {
    selectedRoutine = srRaw.toInt();
  } else if (srRaw is String) {
    selectedRoutine = int.tryParse(srRaw);
  }

  if (selectedRoutine != null && selectedRoutine > 0) {
    await Globals.sharedPreferences.setInt('selected_routine', selectedRoutine);
    await Globals.sharedPreferences.setInt('selected_routine_id', selectedRoutine);
    await Globals.sharedPreferences.setInt('selectedRoutineId', selectedRoutine);
  } else {
    await Globals.sharedPreferences.remove('selected_routine');
    await Globals.sharedPreferences.remove('selected_routine_id');
    await Globals.sharedPreferences.remove('selectedRoutineId');
    await Globals.sharedPreferences.remove('selectedRoutineJson');
    await Globals.sharedPreferences.remove('selectedRoutineName');
    await Globals.sharedPreferences.remove('selectedRoutineLevel');
  }

  final dynamic routineDetails = response['selected_routine_details'];
  if (routineDetails is Map<String, dynamic>) {
    final merged = Map<String, dynamic>.from(routineDetails);
    final ps = response['routine_program_start_date'];
    final pe = response['routine_program_end_date'];
    if (ps is String && ps.isNotEmpty) merged['start_date'] = ps;
    if (pe is String && pe.isNotEmpty) merged['end_date'] = pe;
    if (merged['program_days'] == null && ps is String && pe is String) {
      final start = DateTime.tryParse(ps);
      final end = DateTime.tryParse(pe);
      if (start != null && end != null) {
        merged['program_days'] = end.difference(start).inDays + 1;
      }
    }
    await Globals.sharedPreferences.setString(
      'selectedRoutineJson',
      jsonEncode(merged),
    );
    final routineName = routineDetails['routine_yoga_name'];
    if (routineName is String && routineName.isNotEmpty) {
      await Globals.sharedPreferences.setString('selectedRoutineName', routineName);
    }
    final level = routineDetails['difficulty_level'];
    if (level is String && level.isNotEmpty) {
      await Globals.sharedPreferences.setString('selectedRoutineLevel', level);
    }
  } else if (selectedRoutine == null || selectedRoutine <= 0) {
    await Globals.sharedPreferences.remove('selectedRoutineJson');
  }

  final dynamic dayListRaw = response['day_list'];
  List<int> dayList = [];
  if (dayListRaw is List) {
    dayList = dayListRaw
        .map((e) {
          if (e is int) return e;
          if (e is num) return e.toInt();
          if (e is String) return int.tryParse(e) ?? -1;
          return -1;
        })
        .where((e) => e >= 1 && e <= 7)
        .toList();
  }
  dayList = dayList.toSet().toList()..sort();

  await Globals.sharedPreferences.setStringList(
    'day_list',
    dayList.map((e) => e.toString()).toList(),
  );
  await Globals.sharedPreferences.setString('day_list_json', jsonEncode(dayList));
}
