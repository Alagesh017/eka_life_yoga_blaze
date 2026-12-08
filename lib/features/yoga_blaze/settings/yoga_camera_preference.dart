import '../../../app/core/config/globals.dart';

const _kFrontKey = 'yoga_blaze_pref_use_front_camera';
const _kCameraChosenKey = 'yoga_blaze_pref_camera_chosen';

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
}