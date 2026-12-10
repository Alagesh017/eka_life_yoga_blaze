import '../../../app/core/config/globals.dart';

/// Estimates walking distance when the health platform does not provide it.
class StepDistanceEstimator {
  StepDistanceEstimator._();

  /// Default stride ≈ 0.762 m (typical adult walk).
  static const double defaultStrideMeters = 0.762;

  /// Stride from height (cm): height × 0.415 / 100 (common heuristic).
  static double strideMetersFromHeightCm(double heightCm) {
    if (heightCm < 50 || heightCm > 250) return defaultStrideMeters;
    return (heightCm * 0.415) / 100.0;
  }

  static double resolveStrideMeters() {
    final h = Globals.sharedPreferences.getDouble('height');
    if (h != null && h > 0) return strideMetersFromHeightCm(h);
    final custom =
        Globals.sharedPreferences.getDouble('sc_stride_meters');
    if (custom != null && custom > 0.3 && custom < 1.5) return custom;
    return defaultStrideMeters;
  }

  static double estimateMeters(int steps) {
    if (steps <= 0) return 0;
    return steps * resolveStrideMeters();
  }
}