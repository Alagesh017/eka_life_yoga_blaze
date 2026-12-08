import 'package:get/get.dart';

import '../../../../features/auth/bindings/auth_bindings.dart';
import '../../../../features/boarding/bindings/boarding_bindings.dart';
import '../../../../features/home/bindings/home_bindings.dart';
import '../../../../features/profile_completion/bindings/profile_completion_bindings.dart';
import '../../../../features/user_profile/bindings/user_profile_bindings.dart';
import '../../../../features/yoga/bindings/yoga_bindings.dart';
import '../../services/connectivity_service.dart';

/// App-wide services (API client, token storage, repositories).
class ServiceBindings extends Bindings {
  @override
  void dependencies() {
    // ── Core (permanent / fenix) ──────────────────────────────────────────
    Get.put<ConnectivityService>(
      ConnectivityService(),
      permanent: true,
    );
    Get.find<ConnectivityService>().init();


    // ── Feature services (add as you port from Educer-MainApp) ────────────
    AuthBindings.registerServices();
    BoardingBindings.registerServices();
    HomeBindings.registerServices();
    ProfileCompletionBindings.registerServices();
    UserProfileBindings.registerServices();
    YogaBindings.registerServices();
  }
}