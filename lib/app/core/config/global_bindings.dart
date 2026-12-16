import 'package:get/get.dart';

import '../../../features/ask_ai/controller/ask_ai_controller.dart';
import '../../../features/ask_ai/service/ask_ai_routine_suggestion_service.dart';
import '../../../features/boarding/controller/boarding_controller.dart';
import '../../../features/bmianalysispage/controller/bmi_controller.dart';
import '../../../features/bmianalysispage/service/bmi_service.dart';
import '../../../features/bmrcalculation/controller/bmrcontroller.dart';
import '../../../features/bodyshapepage/controller/body_shape_controller.dart';
import '../../../features/custom_routines/service/custom_routine_service.dart';
import '../../../features/custom_routines/service/my_routines_service.dart';
import '../../../features/custom_routines/service/routines_service.dart';
import '../../../features/custom_routines/service/yoga_category_service.dart';
import '../../../features/heightweight/controller/avatar_controller.dart';
import '../../../features/home_screen/controller/daily_calorie_goal_controller.dart';
import '../../../features/home_screen/controller/home_controller.dart';
import '../../../features/home_screen/controller/routine_progress_controller.dart';
import '../../../features/home_screen/controller/yoga_detail_controller.dart';
import '../../../features/home_screen/service/home_service.dart';
import '../../../features/home_screen/service/routine_service.dart';
import '../../../features/home_screen/service/yoga_service.dart';
import '../../../features/leaderboard/controller/leaderboard_controller.dart';
import '../../../features/leaderboard/services/leaderboard_service.dart';
import '../../../features/leaderboard/services/steps_leaderboard_service.dart';
import '../../../features/login/controller/auth_controller.dart';
import '../../../features/home_screen/service/meditation_service.dart';
import '../../../features/login/controller/login_controller.dart';
import '../../../features/meditation/controller/meditation_home_controller.dart';
import '../../../features/login/service/apple_auth_service.dart';
import '../../../features/login/service/auth_service.dart';
import '../../../features/login/service/social_auth_platform_service.dart';
import '../../../features/performance/controller/performance_settings_controller.dart';
import '../../../features/routine_types/controller/routine_types_module.dart';
import '../../../features/routine_types/services/routine_types_service.dart';
import '../../../features/select_dates_page/controller/select_days_module.dart';
import '../../../features/select_dates_page/services/select_days_service.dart';
import '../../../features/shell/controllers/shell_controller.dart';
import '../../../features/step_counter/step_counter_service.dart';
import '../../../features/subscription/controller/pro_approval_controller.dart';
import '../../../features/subscription/controller/subscription_controller.dart';
import '../../../features/subscription/service/pro_approval_service.dart';
import '../../../features/subscription/service/subscription_service.dart';
import '../../../features/user_profile/controllers/user_profile_controller.dart';
import '../../../features/user_profile/services/user_profile_service.dart';
import '../../../features/workout_time/controller/workout_time_controller.dart';
import '../../../features/yoga/camera_view/controllers/camera_view_controller.dart';
import '../../../features/yoga/camera_view/controllers/feedback_suggestion_controller.dart';
import '../../../features/yoga/camera_view/services/camera_api_service.dart';
import '../../../features/yoga/camera_view/services/feedback_suggestion_services.dart';
import '../../../features/yoga/camera_view/services/routine_progress_service.dart';
import '../../../features/yoga/camera_view/services/yoga_review_service.dart';
import '../../../features/yoga/yoga_calculation/calculation_controller.dart';
import '../../../features/yoga/yoga_calculation/calculation_service.dart';
import '../../../features/yoga/yoga_page/controller/yoga_controller.dart';
import '../../../widgets/drawer/controllers/drawer_controller.dart';
import '../auth/session_logout_helper.dart';
import '../auth/token_refresh_service.dart';
import '../auth/token_storage.dart';
import '../controllers/app_theme_controller.dart';
import '../http_client_interface/api_client.dart';
import '../services/app_lifecycle_service.dart';
import '../services/connectivity_service.dart';
import '../session/session_manager.dart';

/// App-wide GetX services — same layout as Educer-MainApp `ServiceBindings`.
class ServiceBindings extends Bindings {
  @override
  void dependencies() {
    Get.put<TokenStorage>(TokenStorage(), permanent: true);
    Get.put<SessionManager>(SessionManager(), permanent: true);
    Get.put<ConnectivityService>(ConnectivityService(), permanent: true);
    Get.find<ConnectivityService>().init();
    Get.put<AppLifecycleService>(AppLifecycleService(), permanent: true);
    Get.find<AppLifecycleService>().init();

    Get.lazyPut<APIClient>(
      () => APIClient(
        tokenStorage: Get.find<TokenStorage>(),
        onForcedLogout: SessionLogoutHelper.handleForcedSessionEnd,
      ),
      fenix: true,
    );

    Get.lazyPut<TokenRefreshService>(
      () => TokenRefreshService(
        Get.find<APIClient>().dioClient,
        Get.find<TokenStorage>(),
      ),
      fenix: true,
    );

    final api = Get.find<APIClient>();

    Get.lazyPut<AuthService>(
      () => AuthService(api, Get.find<TokenStorage>()),
      fenix: true,
    );
    Get.lazyPut<AppleAuthService>(
      () => AppleAuthService(api, Get.find<TokenStorage>()),
      fenix: true,
    );
    Get.lazyPut<SocialAuthPlatformService>(
      () => SocialAuthPlatformService(),
      fenix: true,
    );

    Get.lazyPut<SelectDaysService>(() => SelectDaysService(api), fenix: true);
    Get.lazyPut<HomeService>(() => HomeService(api), fenix: true);
    Get.lazyPut<RoutineService>(() => RoutineService(api), fenix: true);
    Get.lazyPut<YogaService>(() => YogaService(api), fenix: true);
    Get.lazyPut<FeedbackSuggestionsService>(
      () => FeedbackSuggestionsService(api),
      fenix: true,
    );
    Get.lazyPut<YogaReviewService>(() => YogaReviewService(api), fenix: true);
    Get.lazyPut<CameraApiService>(() => CameraApiService(api), fenix: true);
    Get.lazyPut<RoutineProgressService>(
      () => RoutineProgressService(api),
      fenix: true,
    );
    Get.lazyPut<CalculationService>(() => CalculationService(api), fenix: true);

    Get.lazyPut<BMIService>(() => BMIService(), fenix: true);
    Get.lazyPut<UserProfileService>(() => UserProfileService(api), fenix: true);
    Get.lazyPut<LeaderboardService>(() => LeaderboardService(api), fenix: true);
    Get.lazyPut<StepsLeaderboardService>(
      () => StepsLeaderboardService(api),
      fenix: true,
    );

    Get.lazyPut<RoutineTypesService>(
      () => RoutineTypesService(api),
      fenix: true,
    );
    Get.lazyPut<CustomRoutineService>(
      () => CustomRoutineService(api),
      fenix: true,
    );
    Get.lazyPut<MyRoutinesService>(() => MyRoutinesService(api), fenix: true);
    Get.lazyPut<RoutinesService>(() => RoutinesService(api), fenix: true);
    Get.lazyPut<YogaCategoryService>(() => YogaCategoryService(), fenix: true);

    Get.lazyPut<ProApprovalService>(
      () => ProApprovalService(api),
      fenix: true,
    );
    Get.lazyPut<SubscriptionService>(() => SubscriptionService(), fenix: true);

    Get.lazyPut<StepCounterService>(() => StepCounterService(api), fenix: true);

    Get.lazyPut<MeditationService>(() => MeditationService(), fenix: true);
  }
}

/// App-wide GetX controllers — same layout as Educer-MainApp `ControllerBindings`.
class ControllerBindings extends Bindings {
  @override
  void dependencies() {
    Get.put<AppThemeController>(AppThemeController(), permanent: true);

    Get.lazyPut<BoardingController>(() => BoardingController(), fenix: true);
    Get.lazyPut<ShellController>(() => ShellController(), fenix: true);

    Get.lazyPut<FeedbackSuggestionsController>(
      () => FeedbackSuggestionsController(
        suggestionsService: Get.find<FeedbackSuggestionsService>(),
        yogaReviewService: Get.find<YogaReviewService>(),
      ),
      fenix: true,
    );
    Get.lazyPut<CameraViewController>(() => CameraViewController(), fenix: true);
    Get.lazyPut<CalculationController>(() => CalculationController(), fenix: true);

    Get.lazyPut<HomeController>(
      () => HomeController(
        Get.find<HomeService>(),
        Get.find<RoutineService>(),
        Get.find<YogaService>(),
      ),
      fenix: true,
    );
    Get.lazyPut<YogaDetailController>(() => YogaDetailController(), fenix: true);
    Get.lazyPut<RoutineProgressController>(
      () => RoutineProgressController(),
      fenix: true,
    );
    Get.lazyPut<YogaController>(() => YogaController(), fenix: true);

    Get.lazyPut<AuthController>(
      () => AuthController(
        Get.find<AuthService>(),
        Get.find<AppleAuthService>(),
        Get.find<TokenStorage>(),
      ),
      fenix: true,
    );
    Get.lazyPut<LoginController>(
      () => LoginController(
        Get.find<AuthController>(),
        Get.find<SocialAuthPlatformService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<BodyShapeController>(() => BodyShapeController(), fenix: true);
    Get.lazyPut<AvatarController>(() => AvatarController(), fenix: true);
    Get.lazyPut<BMIController>(
      () => BMIController(Get.find<BMIService>()),
      fenix: true,
    );
    Get.lazyPut<SelectDaysController>(() => SelectDaysController(), fenix: true);
    Get.lazyPut<WorkoutTimeController>(() => WorkoutTimeController(), fenix: true);
    Get.lazyPut<BMRController>(() => BMRController(), fenix: true);

    Get.lazyPut<UserProfileController>(
      () => UserProfileController(service: Get.find<UserProfileService>()),
      fenix: true,
    );
    Get.lazyPut<LeaderboardController>(
      () => LeaderboardController(Get.find<LeaderboardService>()),
      fenix: true,
    );

    Get.lazyPut<ProApprovalController>(
      () => ProApprovalController(Get.find<ProApprovalService>()),
      fenix: true,
    );
    Get.lazyPut<SubscriptionController>(() => SubscriptionController(), fenix: true);

    Get.lazyPut<PerformanceSettingsController>(
      () => PerformanceSettingsController(),
      fenix: true,
    );
    Get.lazyPut<DailyCalorieGoalController>(
      () => DailyCalorieGoalController(),
      fenix: true,
    );
    Get.lazyPut(
      () => AskAiRoutineSuggestionService(),
      fenix: true,
    );
    Get.lazyPut<AskAiController>(() => AskAiController(), fenix: true);
    Get.lazyPut<DrawerControllerX>(() => DrawerControllerX(), fenix: true);

    Get.lazyPut<RoutineTypesController>(
      () => RoutineTypesController(Get.find<RoutineTypesService>()),
      fenix: true,
    );

    Get.lazyPut<MeditationHomeController>(
      () => MeditationHomeController(),
      fenix: true,
    );
  }
}

/// Single app entry for DI — call from `main()` before `runApp`.
class GlobalBindings extends Bindings {
  @override
  void dependencies() {
    ServiceBindings().dependencies();
    ControllerBindings().dependencies();
    ConnectivityService.startMonitoring();
  }
}