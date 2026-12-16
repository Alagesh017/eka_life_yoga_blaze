import 'package:flutter/material.dart';

import '../auth/app_session_bootstrap.dart';
import '../config/globals.dart';
import '../../../features/boarding/view/boarding_page.dart';
import '../../../features/login/view/login_page.dart';
import '../../../features/profile_completion/navigation/profile_completion_navigation.dart';
import '../../../features/profile_completion/profile_completion_status.dart';
import '../../../features/yoga/home_screen.dart';

/// Chooses the first screen after splash: onboarding → login → profile → home.
class AppEntryPage extends StatelessWidget {
  const AppEntryPage({super.key});

  static const String _onboardingCompleteKey = 'onboarding_complete';

  @override
  Widget build(BuildContext context) {
    final prefs = Globals.sharedPreferences;
    final onboardingDone = prefs.getBool(_onboardingCompleteKey) ?? false;
    final loggedIn = AppSessionBootstrap.hasActiveUserSession();

    if (!onboardingDone) {
      return const BoardingPage();
    }
    if (!loggedIn) {
      return const LoginPage();
    }
    if (ProfileCompletionStatus.shouldShowIntroGate()) {
      return ProfileCompletionNavigation.bodyShapeEntryPage();
    }
    return const HomeScreen();
  }
}