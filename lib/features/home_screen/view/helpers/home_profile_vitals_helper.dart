import 'package:get/get.dart';

import '../../../../app/core/config/globals.dart';
import '../../../user_profile/controllers/user_profile_controller.dart';
import '../../../user_profile/utils/profile_vitals_calculator.dart';

/// BMI / BMR for home cards (same math as profile screen).
abstract final class HomeProfileVitalsHelper {
  static (String bmiLabel, String bmrLabel) read() {
    Map<String, dynamic>? profile;
    if (Get.isRegistered<UserProfileController>()) {
      profile = Get.find<UserProfileController>().userData.value;
    }

    final vitals = ProfileVitalsCalculator.resolve(
      profile: profile,
      prefs: Globals.sharedPreferences,
    );

    final bmiText = vitals.bmi != null ? vitals.bmi!.toStringAsFixed(1) : '—';
    final bmrText =
        vitals.bmr != null ? '${vitals.bmr!.round()} kcal' : '—';
    return (bmiText, bmrText);
  }
}