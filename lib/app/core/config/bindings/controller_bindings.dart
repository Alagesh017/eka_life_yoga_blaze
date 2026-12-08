import 'package:get/get.dart';

import '../../../../features/auth/bindings/auth_bindings.dart';
import '../../../../features/boarding/bindings/boarding_bindings.dart';
import '../../../../features/home/bindings/home_bindings.dart';
import '../../../../features/profile_completion/bindings/profile_completion_bindings.dart';
import '../../../../features/shell/bindings/shell_bindings.dart';
import '../../controllers/app_theme_controller.dart';
import '../../../../features/home_screen/controller/daily_calorie_goal_controller.dart';
import '../../../../features/performance/controller/performance_settings_controller.dart';
import '../../../../features/user_profile/bindings/user_profile_bindings.dart';
import '../../../../features/yoga/bindings/yoga_bindings.dart';
import '../../../../widgets/drawer/controllers/drawer_controller.dart';

/// App-wide and feature GetX controllers.
class ControllerBindings extends Bindings {
  @override
  void dependencies() {
    // ── Core controllers ──────────────────────────────────────────────────
    Get.put<AppThemeController>(AppThemeController(), permanent: true);
    Get.lazyPut<PerformanceSettingsController>(
      () => PerformanceSettingsController(),
      fenix: true,
    );
    Get.lazyPut<DailyCalorieGoalController>(
      () => DailyCalorieGoalController(),
      fenix: true,
    );
    Get.lazyPut<DrawerControllerX>(() => DrawerControllerX(), fenix: true);

    // ── Feature controllers ───────────────────────────────────────────────
    ShellBindings.registerControllers();
    AuthBindings.registerControllers();
    BoardingBindings.registerControllers();
    HomeBindings.registerControllers();
    ProfileCompletionBindings.registerControllers();
    UserProfileBindings.registerControllers();
    YogaBindings.registerControllers();
  }
}