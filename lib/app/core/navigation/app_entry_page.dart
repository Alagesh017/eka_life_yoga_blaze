import 'package:flutter/material.dart';

import '../config/globals.dart';
import '../../../features/boarding/view/boarding_page.dart';
import '../../../features/login/view/login_page.dart';
import '../../../features/profile_completion/bindings/profile_completion_bindings.dart';
import '../../../features/profile_completion/navigation/profile_completion_navigation.dart';
import '../../../features/shell/home_shell_page.dart';

/// Chooses the first screen after splash: onboarding → login → profile → home.
class AppEntryPage extends StatelessWidget {
  const AppEntryPage({super.key});

  static const String _onboardingCompleteKey = 'onboarding_complete';

  @override
  Widget build(BuildContext context) {
    final prefs = Globals.sharedPreferences;
    final onboardingDone = prefs.getBool(_onboardingCompleteKey) ?? false;
    final loggedIn = prefs.getBool('isLoggedIn') ?? false;
    final firstTime = prefs.getBool('first_time_user') ?? false;

    if (!onboardingDone) {
      return const BoardingPage();
    }
    if (!loggedIn) {
      return const LoginPage();
    }
    if (firstTime) {
      ProfileCompletionBindings.registerServices();
      ProfileCompletionBindings.registerControllers();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ProfileCompletionNavigation.startOrResume();
      });
      return const _ProfileFlowBootstrap();
    }
    return const HomeShellPage();
  }
}

class _ProfileFlowBootstrap extends StatelessWidget {
  const _ProfileFlowBootstrap();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}