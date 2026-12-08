import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../app/core/config/globals.dart';
import '../model/yoga_routine.dart';
import '../service/routine_expiry_service.dart';
import '../service/user_service.dart';
import '../widgets/routine/routine_program_duration_dialog.dart';

/// Persists selected routine — same API + prefs as legacy modal.
class RoutineSelectActions {
  static Future<bool> selectRoutine(
    BuildContext context,
    YogaRoutine routine,
  ) async {
    final isCustom = (routine.activityType ?? '')
            .toLowerCase()
            .contains('custom') ||
        (routine.routineType ?? '').toLowerCase().contains('custom');

    final rawStart = routine.startDate;
    final rawEnd = routine.endDate;
    var hasEmbeddedDates = false;
    int? embeddedProgramDays;
    String? embeddedStart;
    String? embeddedEnd;
    if (rawStart != null &&
        rawStart.isNotEmpty &&
        rawEnd != null &&
        rawEnd.isNotEmpty) {
      final s = DateTime.tryParse(rawStart);
      final e = DateTime.tryParse(rawEnd);
      if (s != null && e != null && !e.isBefore(s)) {
        hasEmbeddedDates = true;
        embeddedProgramDays = e.difference(s).inDays + 1;
        if (embeddedProgramDays < 1) embeddedProgramDays = 1;
        embeddedStart = rawStart;
        embeddedEnd = rawEnd;
      }
    }

    final programDays = isCustom &&
            hasEmbeddedDates &&
            embeddedProgramDays != null
        ? embeddedProgramDays
        : await showRoutineProgramDurationDialog(context);
    if (programDays == null || !context.mounted) return false;

    final userEmail = Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_id');
    if (userEmail == null || userEmail.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No user found. Please sign in again.')),
        );
      }
      return false;
    }

    final service = UserService();
    final ok = await service.updateSelectedRoutine(
      userId: userEmail,
      routineId: routine.id,
      programDays: programDays,
      startDate: hasEmbeddedDates && embeddedStart != null
          ? DateTime.tryParse(embeddedStart)
          : null,
      endDate:
          hasEmbeddedDates && embeddedEnd != null ? DateTime.tryParse(embeddedEnd) : null,
    );

    if (!ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Failed to save routine. Check network and try again.',
            ),
          ),
        );
      }
      return false;
    }

    await Globals.sharedPreferences.setInt('selectedRoutineId', routine.id);
    await Globals.sharedPreferences.setInt('selected_routine', routine.id);
    await Globals.sharedPreferences.setInt('selected_routine_id', routine.id);
    await Globals.sharedPreferences.setString(
      'selectedRoutineName',
      routine.name,
    );

    final routineMap = Map<String, dynamic>.from(routine.toJson());
    final Map<String, String> dates;
    if (hasEmbeddedDates && embeddedStart != null && embeddedEnd != null) {
      dates = {'start_date': embeddedStart, 'end_date': embeddedEnd};
    } else {
      dates = routineProgramDatesFromDays(programDays);
    }
    routineMap.addAll(dates);
    routineMap['startDate'] = dates['start_date'];
    routineMap['endDate'] = dates['end_date'];
    routineMap['program_days'] = programDays;

    await Globals.sharedPreferences.setString(
      'selectedRoutineJson',
      jsonEncode(routineMap),
    );
    await Globals.sharedPreferences.remove('routine_cleared_in_session');
    await RoutineExpiryService.clearDismissal();
    return true;
  }
}