import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation/routes/routes.dart';
import '../../performance/controller/performance_settings_controller.dart';
import '../../performance/view/performance_settings_page.dart';
import '../../user_profile/controllers/user_profile_page_controller.dart';
import '../../user_profile/view/user_profile_screen.dart';
import '../view/app_settings_page.dart';

/// Opens settings screens via GetX (works without GoRouter).
class AppSettingsNavigation {
  static void openAppSettings() {
    Get.to(() => const AppSettingsPage());
  }

  static void openProfile() {
    final ctx = Get.context;
    if (ctx != null) {
      final router = GoRouter.maybeOf(ctx);
      if (router != null) {
        router.push(Routes.userProfile);
        return;
      }
    }
    ensureUserProfilePageControllers();
    Get.to(() => const UserProfileScreen());
  }

  static void openPerformanceSettings() {
    if (!Get.isRegistered<PerformanceSettingsController>()) {
      Get.lazyPut<PerformanceSettingsController>(
        () => PerformanceSettingsController(),
      );
    }
    Get.to(() => const PerformanceSettingsPage());
  }
}