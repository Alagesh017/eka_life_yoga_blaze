import 'package:get/get.dart';

import '../camera_view/controllers/camera_view_controller.dart';
import '../camera_view/controllers/feedback_suggestion_controller.dart';
import '../camera_view/services/camera_api_service.dart';
import '../camera_view/services/feedback_suggestion_services.dart';
import '../camera_view/services/routine_progress_service.dart';
import '../camera_view/services/yoga_review_service.dart';
import '../yoga_calculation/calculation_controller.dart';
import '../yoga_calculation/calculation_service.dart';
import '../yoga_page/controller/yoga_controller.dart';
import '../../home_screen/controller/home_controller.dart';
import '../../home_screen/controller/routine_progress_controller.dart';
import '../../home_screen/controller/yoga_detail_controller.dart';
import '../../home_screen/service/home_service.dart';
import '../../home_screen/service/routine_service.dart';
import '../../home_screen/service/yoga_service.dart';
import '../../../app/core/http_client_interface/api_client.dart';

/// Yoga + home stack services/controllers (Educer parity, lightweight DI).
class YogaBindings {
  YogaBindings._();

  static void registerServices() {
  final api = Get.find<APIClient>();

    if (!Get.isRegistered<HomeService>()) {
      Get.lazyPut<HomeService>(() => HomeService(api), fenix: true);
    }
    if (!Get.isRegistered<RoutineService>()) {
      Get.lazyPut<RoutineService>(() => RoutineService(api), fenix: true);
    }
    if (!Get.isRegistered<YogaService>()) {
      Get.lazyPut<YogaService>(() => YogaService(api), fenix: true);
    }
    if (!Get.isRegistered<CalculationService>()) {
      Get.lazyPut<CalculationService>(
        () => CalculationService(api),
        fenix: true,
      );
    }
    if (!Get.isRegistered<CameraApiService>()) {
      Get.lazyPut<CameraApiService>(() => CameraApiService(api), fenix: true);
    }
    if (!Get.isRegistered<RoutineProgressService>()) {
      Get.lazyPut<RoutineProgressService>(
        () => RoutineProgressService(api),
        fenix: true,
      );
    }
    if (!Get.isRegistered<FeedbackSuggestionsService>()) {
      Get.lazyPut<FeedbackSuggestionsService>(
        () => FeedbackSuggestionsService(api),
        fenix: true,
      );
    }
    if (!Get.isRegistered<YogaReviewService>()) {
      Get.lazyPut<YogaReviewService>(() => YogaReviewService(api), fenix: true);
    }
  }

  static void registerControllers() {
    if (!Get.isRegistered<HomeController>()) {
      Get.lazyPut<HomeController>(
        () => HomeController(
          Get.find<HomeService>(),
          Get.find<RoutineService>(),
          Get.find<YogaService>(),
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<CalculationController>()) {
      Get.lazyPut<CalculationController>(() => CalculationController(), fenix: true);
    }
    if (!Get.isRegistered<CameraViewController>()) {
      Get.lazyPut<CameraViewController>(() => CameraViewController(), fenix: true);
    }
    if (!Get.isRegistered<FeedbackSuggestionsController>()) {
      Get.lazyPut<FeedbackSuggestionsController>(
        () => FeedbackSuggestionsController(
          suggestionsService: Get.find<FeedbackSuggestionsService>(),
          yogaReviewService: Get.find<YogaReviewService>(),
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<RoutineProgressController>()) {
      Get.lazyPut<RoutineProgressController>(
        () => RoutineProgressController(),
        fenix: true,
      );
    }
    if (!Get.isRegistered<YogaController>()) {
      Get.lazyPut<YogaController>(() => YogaController(), fenix: true);
    }
    if (!Get.isRegistered<YogaDetailController>()) {
      Get.lazyPut<YogaDetailController>(() => YogaDetailController(), fenix: true);
    }
  }
}