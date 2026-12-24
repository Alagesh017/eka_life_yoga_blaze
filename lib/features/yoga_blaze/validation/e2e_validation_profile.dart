import '../camera/native/yuv_pipeline_config.dart';
import '../low_light/low_light_inference_config.dart';
import '../pose/eval_landmark_filter_config.dart';

/// Locked benchmark configurations for Phase 16 (one active per device session).
enum E2eValidationProfile {
  /// Production baseline: legacy JPEG, raw eval, low-light OFF.
  aLegacyJpegRaw,

  /// Direct YUV inference path, raw eval, low-light OFF.
  bDirectYuvRaw,

  /// Legacy JPEG + experimental eval filter (one_euro OR adaptive — pick before run).
  cLegacyJpegFiltered,

  /// Direct YUV + experimental eval filter.
  dDirectYuvFiltered,

  /// Direct YUV + adaptive low-light AUTO (inference only).
  eDirectYuvAdaptiveLowLight,
}

extension E2eValidationProfileSpec on E2eValidationProfile {
  String get id => switch (this) {
        E2eValidationProfile.aLegacyJpegRaw => 'A',
        E2eValidationProfile.bDirectYuvRaw => 'B',
        E2eValidationProfile.cLegacyJpegFiltered => 'C',
        E2eValidationProfile.dDirectYuvFiltered => 'D',
        E2eValidationProfile.eDirectYuvAdaptiveLowLight => 'E',
      };

  String get label => switch (this) {
        E2eValidationProfile.aLegacyJpegRaw =>
          'A — Legacy JPEG / raw eval / low-light OFF',
        E2eValidationProfile.bDirectYuvRaw =>
          'B — Direct YUV / raw eval / low-light OFF',
        E2eValidationProfile.cLegacyJpegFiltered =>
          'C — Legacy JPEG / filtered eval',
        E2eValidationProfile.dDirectYuvFiltered =>
          'D — Direct YUV / filtered eval',
        E2eValidationProfile.eDirectYuvAdaptiveLowLight =>
          'E — Direct YUV / raw eval / adaptive low-light',
      };

  bool get isProductionBaseline =>
      this == E2eValidationProfile.aLegacyJpegRaw;

  YuvPipelineMode get yuvMode => switch (this) {
        E2eValidationProfile.aLegacyJpegRaw ||
        E2eValidationProfile.cLegacyJpegFiltered =>
          YuvPipelineMode.legacyJpeg,
        E2eValidationProfile.bDirectYuvRaw ||
        E2eValidationProfile.dDirectYuvFiltered ||
        E2eValidationProfile.eDirectYuvAdaptiveLowLight =>
          YuvPipelineMode.directInference,
      };

  EvalLandmarkFilterMode get evalMode => switch (this) {
        E2eValidationProfile.aLegacyJpegRaw ||
        E2eValidationProfile.bDirectYuvRaw ||
        E2eValidationProfile.eDirectYuvAdaptiveLowLight =>
          EvalLandmarkFilterMode.raw,
        E2eValidationProfile.cLegacyJpegFiltered ||
        E2eValidationProfile.dDirectYuvFiltered =>
          EvalLandmarkFilterMode.oneEuro,
      };

  LowLightInferenceMode get lowLightMode => switch (this) {
        E2eValidationProfile.eDirectYuvAdaptiveLowLight =>
          LowLightInferenceMode.adaptiveAuto,
        _ => LowLightInferenceMode.off,
      };
}

/// Persists profile settings to SharedPreferences (reopen practice to sync native).
abstract final class E2eValidationProfileApplier {
  static Future<void> apply(E2eValidationProfile profile) async {
    await YuvPipelineConfig.saveMode(profile.yuvMode);
    await EvalLandmarkFilterConfig.saveMode(profile.evalMode);
    await LowLightInferenceConfig.saveMode(profile.lowLightMode);
  }

  static Future<E2eValidationProfile?> detectActive() async {
    final yuv = YuvPipelineConfig.load();
    final eval = EvalLandmarkFilterConfig.load().mode;
    final ll = LowLightInferenceConfig.load().mode;
    for (final p in E2eValidationProfile.values) {
      if (p.yuvMode == yuv &&
          p.evalMode == eval &&
          p.lowLightMode == ll) {
        return p;
      }
    }
    return null;
  }
}