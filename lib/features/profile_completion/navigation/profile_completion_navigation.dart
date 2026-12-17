import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/core/auth/session_auth_gate.dart';
import '../../../app/core/auth/token_refresh_starter.dart';
import '../../../app/core/config/globals.dart';
import '../../../app/core/services/logged_in_access_permissions.dart';
import '../../bmianalysispage/view/bmi_analysis_apage.dart';
import '../../bmrcalculation/view/bmrcalculation_page.dart';
import '../../bodyshapepage/view/body_shape_page.dart';
import '../../heightweight/view/avatar_selector.dart';
import '../../select_dates_page/view/select_page_view.dart';
import '../../yoga/home_screen.dart';
import '../profile_completion_progress.dart';
import '../profile_completion_status.dart';
class ProfileCompletionNavigation {
  ProfileCompletionNavigation._();

  static (String email, String password) _wizardCredentials() {
    final prefs = Globals.sharedPreferences;
    final email =
        prefs.getString('email') ?? prefs.getString('user_id') ?? '';
    final password = prefs.getString('password') ?? '';
    return (email, password);
  }

  /// First profile step after login (gender + body shape).
  static Widget bodyShapeEntryPage() {
    final (email, password) = _wizardCredentials();
    unawaited(
      ProfileCompletionProgress.setStep(ProfileCompletionProgress.stepBodyShape),
    );
    return BodyShapePage(email: email, password: password);
  }

  static void openWizardEntry() {
    Get.offAll(bodyShapeEntryPage);
  }

  static Future<void> skipWizardToHome() async {
    await ProfileCompletionStatus.markIntroSkipped();
    await Globals.sharedPreferences.setBool('isLoggedIn', true);
    await SessionAuthGate.ensureFreshAccessToken();
    TokenRefreshStarter.startTokenRefreshService();
    LoggedInAccessPermissions.scheduleAfterAuthHomeLanding();
    Get.offAll(() => const HomeScreen());
  }

  static Future<void> startOrResume() async {
    if (ProfileCompletionStatus.shouldShowIntroGate()) {
      openWizardEntry();
      return;
    }
    if (ProfileCompletionStatus.isProfileIncomplete()) {
      await beginWizardFromStart(clearStack: true);
      return;
    }
    Get.offAll(() => const HomeScreen());
  }

  static Future<void> beginWizard({bool clearStack = false}) async {
    await goToStep(ProfileCompletionProgress.currentStep(), clearStack: clearStack);
  }

  /// Gender + body shape first (from intro or home FAB — never resume mid-wizard).
  static Future<void> beginWizardFromStart({bool clearStack = true}) async {
    await ProfileCompletionProgress.setStep(ProfileCompletionProgress.stepBodyShape);
    await goToStep(ProfileCompletionProgress.stepBodyShape, clearStack: clearStack);
  }

  /// Previous wizard step, or null on the first screen.
  static String? previousStep(String step) {
    switch (step) {
      case ProfileCompletionProgress.stepBmr:
        return ProfileCompletionProgress.stepSelectDays;
      case ProfileCompletionProgress.stepSelectDays:
      case ProfileCompletionProgress.stepWorkoutTime:
        return ProfileCompletionProgress.stepBmi;
      case ProfileCompletionProgress.stepBmi:
        return ProfileCompletionProgress.stepHeightWeight;
      case ProfileCompletionProgress.stepHeightWeight:
        return ProfileCompletionProgress.stepBodyShape;
      default:
        return null;
    }
  }

  /// Back always returns to the prior step with values from SharedPreferences.
  static Future<void> goBackFrom(String fromStep) async {
    final prev = previousStep(fromStep);
    if (prev == null) {
      if (Get.key.currentState?.canPop() ?? false) {
        Get.back();
      }
      return;
    }
    await goToStep(prev, clearStack: true);
  }

  static Future<void> goToStep(String step, {bool clearStack = false}) async {
    await ProfileCompletionProgress.setStep(step);
    final email = Globals.sharedPreferences.getString('email') ??
        Globals.sharedPreferences.getString('user_id') ??
        '';
    final password = Globals.sharedPreferences.getString('password') ?? '';
    final gender = ProfileCompletionProgress.genderIndex();
    final height = ProfileCompletionProgress.heightCm();
    final weight = ProfileCompletionProgress.weightKg();

    void navigate(Widget page) {
      if (clearStack) {
        Get.offAll(() => page);
      } else {
        Get.off(() => page);
      }
    }

    switch (step) {
      case ProfileCompletionProgress.stepHeightWeight:
        navigate(AvatarSelector(selectedGender: gender));
        return;
      case ProfileCompletionProgress.stepBmi:
        navigate(
          BMIAnalysisPage(
            heightValue: height,
            weightValue: weight,
            selectedGender: gender,
          ),
        );
        return;
      case ProfileCompletionProgress.stepSelectDays:
      case ProfileCompletionProgress.stepWorkoutTime:
        navigate(
          SelectPageView(
            heightValue: height,
            weightValue: weight,
            selectedGender: gender,
          ),
        );
        return;
      case ProfileCompletionProgress.stepBmr:
        navigate(
          BMRCalculationPage(
            heightValue: height,
            weightValue: weight,
            selectedGender: gender,
          ),
        );
        return;
      case ProfileCompletionProgress.stepBodyShape:
      default:
        navigate(BodyShapePage(email: email, password: password));
    }
  }

  static Future<void> completeToHome() async {
    await ProfileCompletionProgress.clearProgress();
    await ProfileCompletionStatus.clearIntroSkipped();
    await Globals.sharedPreferences.setBool('first_time_user', false);
    await Globals.sharedPreferences.setBool('isLoggedIn', true);
    LoggedInAccessPermissions.scheduleAfterAuthHomeLanding();
    Get.offAll(() => const HomeScreen());
  }
}