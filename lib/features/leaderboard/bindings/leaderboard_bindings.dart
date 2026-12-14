import 'package:get/get.dart';

import '../../../app/core/http_client_interface/api_client.dart';
import '../services/leaderboard_service.dart';
import '../services/steps_leaderboard_service.dart';

class LeaderboardBindings {
  LeaderboardBindings._();

  static void registerServices() {
    final api = Get.find<APIClient>();
    if (!Get.isRegistered<LeaderboardService>()) {
      Get.lazyPut<LeaderboardService>(
        () => LeaderboardService(api),
        fenix: true,
      );
    }
    if (!Get.isRegistered<StepsLeaderboardService>()) {
      Get.lazyPut<StepsLeaderboardService>(
        () => StepsLeaderboardService(api),
        fenix: true,
      );
    }
  }

  static void ensureRegistered() {
    registerServices();
  }
}