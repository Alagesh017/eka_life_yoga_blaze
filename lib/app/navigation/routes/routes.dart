import '../../core/config/globals.dart';

class Routes {
  // Static Routes definitions
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String selectOptions = '/select-options';
  static const String boarding = '/boarding';
  static const String yogaHome = '/yoga-home';
  static const String workoutHome = '/workout-home';
  static const String registration = '/registration';
  static const String bodyShape = '/bodyShapePage';
  static const String heightweight = '/avatar_selector';
  static const String bmiAnalysis = '/bmiAnalysis';
  static const String bmrcalculation = '/bmr-calculation';
  static const String review = '/review';
  static const String leaderboard = '/leaderboard';
  static const String otpverify = '/otpverify';
  static const String forgotpassword = '/forgotpassword';
  static const String forgotpasswordotpverify = '/forgotpasswordotpverify';
  static const String puzzleGame = '/puzzle_game';
  static const String memoryGame = '/memory_game';
  static const String yogiRunner = '/yogi_runner';
  static const String spinGame = '/spinGame';
  static const String userProfile = '/user-profile';
  static const activeDevices = '/active-devices';
  static const String performance = '/performance';
  static const String appSettings = '/settings';
  static const String subscriptionPlan    = '/subscription-plan';
  static const String subscriptionSuccess = '/subscription-success';
  static const String trainerHome = '/trainer-home';
  static const String trainerCreateRoutine = '/trainer-create-routine';
  static const String orgMemberMonitor = '/org-member-monitor';
  static const String memberActivityView = '/member-activity-view';

  static const String basicDetails = '/basic-details';
  static const String home = '/home';

  static const String notFound = '/not-found';

  static Future<String> getInitialLandingPage() async {
    final bool hasSeenBoarding =
        Globals.sharedPreferences.getBool('hasSeenBoarding') ?? false;
    final bool isLoggedIn =
        Globals.sharedPreferences.getBool('isLoggedIn') ?? false;

    final bool hasCompletedBasicDetails =
        Globals.sharedPreferences.getBool('hasCompletedBasicDetails') ?? false;

    if (!hasSeenBoarding) {
      return boarding;
    } else if (!isLoggedIn) {
      return welcome;
    } else if (!hasCompletedBasicDetails) {
      return basicDetails;
    } else {
      return selectOptions;
    }
  }

  Routes._();
}
