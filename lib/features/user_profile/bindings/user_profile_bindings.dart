import 'package:get/get.dart';

import '../../../app/core/config/globals.dart';
import '../../../app/core/http_client_interface/api_client.dart';
import '../controllers/user_profile_controller.dart';
import '../services/user_profile_service.dart';
import '../widgets/profile_body.dart';

class UserProfileBindings {
  static void ensureRegistered() {
    registerServices();
    registerControllers();
    if (!Get.isRegistered<ProfileBodyController>()) {
      Get.put(ProfileBodyController());
    }
    if (!Get.isRegistered<UserProfilePageController>()) {
      Get.put(UserProfilePageController());
    }
  }

  static void registerServices() {
    if (!Get.isRegistered<UserProfileService>()) {
      Get.lazyPut<UserProfileService>(
        () => UserProfileService(Get.find<APIClient>()),
        fenix: true,
      );
    }
  }

  static void registerControllers() {
    if (!Get.isRegistered<UserProfileController>()) {
      Get.lazyPut<UserProfileController>(
        () => UserProfileController(service: Get.find<UserProfileService>()),
        fenix: true,
      );
    }
  }
}

class UserProfilePageController extends GetxController {
  final gender = 'default'.obs;
  final booting = true.obs;
  final isEditing = false.obs;
  String? _bootstrappedUserKey;
  bool _isBootstrapping = false;
  Worker? _genderWorker;

  Future<void> bootstrap(UserProfileController profileController) async {
    final currentUserKey = Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_id') ??
        '';
    if (_isBootstrapping && _bootstrappedUserKey == currentUserKey) return;
    final profileHasDataOrError = profileController.userData.value != null ||
        profileController.errorMessage.value != null;
    if (_bootstrappedUserKey == currentUserKey &&
        !booting.value &&
        !profileController.isLoading.value &&
        profileHasDataOrError) {
      return;
    }
    _isBootstrapping = true;
    _bootstrappedUserKey = currentUserKey;
    booting.value = true;
    isEditing.value = false;
    try {
      await profileController.fetchUser();
      gender.value =
          profileController.userData.value?['gender']?.toString() ?? 'default';
      _genderWorker?.dispose();
      _genderWorker =
          ever<Map<String, dynamic>?>(profileController.userData, (data) {
        gender.value = data?['gender']?.toString() ?? 'default';
      });
    } finally {
      _isBootstrapping = false;
      booting.value = false;
    }
  }

  void cancelEdit(ProfileBodyController formCtrl, Map<String, dynamic>? data) {
    isEditing.value = false;
    if (data != null) {
      formCtrl.resetSeed();
      formCtrl.seedFromUser(data);
    }
  }

  @override
  void onClose() {
    _genderWorker?.dispose();
    super.onClose();
  }
}