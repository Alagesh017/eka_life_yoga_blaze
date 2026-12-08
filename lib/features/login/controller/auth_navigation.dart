import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../profile_completion/bindings/profile_completion_bindings.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../shell/home_shell_page.dart';

/// Post-auth routing aligned with Educer (`first_time_user` → profile completion).
class AuthNavigation {
  AuthNavigation._();

  static void afterSuccessfulAuth() {
    final firstTime =
        Globals.sharedPreferences.getBool('first_time_user') ?? false;
    if (firstTime) {
      ProfileCompletionBindings.registerServices();
      ProfileCompletionBindings.registerControllers();
      ProfileCompletionNavigation.startOrResume();
      return;
    } else {
      Get.offAll(() => const HomeShellPage());
    }
  }
}