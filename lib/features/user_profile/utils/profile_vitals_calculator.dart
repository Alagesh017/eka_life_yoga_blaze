import 'package:shared_preferences/shared_preferences.dart';

/// Same BMI / BMR rules as [ProfileBodyController._recomputeVitals].
abstract final class ProfileVitalsCalculator {
  static int? ageFromDob(DateTime? dob) {
    if (dob == null) return null;
    final now = DateTime.now();
    var age = now.year - dob.year;
    final hasHadBirthday = (now.month > dob.month) ||
        (now.month == dob.month && now.day >= dob.day);
    if (!hasHadBirthday) age -= 1;
    return age;
  }

  static DateTime? parseDob(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final s = raw.trim();
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  static bool isFemaleGender(String? gender) {
    final s = gender?.toLowerCase().trim() ?? '';
    return s == 'female' || s == 'f' || s == '2' || s == '0';
  }

  static double? _asDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  static ({double? bmi, double? bmr}) compute({
    double? heightCm,
    double? weightKg,
    DateTime? dob,
    int? ageYears,
    String? gender,
    double? fallbackBmi,
    double? fallbackBmr,
  }) {
    double? bmi;
    if (heightCm != null &&
        heightCm > 0 &&
        weightKg != null &&
        weightKg > 0) {
      final v = weightKg / ((heightCm / 100) * (heightCm / 100));
      if (v.isFinite && v > 0) bmi = v;
    }
    bmi ??= fallbackBmi != null && fallbackBmi > 0 ? fallbackBmi : null;

    final age = ageYears ?? ageFromDob(dob);
    double? bmr;
    if (heightCm != null &&
        heightCm > 0 &&
        weightKg != null &&
        weightKg > 0 &&
        age != null &&
        age >= 0) {
      final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
      final v = isFemaleGender(gender) ? (base - 161.0) : (base + 5.0);
      if (v.isFinite && v > 0) bmr = v;
    }
    bmr ??= fallbackBmr != null && fallbackBmr > 0 ? fallbackBmr : null;

    return (bmi: bmi, bmr: bmr);
  }

  static ({double? bmi, double? bmr}) resolve({
    Map<String, dynamic>? profile,
    SharedPreferences? prefs,
  }) {
    final p = prefs;
    double? height = _asDouble(profile?['height']);
    double? weight = _asDouble(profile?['weight']);
    height ??= p?.getDouble('height');
    weight ??= p?.getDouble('weight');

    final gender = profile?['gender']?.toString() ??
        p?.getString('gender');

    DateTime? dob = parseDob(profile?['dob']?.toString());
    dob ??= parseDob(p?.getString('dob'));

    var age = _asDouble(profile?['age'])?.round();
    age ??= p?.getInt('age');

    final fallbackBmi =
        _asDouble(profile?['BMI']) ?? p?.getDouble('bmi');
    final fallbackBmr =
        _asDouble(profile?['BMR']) ?? p?.getDouble('bmr');

    return compute(
      heightCm: height,
      weightKg: weight,
      dob: dob,
      ageYears: age,
      gender: gender,
      fallbackBmi: fallbackBmi,
      fallbackBmr: fallbackBmr,
    );
  }

  static Map<String, dynamic> enrichMap(Map<String, dynamic> user) {
    final vitals = resolve(profile: user);
    final out = Map<String, dynamic>.from(user);
    if (vitals.bmi != null) {
      out['BMI'] = double.parse(vitals.bmi!.toStringAsFixed(1));
    }
    if (vitals.bmr != null) {
      out['BMR'] = double.parse(vitals.bmr!.toStringAsFixed(1));
    }
    return out;
  }
}