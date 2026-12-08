import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import '../../controller/home_controller.dart';
import '../routine_detail_route_names.dart';
import '../today_routine_detail_page.dart';

class HomeRoutineDetailOpener {
  static Future<void> open({
    required BuildContext context,
    required HomeController controller,
    required String mappedDayKey,
    required int? selectedRoutineId,
    required String? selectedRoutineName,
    required String? userId,
    required bool Function() isLoadingRoutineSchedule,
    required Future<void> Function() refreshRoutineScheduleFromApi,
  }) async {
    if (selectedRoutineId == null) return;

    // Get routine metadata from controller
    var routine = controller.getRoutineById(selectedRoutineId);

    // If routine not found, wait for any in-progress load then retry
    if (routine == null) {
      debugPrint('?? Routine not found in controller, waiting for load...');
      // Wait for existing load to finish (avoid silent bail-out)
      int waited = 0;
      while (isLoadingRoutineSchedule() && waited < 50) {
        await Future.delayed(const Duration(milliseconds: 100));
        waited++;
      }
      routine = controller.getRoutineById(selectedRoutineId);
      // If still null after waiting, fetch with user_id
      // (user-created routines need user_id to be returned)
      if (routine == null) {
        final uid = userId ?? controller.state.userId.value;
        await controller.fetchRoutinesForUser(uid);
        routine = controller.getRoutineById(selectedRoutineId);
      }
      // Last resort: raw refresh
      if (routine == null) {
        await refreshRoutineScheduleFromApi();
        routine = controller.getRoutineById(selectedRoutineId);
      }
    }

    if (routine != null) {
      debugPrint(
          '? Navigating to detail page with routine: ${routine['name'] ?? routine['routine_name'] ?? 'Unknown'}');
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: kTodayRoutineDetailRouteName),
          builder: (context) => TodayRoutineDetailPage(
            routineId: selectedRoutineId,
            routineName: selectedRoutineName ?? 'Routine',
            dayKey: mappedDayKey,
            userId: userId,
            routineMetadata: routine!['yoga_metadata'] as Map?,
          ),
        ),
      );
    } else {
      // Show error if routine still not found
      debugPrint(
          '? Routine still not found after refresh. ID: $selectedRoutineId');
      debugPrint(
          'Available routines: ${controller.state.routineById.keys.toList()}');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Routine data not available. Please try again.'),
          backgroundColor: AppColors.redAccent,
        ),
      );
    }
  }
}
