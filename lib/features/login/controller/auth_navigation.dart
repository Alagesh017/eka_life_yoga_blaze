import 'package:get/get.dart';

import '../../../app/core/services/logged_in_access_permissions.dart';
import '../../profile_completion/navigation/profile_completion_navigation.dart';
import '../../profile_completion/profile_completion_status.dart';
import '../../yoga/home_screen.dart';

/// Post-auth routing: profile wizard entry when incomplete and not skipped.
class AuthNavigation {
  AuthNavigation._();

  static void afterSuccessfulAuth() {
    LoggedInAccessPermissions.markPendingAfterLogin();
    if (ProfileCompletionStatus.shouldShowIntroGate()) {
      ProfileCompletionNavigation.openWizardEntry();
      return;
    }
    Get.offAll(() => const HomeScreen());
  }
}