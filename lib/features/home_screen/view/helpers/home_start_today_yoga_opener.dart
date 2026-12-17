import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/core/config/globals.dart';
import '../../../../app/core/shell/home_shell_controller.dart';
import '../../controller/home_controller.dart';
import 'home_routine_detail_opener.dart';
import 'home_routine_select_opener.dart';

enum TodayYogaTabKind { ready, noRoutine, restDay }

class TodayYogaTabSnapshot {
  const TodayYogaTabSnapshot._({
    required this.kind,
    this.routineId,
    this.routineName,
    this.dayKey,
    this.userId,
    this.routineMetadata,
  });

  final TodayYogaTabKind kind;
  final int? routineId;
  final String? routineName;
  final String? dayKey;
  final String? userId;
  final Map? routineMetadata;

  static const noRoutine =
      TodayYogaTabSnapshot._(kind: TodayYogaTabKind.noRoutine);

  /// Routine is selected but today is not a scheduled weekday (no day key).
  factory TodayYogaTabSnapshot.noSessionToday({
    required int routineId,
    required String routineName,
    String? userId,
    Map? routineMetadata,
  }) {
    return TodayYogaTabSnapshot._(
      kind: TodayYogaTabKind.restDay,
      routineId: routineId,
      routineName: routineName,
      userId: userId,
      routineMetadata: routineMetadata,
    );
  }

  factory TodayYogaTabSnapshot.ready({
    required int routineId,
    required String routineName,
    required String dayKey,
    String? userId,
    Map? routineMetadata,
  }) {
    return TodayYogaTabSnapshot._(
      kind: TodayYogaTabKind.ready,
      routineId: routineId,
      routineName: routineName,
      dayKey: dayKey,
      userId: userId,
      routineMetadata: routineMetadata,
    );
  }
}

/// Opens today's routine yoga list — same path as the home "lets do yoga" button.
class HomeStartTodayYogaOpener {
  HomeStartTodayYogaOpener._();

  static int? _readSelectedRoutineId() {
    return Globals.sharedPreferences.getInt('selected_routine') ??
        Globals.sharedPreferences.getInt('selectedRoutineId') ??
        Globals.sharedPreferences.getInt('selected_routine_id');
  }

  static String? _readUserId() {
    return Globals.sharedPreferences.getString('user_id') ??
        Globals.sharedPreferences.getString('uid') ??
        Globals.sharedPreferences.getString('userId');
  }

  static String? _dayKeyForToday(HomeController controller, int routineId) {
    final todayIso = DateTime.now().weekday;
    final fromSchedule = controller.dayKeyFromIsoWithSchedule(todayIso);
    if (fromSchedule != null) return fromSchedule;
    final routine = controller.getRoutineById(routineId);
    if (routine == null) return null;
    return controller.dayKeyForWeekday(routine, todayIso);
  }

  static Future<void> _refreshRoutineScheduleFromApi() async {
    if (!Get.isRegistered<HomeController>()) return;
    final controller = Get.find<HomeController>();
    final uid = controller.state.userId.value.isNotEmpty
        ? controller.state.userId.value
        : (_readUserId() ?? '');
    if (uid.isNotEmpty) {
      await controller.fetchRoutinesForUser(uid);
    } else {
      await controller.fetchRoutines();
    }
  }

  static Future<TodayYogaTabSnapshot> resolveForShellTab() async {
    if (!Get.isRegistered<HomeController>()) {
      return TodayYogaTabSnapshot.noRoutine;
    }
    final controller = Get.find<HomeController>();
    controller.resetToCurrentDay();

    var selectedRoutineId = _readSelectedRoutineId();
    if (selectedRoutineId == null || selectedRoutineId <= 0) {
      return TodayYogaTabSnapshot.noRoutine;
    }

    var mappedDayKey = _dayKeyForToday(controller, selectedRoutineId);
    if (mappedDayKey == null) {
      var routine = controller.getRoutineById(selectedRoutineId);
      if (routine == null) {
        await _refreshRoutineScheduleFromApi();
        routine = controller.getRoutineById(selectedRoutineId);
        mappedDayKey = _dayKeyForToday(controller, selectedRoutineId);
      }
      if (mappedDayKey == null) {
        final selectedRoutineName =
            Globals.sharedPreferences.getString('selectedRoutineName');
        return TodayYogaTabSnapshot.noSessionToday(
          routineId: selectedRoutineId,
          routineName: selectedRoutineName ?? 'Routine',
          userId: _readUserId(),
          routineMetadata: routine?['yoga_metadata'] as Map?,
        );
      }
    }

    var routine = controller.getRoutineById(selectedRoutineId);
    if (routine == null) {
      await _refreshRoutineScheduleFromApi();
      routine = controller.getRoutineById(selectedRoutineId);
    }

    final selectedRoutineName =
        Globals.sharedPreferences.getString('selectedRoutineName');

    return TodayYogaTabSnapshot.ready(
      routineId: selectedRoutineId,
      routineName: selectedRoutineName ?? 'Routine',
      dayKey: mappedDayKey,
      userId: _readUserId(),
      routineMetadata: routine?['yoga_metadata'] as Map?,
    );
  }

  static Future<void> open(BuildContext context) async {
    final snap = await resolveForShellTab();

    if (snap.kind == TodayYogaTabKind.noRoutine) {
      if (!context.mounted) return;
      await showHomeRoutineSelectModal(context, allowWhenSelected: true);
      return;
    }

    if (snap.kind == TodayYogaTabKind.restDay) {
      if (Get.isRegistered<HomeShellController>()) {
        Get.find<HomeShellController>().openTab(
          HomeShellController.yogaTabIndex,
          force: true,
        );
        return;
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No session scheduled for today in your routine.',
          ),
        ),
      );
      return;
    }

    if (Get.isRegistered<HomeShellController>()) {
      Get.find<HomeShellController>().openTab(
        HomeShellController.yogaTabIndex,
        force: true,
      );
      return;
    }

    if (!Get.isRegistered<HomeController>()) return;
    if (!context.mounted) return;
    final controller = Get.find<HomeController>();
    await HomeRoutineDetailOpener.open(
      context: context,
      controller: controller,
      mappedDayKey: snap.dayKey!,
      selectedRoutineId: snap.routineId!,
      selectedRoutineName: snap.routineName,
      userId: snap.userId,
      isLoadingRoutineSchedule: () => false,
      refreshRoutineScheduleFromApi: _refreshRoutineScheduleFromApi,
    );
  }
}