import '../../app/core/config/globals.dart';

/// Gender-based placeholder avatar (matches profile screen / drawer).
class ProfileAvatarAsset {
  ProfileAvatarAsset._();

  static String fromPrefs() {
    final g = (Globals.sharedPreferences.getString('gender') ?? '')
        .toLowerCase()
        .trim();
    if (g == 'male' || g == 'm' || g == '1') {
      return 'assets/male_profile.jpg';
    }
    if (g == 'female' || g == 'f' || g == '2' || g == '0') {
      return 'assets/female_profile.jpg';
    }
    return 'assets/images/girl.png';
  }
}