class AssetPaths {
  AssetPaths._();

  static const String brandLogo = 'assets/app_logo.png';
  static const String appIcon = 'assets/app_icon.png';

  static const String onboardingNatarajasana = 'assets/onboarding_natarajasana.png';
  static const String onboardingTreePose = 'assets/onboarding_tree_pose.png';
  static const String onboardingWarrior = 'assets/onboarding_warrior.png';

  static const String authHeroImage = 'assets/images/girl.png';
  static const String homePageHeroIcon = 'assets/home page icon.png';

  /// Weekday tiles (yoga days picker) — from Educer `assets/*.png`.
  static const Map<String, String> weekdayCardImages = {
    'Mon': 'assets/mon.png',
    'Tue': 'assets/tue.png',
    'Wed': 'assets/wed.png',
    'Thu': 'assets/thu.png',
    'Fri': 'assets/fri.png',
    'Sat': 'assets/sat.png',
    'Sun': 'assets/sun.png',
  };

  static String? weekdayImageForShortName(String shortName) =>
      weekdayCardImages[shortName];
}