import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../shell/home_shell_controller.dart';

/// Opens the app end drawer (home shell or local scaffold).
class AppDrawerOpener {
  AppDrawerOpener._();

  static void open(BuildContext context) {
    if (Get.isRegistered<HomeShellController>()) {
      final shell = Get.find<HomeShellController>();
      final state = shell.shellScaffoldKey.currentState;
      if (state != null && state.hasEndDrawer) {
        state.openEndDrawer();
        return;
      }
    }

    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.hasEndDrawer) {
      scaffold.openEndDrawer();
      return;
    }

    final root = Get.key.currentContext;
    if (root != null) {
      final rootScaffold = Scaffold.maybeOf(root);
      if (rootScaffold != null && rootScaffold.hasEndDrawer) {
        rootScaffold.openEndDrawer();
      }
    }
  }
}