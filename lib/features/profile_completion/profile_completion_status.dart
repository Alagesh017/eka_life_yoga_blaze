import '../../app/core/config/globals.dart';

/// Whether the member still needs the profile / vitals wizard (UI gate + home FAB).
abstract final class ProfileCompletionStatus {
  static const String introSkippedKey = 'profile_ai_intro_skipped';

  static bool introSkipped() =>
      Globals.sharedPreferences.getBool(introSkippedKey) ?? false;

  static Future<void> markIntroSkipped() async {
    await Globals.sharedPreferences.setBool(introSkippedKey, true);
  }

  static Future<void> clearIntroSkipped() async {
    await Globals.sharedPreferences.remove(introSkippedKey);
  }

  /// Backend flag — profile wizard not finished.
  static bool isFirstTimeUser() =>
      Globals.sharedPreferences.getBool('first_time_user') ?? false;

  static bool hasCoreVitalsInPrefs() {
    final p = Globals.sharedPreferences;
    final h = p.getDouble('height');
    final w = p.getDouble('weight');
    final bmi = p.getDouble('bmi');
    final bmr = p.getDouble('bmr');
    return (h != null && h > 0) &&
        (w != null && w > 0) &&
        (bmi != null && bmi > 0) &&
        (bmr != null && bmr > 0);
  }

  static bool isProfileIncomplete() {
    // Server flag is source of truth after login (local prefs may be empty).
    if (!isFirstTimeUser()) return false;
    if (hasCoreVitalsInPrefs()) return false;
    return true;
  }

  static bool shouldShowIntroGate() =>
      isProfileIncomplete() && !introSkipped();

  static bool shouldShowHomeReminder() => isProfileIncomplete();
}