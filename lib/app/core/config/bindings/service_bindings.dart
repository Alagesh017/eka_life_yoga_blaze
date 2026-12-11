import 'package:get/get.dart';

import '../../../../features/auth/bindings/auth_bindings.dart';
import '../../../../features/boarding/bindings/boarding_bindings.dart';
import '../../../../features/home/bindings/home_bindings.dart';
import '../../../../features/profile_completion/bindings/profile_completion_bindings.dart';
import '../../../../features/user_profile/bindings/user_profile_bindings.dart';
import '../../../../features/leaderboard/bindings/leaderboard_bindings.dart';
import '../../../../features/yoga/bindings/yoga_bindings.dart';
import '../../services/app_lifecycle_service.dart';
import '../../services/connectivity_service.dart';
import '../../session/session_manager.dart';
import '../../../../features/step_counter/step_counter_service.dart';
import '../../http_client_interface/api_client.dart';

/// App-wide services (API client, token storage, repositories).
class ServiceBindings extends Bindings {
  @override
  void dependencies() {
    // ── Core (permanent / fenix) ──────────────────────────────────────────
    Get.put<SessionManager>(SessionManager(), permanent: true);

    Get.put<ConnectivityService>(
      ConnectivityService(),
      permanent: true,
    );
    Get.find<ConnectivityService>().init();

    Get.put<AppLifecycleService>(AppLifecycleService(), permanent: true);
    Get.find<AppLifecycleService>().init();

    // ── Feature services (add as you port from Educer-MainApp) ────────────
    AuthBindings.registerServices();
    BoardingBindings.registerServices();
    HomeBindings.registerServices();
    ProfileCompletionBindings.registerServices();
    UserProfileBindings.registerServices();
    YogaBindings.registerServices();
    LeaderboardBindings.registerServices();

    Get.lazyPut<StepCounterService>(
      () => StepCounterService(Get.find<APIClient>()),
      fenix: true,
    );
  }
}