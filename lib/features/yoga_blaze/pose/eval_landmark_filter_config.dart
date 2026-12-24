import '../../../app/core/config/globals.dart';
import '../../performance/models/camera_performance_level.dart';
import '../../performance/services/camera_performance_settings.dart';

/// Evaluation-side landmark filtering mode (overlay uses [PoseLandmarkStabilizer]).
enum EvalLandmarkFilterMode {
  /// Production default — landmarks passed through unchanged.
  raw,

  /// One Euro Filter per landmark axis (timestamp-based).
  oneEuro,

  /// Confidence-weighted exponential smoothing with outlier cap.
  adaptiveLowPass,
}

/// Central tuning for experimental eval filtering. Overlay smoothing is separate.
class EvalLandmarkFilterConfig {
  const EvalLandmarkFilterConfig({
    required this.mode,
    this.minConfidence = 0.25,
    this.maxTimeGapMs = 450,
    this.maxOutlierNormStep = 0.12,
    this.oneEuroMinCutoff = 1.2,
    this.oneEuroBeta = 0.007,
    this.oneEuroDerivativeCutoff = 1.0,
    this.oneEuroBetaExtremity = 0.02,
    this.adaptiveAlphaCore = 0.42,
    this.adaptiveAlphaExtremity = 0.58,
    this.lowConfidenceHoldMs = 400,
  });

  final EvalLandmarkFilterMode mode;
  final double minConfidence;
  final int maxTimeGapMs;
  final double maxOutlierNormStep;

  final double oneEuroMinCutoff;
  final double oneEuroBeta;
  final double oneEuroDerivativeCutoff;
  final double oneEuroBetaExtremity;

  final double adaptiveAlphaCore;
  final double adaptiveAlphaExtremity;
  final int lowConfidenceHoldMs;

  static const String preferenceKey = 'yoga_blaze_eval_landmark_filter_mode';

  static EvalLandmarkFilterConfig production() => const EvalLandmarkFilterConfig(
        mode: EvalLandmarkFilterMode.raw,
      );

  static EvalLandmarkFilterConfig load() {
    final stored = Globals.sharedPreferences.getString(preferenceKey);
    final mode = _modeFromStorage(stored);
    if (mode == EvalLandmarkFilterMode.raw) {
      return production();
    }
    return EvalLandmarkFilterConfig(
      mode: mode,
      oneEuroMinCutoff: _cutoffForPerformance(),
      oneEuroBeta: mode == EvalLandmarkFilterMode.oneEuro ? 0.007 : 0.007,
    );
  }

  static double _cutoffForPerformance() {
    switch (CameraPerformanceSettings.load()) {
      case CameraPerformanceLevel.low:
        return 1.0;
      case CameraPerformanceLevel.medium:
        return 1.2;
      case CameraPerformanceLevel.high:
        return 1.4;
    }
  }

  static EvalLandmarkFilterMode _modeFromStorage(String? value) {
    switch (value) {
      case 'one_euro':
        return EvalLandmarkFilterMode.oneEuro;
      case 'adaptive_low_pass':
        return EvalLandmarkFilterMode.adaptiveLowPass;
      default:
        return EvalLandmarkFilterMode.raw;
    }
  }

  static Future<void> saveMode(EvalLandmarkFilterMode mode) async {
    final s = switch (mode) {
      EvalLandmarkFilterMode.raw => 'raw',
      EvalLandmarkFilterMode.oneEuro => 'one_euro',
      EvalLandmarkFilterMode.adaptiveLowPass => 'adaptive_low_pass',
    };
    await Globals.sharedPreferences.setString(preferenceKey, s);
  }

  /// Indices with higher movement sensitivity (extremities).
  static const Set<int> extremityIndices = {
    13, 14, 15, 16, // arms to wrists
    25, 26, 27, 28, // legs to ankles
    17, 18, 19, 20, 21, 22, // feet detail
  };

  static const Set<int> coreIndices = {
    11, 12, // shoulders
    23, 24, // hips
    25, 26, // knees (blend: treat as core for euro beta)
  };
}