import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/core/shell/home_shell_controller.dart';
import '../../../../app/navigation/routes/routes.dart';
import '../../../step_counter/step_counter_page.dart';
import '../../../yoga/activity_page/activity_page.dart';
import '../meditation_home_page.dart';

/// Opens step counter or meditation from home promo cards.
class HomeActivityNavigation {
  HomeActivityNavigation._();

  static void openSteps(BuildContext context) {
    _openShellTab(context, HomeShellController.stepsTabIndex, fallback: () {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => StepCounterPage()),
      );
    });
  }

  static void openActivity(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const YogaActivityPage(allowNavigatorPop: true),
      ),
    );
  }

  static void openMeditation(BuildContext context) {
    _openShellTab(context, HomeShellController.meditationTabIndex, fallback: () {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MeditationHomePage()),
      );
    });
  }

  static void _openShellTab(
    BuildContext context,
    int index, {
    required VoidCallback fallback,
  }) {
    if (Get.isRegistered<HomeShellController>()) {
      Get.find<HomeShellController>().openTab(index);
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('${Routes.yogaHome}?tab=$index');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<HomeShellController>()) {
          Get.find<HomeShellController>().openTab(index);
        }
      });
      return;
    }

    fallback();
  }
}
