import '../../../../app/core/config/globals.dart';

/// Android YUV conversion strategy. [legacyJpeg] is production default.
enum YuvPipelineMode {
  legacyJpeg,
  directInference,
}

abstract final class YuvPipelineConfig {
  static const String preferenceKey = 'yoga_blaze_yuv_pipeline_mode';

  static YuvPipelineMode production() => YuvPipelineMode.legacyJpeg;

  static YuvPipelineMode load() {
    final raw = Globals.sharedPreferences.getString(preferenceKey);
    return raw == 'directInference'
        ? YuvPipelineMode.directInference
        : YuvPipelineMode.legacyJpeg;
  }

  static Future<void> saveMode(YuvPipelineMode mode) async {
    await Globals.sharedPreferences.setString(
      preferenceKey,
      mode == YuvPipelineMode.directInference ? 'directInference' : 'legacyJpeg',
    );
  }

  static String nativeModeName(YuvPipelineMode mode) => switch (mode) {
        YuvPipelineMode.legacyJpeg => 'LEGACY_JPEG',
        YuvPipelineMode.directInference => 'DIRECT_INFERENCE',
      };
}