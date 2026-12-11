import 'package:get/get.dart';

import '../../../app/core/http_client_interface/api_client.dart';
import '../services/leaderboard_service.dart';

class LeaderboardBindings {
  LeaderboardBindings._();

  static void registerServices() {
    if (Get.isRegistered<LeaderboardService>()) return;
    Get.lazyPut<LeaderboardService>(
      () => LeaderboardService(Get.find<APIClient>()),
      fenix: true,
    );
  }

  static void ensureRegistered() {
    registerServices();
  }
}