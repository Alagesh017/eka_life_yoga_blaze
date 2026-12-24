import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/camera/native/yuv_pipeline_config.dart';
import 'package:eka_life_yoga/features/yoga_blaze/low_light/low_light_inference_config.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/eval_landmark_filter_config.dart';
import 'package:eka_life_yoga/features/yoga_blaze/validation/e2e_validation_profile.dart';

void main() {
  test('profile A matches production baseline settings', () {
    const p = E2eValidationProfile.aLegacyJpegRaw;
    expect(p.isProductionBaseline, isTrue);
    expect(p.yuvMode, YuvPipelineMode.legacyJpeg);
    expect(p.evalMode, EvalLandmarkFilterMode.raw);
    expect(p.lowLightMode, LowLightInferenceMode.off);
  });

  test('profile E enables direct YUV and adaptive low-light only', () {
    const p = E2eValidationProfile.eDirectYuvAdaptiveLowLight;
    expect(p.yuvMode, YuvPipelineMode.directInference);
    expect(p.evalMode, EvalLandmarkFilterMode.raw);
    expect(p.lowLightMode, LowLightInferenceMode.adaptiveAuto);
  });

  test('profiles B and D differ only by eval filter', () {
    const b = E2eValidationProfile.bDirectYuvRaw;
    const d = E2eValidationProfile.dDirectYuvFiltered;
    expect(b.yuvMode, d.yuvMode);
    expect(b.evalMode, EvalLandmarkFilterMode.raw);
    expect(d.evalMode, EvalLandmarkFilterMode.oneEuro);
  });
}