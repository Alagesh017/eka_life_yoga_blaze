import 'package:get/get.dart';

import '../../../../app/common/utils/timezone_utils.dart';
import '../../../step_counter/step_counter_display_helper.dart';
import '../../../yoga/camera_view/services/routine_progress_service.dart';
import '../../controller/home_controller.dart';
import '../../service/routine_service.dart';
import 'routine_today_progress_helper.dart';

class TodayRoutineShareProgress {
  final int done;
  final int total;
  const TodayRoutineShareProgress({required this.done, required this.total});
}

/// Builds step + yoga metrics for the daily activity share card.
class ActivityShareMetricsHelper {
  ActivityShareMetricsHelper._();

  static int readDisplaySteps() =>
      StepCounterDisplayHelper.readTodayDisplaySteps();

  static double todayYogaKcal(HomeController controller) {
    final todayIndex = DateTime.now().weekday - 1;
    final daily = controller.state.dailyYogaKcalData;
    if (todayIndex >= 0 && todayIndex < daily.length) {
      return daily[todayIndex];
    }
    return 0;
  }

  static double totalShareCalories({
    required int steps,
    required double yogaKcal,
  }) {
    return (steps * 0.04) + yogaKcal;
  }

  static List<Map<String, dynamic>> todayScheduledEntriesForRoutine(
    HomeController controller,
    int selectedRoutineId,
  ) {
    if (selectedRoutineId <= 0) return const [];

    final routine = controller.getRoutineById(selectedRoutineId);
    final fromRoutine =
        RoutineTodayProgressHelper.todayYogaEntriesFromRoutine(routine);
    if (fromRoutine.isNotEmpty) return fromRoutine;

    final todayEntries =
        controller.state.routinesByDayId[DateTime.now().weekday] ?? [];
    for (final dayEntry in todayEntries) {
      final rawRoutine = dayEntry['routine'];
      final rawId = rawRoutine is Map
          ? rawRoutine['routine_yoga_id'] ??
              rawRoutine['id'] ??
              rawRoutine['routine_id'] ??
              rawRoutine['routineId']
          : null;
      final routineId = rawId is int ? rawId : int.tryParse('$rawId');
      if (routineId == selectedRoutineId) {
        return (dayEntry['entries'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            const [];
      }
    }

    return const [];
  }

  static int todayYogaTotalForRoutine(
    HomeController controller,
    int selectedRoutineId,
  ) {
    final entries =
        todayScheduledEntriesForRoutine(controller, selectedRoutineId);
    return entries.length;
  }

  /// Same "poses worked out today" count as [TodayProgressCard] on routine detail.
  static Future<TodayRoutineShareProgress> fetchTodayRoutineProgress(
    HomeController controller,
  ) async {
    final selectedRoutineId = controller.selectedRoutineId;
    if (selectedRoutineId <= 0) {
      return const TodayRoutineShareProgress(done: 0, total: 0);
    }

    final userId = RoutineTodayProgressHelper.resolveProgressUserId();
    if (userId.isEmpty) {
      return TodayRoutineShareProgress(
        done: 0,
        total: todayYogaTotalForRoutine(controller, selectedRoutineId),
      );
    }

    var scheduledEntries =
        todayScheduledEntriesForRoutine(controller, selectedRoutineId);

    if (scheduledEntries.isEmpty && Get.isRegistered<RoutineService>()) {
      try {
        final fetched = await Get.find<RoutineService>().getSingleRoutine(
          selectedRoutineId,
          userId: userId,
          protected: true,
          dayOnly: true,
        );
        if (fetched != null && fetched.isNotEmpty) {
          controller.state.routineById[selectedRoutineId] = fetched;
          scheduledEntries =
              RoutineTodayProgressHelper.todayYogaEntriesFromRoutine(fetched);
        }
      } catch (_) {}
    }

    final total = scheduledEntries.isNotEmpty
        ? scheduledEntries.length
        : todayYogaTotalForRoutine(controller, selectedRoutineId);

    final scheduledIds =
        RoutineTodayProgressHelper.scheduledYogaIdsFromEntries(scheduledEntries);

    if (!Get.isRegistered<RoutineProgressService>()) {
      return TodayRoutineShareProgress(done: 0, total: total);
    }

    try {
      final data = await Get.find<RoutineProgressService>().getRoutineRecords(
        userId,
        selectedRoutineId,
        date: RoutineTodayProgressHelper.todayDateKey(),
        tz: TimezoneUtils.deviceTz(),
      );
      final recordYogas =
          List<Map<String, dynamic>>.from(data['yogas'] as List? ?? []);
      final done = RoutineTodayProgressHelper.countWorkedOutPoses(
        recordYogas: recordYogas,
        scheduledYogaIds: scheduledIds.isEmpty ? null : scheduledIds,
      );
      final cappedTotal = total > 0 ? total : scheduledIds.length;
      return TodayRoutineShareProgress(
        done: cappedTotal > 0 ? done.clamp(0, cappedTotal) : done,
        total: cappedTotal > 0 ? cappedTotal : total,
      );
    } catch (_) {
      return TodayRoutineShareProgress(done: 0, total: total);
    }
  }
}
