import '../../app/core/config/globals.dart';

/// Persists first-time profile wizard step + draft field values.
class ProfileCompletionProgress {
  ProfileCompletionProgress._();

  static const String stepKey = 'profile_completion_step';
  static const String heightCmKey = 'profile_height_cm';
  static const String weightKgKey = 'profile_weight_kg';
  static const String genderIndexKey = 'profile_gender_index';

  static const String stepBodyShape = 'body_shape';
  static const String stepHeightWeight = 'height_weight';
  static const String stepBmi = 'bmi_analysis';
  static const String stepSelectDays = 'select_days';
  static const String stepWorkoutTime = 'workout_time';
  static const String stepBmr = 'bmr';

  static String currentStep() =>
      Globals.sharedPreferences.getString(stepKey) ?? stepBodyShape;

  static Future<void> setStep(String step) async {
    await Globals.sharedPreferences.setString(stepKey, step);
  }

  static Future<void> clearProgress() async {
    await Globals.sharedPreferences.remove(stepKey);
  }

  static int genderIndex() {
    final stored = Globals.sharedPreferences.getInt(genderIndexKey);
    if (stored != null) return stored.clamp(0, 1);
    final g = Globals.sharedPreferences.getString('gender')?.toLowerCase();
    if (g == 'male') return 1;
    if (g == 'female') return 0;
    return 0;
  }

  static double heightCm() {
    return Globals.sharedPreferences.getDouble(heightCmKey) ??
        Globals.sharedPreferences.getDouble('height') ??
        175.0;
  }

  static double weightKg() {
    return Globals.sharedPreferences.getDouble(weightKgKey) ??
        Globals.sharedPreferences.getDouble('weight') ??
        80.0;
  }

  /// Saves shape/gender without advancing wizard step (mid–body-shape screen).
  static Future<void> saveBodyShapeSelection({
    required int genderIndex,
    required String shapeName,
  }) async {
    await Globals.sharedPreferences.setInt(genderIndexKey, genderIndex);
    await Globals.sharedPreferences.setString(
      'gender',
      genderIndex == 0 ? 'female' : 'male',
    );
    await Globals.sharedPreferences.setString('selectedShape', shapeName);
  }

  static Future<void> saveBodyShapeDraft({
    required int genderIndex,
    required String shapeName,
  }) async {
    await saveBodyShapeSelection(
      genderIndex: genderIndex,
      shapeName: shapeName,
    );
    await setStep(stepHeightWeight);
  }

  static Future<void> saveHeightWeightDraft({
    required double heightCm,
    required double weightKg,
    required int genderIndex,
  }) async {
    await Globals.sharedPreferences.setDouble(heightCmKey, heightCm);
    await Globals.sharedPreferences.setDouble(weightKgKey, weightKg);
    await Globals.sharedPreferences.setInt(genderIndexKey, genderIndex);
    await Globals.sharedPreferences.setDouble('height', heightCm);
    await Globals.sharedPreferences.setDouble('weight', weightKg);
  }

  static Future<void> markHeightWeightComplete({
    required double heightCm,
    required double weightKg,
    required int genderIndex,
  }) async {
    await saveHeightWeightDraft(
      heightCm: heightCm,
      weightKg: weightKg,
      genderIndex: genderIndex,
    );
    await setStep(stepBmi);
  }

  static Future<void> markBmiComplete() async {
    await setStep(stepSelectDays);
  }

  /// Yoga days + session window captured on one screen → BMR next.
  static Future<void> markYogaScheduleComplete() async {
    await setStep(stepBmr);
  }

  @Deprecated('Use markYogaScheduleComplete')
  static Future<void> markSelectDaysComplete() => markYogaScheduleComplete();
}