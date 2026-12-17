import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../../widgets/common_widgets/exit_confirmation_dialog.dart';
import '../config/globals.dart';
import '../http_client_interface/api_client.dart';
import '../org/org_membership_prefs.dart';
import '../org/org_membership_service.dart';
import '../auth/session_auth_gate.dart';
import '../auth/token_refresh_starter.dart';
import '../services/logged_in_access_permissions.dart';
import '../../../features/ask_ai/controller/ask_ai_controller.dart';
import '../../../features/ask_ai/view/ask_ai_tab_page.dart';
import '../../../features/step_counter/step_counter_home_bootstrap.dart';
import '../../../features/home_screen/view/home_page.dart';
import '../../../features/home_screen/view/yoga_menu_tab_page.dart';
import '../../../features/meditation/controller/meditation_home_controller.dart';
import '../../../features/meditation/view/meditation_home_page.dart';
import '../../../features/step_counter/step_counter_page.dart';
import '../../../features/home_screen/controller/home_controller.dart';
import '../../../features/home_screen/service/meditation_service.dart';
import '../../../features/user_profile/controllers/user_profile_page_controller.dart';
import '../../../features/user_profile/controllers/user_profile_controller.dart';
import '../../../features/workout_time/view/workout_time_page.dart';

/// State for the main tab shell (yoga home + floating bottom nav + drawer).
class HomeShellController extends GetxController {
  static const int homeTabIndex = 0;
  static const int yogaTabIndex = 1;
  static const int meditationTabIndex = 2;
  static const int stepsTabIndex = 3;
  static const int askAiTabIndex = 4;

  @Deprecated('Use askAiTabIndex')
  static const int routineTabIndex = askAiTabIndex;
  static const int tabCount = 5;

  final GlobalKey<ScaffoldState> shellScaffoldKey = GlobalKey<ScaffoldState>();
  final RxBool isEndDrawerOpen = false.obs;

  final List<Widget> pages = [
    HomePage(),
    const YogaMenuTabPage(),
    const MeditationHomePage(),
    StepCounterPage(),
    const AskAiTabPage(),
  ];

  final RxInt currentIndex = 0.obs;
  /// Increment to force [YogaMenuTabPage] to reload routine/day snapshot.
  final RxInt yogaTabReloadToken = 0.obs;
  String? lastRoute;
  String? lastSessionKey;
  bool workoutPopupChecked = false;
  bool _shellSetupDone = false;
  DateTime? _lastOrgStaffContextSync;

  /// Closes dialogs / bottom sheets opened from a tab so the shell stays tappable.
  static void dismissTabOverlays(BuildContext? context) {
    if (context == null) return;
    final navigator = Navigator.maybeOf(context);
    if (navigator == null) return;
    navigator.popUntil((route) => route is! PopupRoute);
  }

  /// Runs once per shell session (not on every tab / theme rebuild).
  void runShellSetupOnce(BuildContext context) {
    if (_shellSetupDone) return;
    _shellSetupDone = true;

    resetForSessionChange();
    unawaited(
      SessionAuthGate.ensureFreshAccessToken().then((_) {
        TokenRefreshStarter.startTokenRefreshService();
      }),
    );
    syncFromRoute(context);
    syncOrgMembershipIfNeeded();
    checkWorkoutTimePopup();
    unawaited(
      LoggedInAccessPermissions.requestWhenHomeVisible().then(
        (_) => StepCounterHomeBootstrap.startWhenHomeVisible(),
      ),
    );
    unawaited(_bootstrapUserProfile());
  }

  static Future<void> _bootstrapUserProfile() async {
    ensureUserProfilePageControllers();
    if (!Get.isRegistered<UserProfileController>()) return;
    await Get.find<UserProfileController>().fetchUser();
  }

  void openEndDrawer() {
    shellScaffoldKey.currentState?.openEndDrawer();
  }

  void onNavTap(int i, {bool force = false}) {
    if (!force && i == currentIndex.value) return;
    dismissTabOverlays(shellScaffoldKey.currentContext);
    FocusManager.instance.primaryFocus?.unfocus();
    currentIndex.value = i;
    if (i == homeTabIndex) {
      unawaited(refreshHomeDashboard());
    } else if (i == yogaTabIndex && Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().resetToCurrentDay();
    } else if (i == meditationTabIndex &&
        Get.isRegistered<MeditationHomeController>()) {
      unawaited(Get.find<MeditationHomeController>().loadWeeklyReport());
    } else if (i == askAiTabIndex && Get.isRegistered<AskAiController>()) {
      unawaited(Get.find<AskAiController>().loadSuggestions());
    }
  }

  /// System back: non-Yoga tabs return to Yoga; Yoga tab shows exit confirm.
  Future<void> handleShellSystemBack(BuildContext context) async {
    if (currentIndex.value != 0) {
      openTab(0);
      return;
    }
    final shouldExit = await showExitConfirmationDialog(context);
    if (shouldExit == true) {
      SystemNavigator.pop();
    }
  }

  /// Switch shell tab (e.g. from drawer) and refresh home stats when landing on home.
  void openTab(int index, {bool force = false}) {
    if (index < 0 || index >= pages.length) return;
    onNavTap(index, force: force);
  }

  void reloadYogaTab() {
    yogaTabReloadToken.value++;
  }

  Future<void> refreshHomeDashboard() async {
    await MeditationService.clearCachedWeeklyData();
    if (Get.isRegistered<HomeController>()) {
      await HomeController.to.refreshOnHomeVisible(force: true);
    }
    unawaited(StepCounterHomeBootstrap.startWhenHomeVisible());
  }

  void resetForSessionChange() {
    final sessionKey = Globals.sharedPreferences.getString('user_id') ??
        Globals.sharedPreferences.getString('email') ??
        '';
    if (lastSessionKey == null) {
      lastSessionKey = sessionKey;
      return;
    }
    if (lastSessionKey == sessionKey) return;

    lastSessionKey = sessionKey;
    lastRoute = null;
    currentIndex.value = 0;
    workoutPopupChecked = false;
    _shellSetupDone = false;
    _lastOrgStaffContextSync = null;
  }

  void syncFromRoute(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;

    final currentRoute = router.state.uri.toString();
    if (lastRoute == currentRoute) return;
    lastRoute = currentRoute;

    final tabParam = router.state.uri.queryParameters['tab'];
    if (tabParam == null) return;
    final tabIndex = int.tryParse(tabParam);
    if (tabIndex == null || tabIndex < 0 || tabIndex >= tabCount) return;
    currentIndex.value = tabIndex;
    if (tabIndex == homeTabIndex) {
      unawaited(refreshHomeDashboard());
    }
  }

  /// Org staff/member flags — debounced; skipped for plain B2C users.
  void syncOrgMembershipIfNeeded() {
    if (!Get.isRegistered<APIClient>()) return;

    final loggedIn = Globals.sharedPreferences.getBool('isLoggedIn') ?? false;
    if (!loggedIn) return;

    final orgId = Globals.sharedPreferences.getInt('org_id');
    final mightBeOrg = OrgMembershipPrefs.isOrgMember ||
        OrgMembershipPrefs.isOrgStaff ||
        (orgId != null && orgId > 0);
    if (!mightBeOrg) return;

    final now = DateTime.now();
    if (_lastOrgStaffContextSync != null &&
        now.difference(_lastOrgStaffContextSync!) <
            const Duration(minutes: 15)) {
      return;
    }
    _lastOrgStaffContextSync = now;

    unawaited(
      OrgMembershipService(Get.find<APIClient>()).syncMembershipFromServer(),
    );
  }

  @Deprecated('Use syncOrgMembershipIfNeeded via runShellSetupOnce')
  void syncOrgMembership() => syncOrgMembershipIfNeeded();

  void checkWorkoutTimePopup() {
    if (workoutPopupChecked) return;
    workoutPopupChecked = true;
    final workoutTime =
        Globals.sharedPreferences.getString('preferred_workout_time');
    if (workoutTime == '06:03') {
      Get.to(
        () => WorkoutTimePage(
          isUpdateMode: true,
        ),
      );
    }
  }
}
