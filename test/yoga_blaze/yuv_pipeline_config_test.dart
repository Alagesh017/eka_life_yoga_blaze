import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/camera/native/yuv_pipeline_config.dart';

void main() {
  test('production default is legacy JPEG path', () {
    expect(YuvPipelineConfig.production(), YuvPipelineMode.legacyJpeg);
    expect(
      YuvPipelineConfig.nativeModeName(YuvPipelineMode.legacyJpeg),
      'LEGACY_JPEG',
    );
  });
}