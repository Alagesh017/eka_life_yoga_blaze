import 'package:get/get.dart';

import '../../../app/core/http_client_interface/api_client.dart';
import '../../bmianalysispage/controller/bmi_controller.dart';
import '../../bmianalysispage/service/bmi_service.dart';
import '../../bmrcalculation/controller/bmrcontroller.dart';
import '../../bodyshapepage/controller/body_shape_controller.dart';
import '../../heightweight/controller/avatar_controller.dart';
import '../../select_dates_page/controller/select_days_module.dart';
import '../../select_dates_page/services/select_days_service.dart';
import '../../workout_time/controller/workout_time_controller.dart';

/// First-time profile flow (body shape → BMR).
class ProfileCompletionBindings {
  ProfileCompletionBindings._();

  static void registerServices() {
    if (!Get.isRegistered<SelectDaysService>()) {
      Get.lazyPut<SelectDaysService>(
        () => SelectDaysService(Get.find<APIClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<BMIService>()) {
      Get.lazyPut<BMIService>(
        () => BMIService(),
        fenix: true,
      );
    }
  }

  static void registerControllers() {
    if (!Get.isRegistered<BodyShapeController>()) {
      Get.lazyPut<BodyShapeController>(() => BodyShapeController(), fenix: true);
    }
    if (!Get.isRegistered<AvatarController>()) {
      Get.lazyPut<AvatarController>(() => AvatarController(), fenix: true);
    }
    if (!Get.isRegistered<BMIController>()) {
      Get.lazyPut<BMIController>(
        () => BMIController(Get.find<BMIService>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<SelectDaysController>()) {
      Get.lazyPut<SelectDaysController>(() => SelectDaysController(), fenix: true);
    }
    if (!Get.isRegistered<WorkoutTimeController>()) {
      Get.lazyPut<WorkoutTimeController>(() => WorkoutTimeController(), fenix: true);
    }
    if (!Get.isRegistered<BMRController>()) {
      Get.lazyPut<BMRController>(() => BMRController(), fenix: true);
    }
  }
}