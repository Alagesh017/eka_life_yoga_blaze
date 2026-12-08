// ignore_for_file: use_super_parameters, depend_on_referenced_packages, library_private_types_in_public_api, use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../features/home_screen/view/helpers/home_activity_navigation.dart';
import '../../../features/settings/navigation/app_settings_navigation.dart';
import '../member_app_drawer.dart';
import '../controllers/drawer_controller.dart';

class CustomDrawer extends StatelessWidget {
  CustomDrawer({Key? key}) : super(key: key);

  // Prefer the existing instance registered in GlobalBindings (lazyPut +
  // fenix). Calling `Get.put(DrawerControllerX())` here would silently
  // REPLACE that instance every time the drawer rebuilds, resetting
  // `username.obs` back to 'Guest' and undoing any reloadUserData() done
  // by the auth flow.
  final DrawerControllerX controller = Get.find<DrawerControllerX>();
  Future<void> _closeDrawerThen(
    BuildContext context,
    VoidCallback action,
  ) async {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    }
    await Future.delayed(const Duration(milliseconds: 120));
    action();
  }

  Future<void> _logout(BuildContext context) async {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    }
    await Future.delayed(const Duration(milliseconds: 120));
    final navContext = Get.key.currentContext ?? Get.context ?? context;
    try {
      await controller.logout(navContext);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => MemberAppDrawer(
        userName: controller.username.value,
        onProfile: () => _closeDrawerThen(
          context,
          AppSettingsNavigation.openProfile,
        ),
        onSettings: () => _closeDrawerThen(
          context,
          AppSettingsNavigation.openAppSettings,
        ),
        onActivity: () => _closeDrawerThen(
          context,
          () => HomeActivityNavigation.openActivity(context),
        ),
        onLogout: () => _logout(context),
      ),
    );
  }
}
