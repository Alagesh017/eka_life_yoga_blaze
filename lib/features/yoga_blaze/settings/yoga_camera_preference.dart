import '../../../app/core/config/globals.dart';

const _kFrontKey = 'yoga_blaze_pref_use_front_camera';
const _kCameraChosenKey = 'yoga_blaze_pref_camera_chosen';

/// Extra horizontal flip on Android front [CameraPreview] when CameraX preview
/// is *not* already selfie-mirrored (older devices). Default false — many phones
/// already mirror like the stock camera app.
const _kAndroidSelfieFlipKey = 'yoga_blaze_android_front_selfie_flip';

class YogaCameraPreference {
  static bool loadUseFrontCamera() {
    return Globals.sharedPreferences.getBool(_kFrontKey) ?? true;
  }

  static bool hasChosenCamera() {
    return Globals.sharedPreferences.getBool(_kCameraChosenKey) ?? false;
  }

  static Future<void> saveUseFrontCamera(bool useFront) async {
    await Globals.sharedPreferences.setBool(_kFrontKey, useFront);
    await Globals.sharedPreferences.setBool(_kCameraChosenKey, true);
  }

  static bool loadAndroidFrontPreviewNeedsSelfieFlip() {
    return Globals.sharedPreferences.getBool(_kAndroidSelfieFlipKey) ?? false;
  }

  static Future<void> saveAndroidFrontPreviewNeedsSelfieFlip(bool needs) async {
    await Globals.sharedPreferences.setBool(_kAndroidSelfieFlipKey, needs);
  }
}
