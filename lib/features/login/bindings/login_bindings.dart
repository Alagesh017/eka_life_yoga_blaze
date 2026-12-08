import 'package:get/get.dart';

import '../../../app/core/auth/token_storage.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../controller/auth_controller.dart';
import '../controller/login_controller.dart';
import '../service/apple_auth_service.dart';
import '../service/auth_service.dart';
import '../service/social_auth_platform_service.dart';

class LoginBindings {
  LoginBindings._();

  static void registerServices() {
    if (!Get.isRegistered<TokenStorage>()) {
      Get.put<TokenStorage>(TokenStorage(), permanent: true);
    }
    if (!Get.isRegistered<APIClient>()) {
      Get.lazyPut<APIClient>(
        () => APIClient(tokenStorage: Get.find<TokenStorage>()),
        fenix: true,
      );
    }
    Get.lazyPut<AuthService>(
      () => AuthService(Get.find<APIClient>(), Get.find<TokenStorage>()),
      fenix: true,
    );
    Get.lazyPut<AppleAuthService>(
      () => AppleAuthService(Get.find<APIClient>(), Get.find<TokenStorage>()),
      fenix: true,
    );
    Get.lazyPut<SocialAuthPlatformService>(
      () => SocialAuthPlatformService(),
      fenix: true,
    );
  }

  static void registerControllers() {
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
  }
}