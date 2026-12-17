import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/core/config/env_config.dart';
import '../../../../app/core/config/globals.dart';
import '../../../../app/core/org/org_membership_prefs.dart';
import '../../../../app/core/shell/home_shell_controller.dart';
import '../../../../app/navigation/routes/routes.dart';
import '../../controller/home_controller.dart';
import '../../view/routine_selection_page.dart';

final String homeRoutinesEndpoint = '${EnvConfig.baseUrl}/yoga-routines/basic';
final String homeYogaDetailsEndpoint = '${EnvConfig.baseUrl}/yoga_main';

Future<List<int>> _readUserDayPrefs() async {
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

/// Opens the same routine picker bottom sheet used on the yoga home tab.
Future<void> showHomeRoutineSelectModal(
  BuildContext context, {
  bool allowWhenSelected = true,
}) async {
  if (OrgMembershipPrefs.lockMemberProgram) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Routine and workout days are managed by your organisation.',
        ),
      ),
    );
    return;
  }

  final userId = Globals.sharedPreferences.getString('user_id');
  final routineIdBefore =
      Globals.sharedPreferences.getInt('selected_routine') ??
          Globals.sharedPreferences.getInt('selectedRoutineId') ??
          Globals.sharedPreferences.getInt('selected_routine_id');
  final dayPrefsBefore = await _readUserDayPrefs();
  if (!context.mounted) return;

  final bool? changed = await RoutineSelectionPage.open(
    context,
    allowWhenSelected: allowWhenSelected,
  );

  if (!context.mounted) return;

  final routineIdAfter =
      Globals.sharedPreferences.getInt('selected_routine') ??
          Globals.sharedPreferences.getInt('selectedRoutineId') ??
          Globals.sharedPreferences.getInt('selected_routine_id');
  final dayPrefsAfter = await _readUserDayPrefs();
  final dayPrefsChanged =
      dayPrefsBefore.length != dayPrefsAfter.length ||
          !dayPrefsBefore.every((day) => dayPrefsAfter.contains(day));
  final routineChanged = changed == true || routineIdBefore != routineIdAfter;

  if (routineChanged ||
      (dayPrefsChanged && routineIdAfter != null && routineIdAfter > 0)) {
    if (Get.isRegistered<HomeController>()) {
      await HomeController.to.refreshUserDayPrefs();
      final uid = userId ?? HomeController.to.state.userId.value;
      if (uid.isNotEmpty) {
        await HomeController.to.fetchRoutinesForUser(uid, awaitRefresh: true);
      } else {
        await HomeController.to.fetchRoutines(awaitRefresh: true);
      }
      HomeController.to.state.progressRefreshTrigger.value++;
    }
  }
}

/// After a full routine in the camera flow: yoga home tab + routine picker.
Future<void> navigateHomeAndOpenRoutineSelect() async {
  if (Get.isRegistered<HomeShellController>()) {
    Get.find<HomeShellController>().currentIndex.value = 0;
  }

  if (Get.isRegistered<HomeController>()) {
    unawaited(Get.find<HomeController>().triggerProgressRefresh());
  }

  final ctx = Get.key.currentContext;
  if (ctx == null || !ctx.mounted) return;

  final rootNav = Navigator.of(ctx, rootNavigator: true);
  while (rootNav.canPop()) {
    rootNav.pop();
  }

  final router = GoRouter.maybeOf(ctx);
  if (router != null) {
    router.go(Routes.yogaHome);
  } else if (Get.isRegistered<HomeShellController>()) {
    Get.find<HomeShellController>().openTab(HomeShellController.homeTabIndex);
  }

  await Future<void>.delayed(const Duration(milliseconds: 350));

  final homeCtx = Get.key.currentContext;
  if (homeCtx == null || !homeCtx.mounted) return;
  await showHomeRoutineSelectModal(homeCtx, allowWhenSelected: true);
}
