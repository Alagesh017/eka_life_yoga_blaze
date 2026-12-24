import '../../../app/core/config/globals.dart';

/// Inference-only low-light preprocessing (native). Preview unchanged. Default [off].
enum LowLightInferenceMode {
  off,
  brightnessContrast,
  gamma,
  adaptiveContrast,
  tileLocal,
  adaptiveAuto,
}

class LowLightInferenceConfig {
  const LowLightInferenceConfig({
    this.mode = LowLightInferenceMode.off,
    this.gamma = 1.12,
    this.brightnessOffset = 0.05,
    this.contrast = 1.10,
    this.darkEnterLuma = 0.28,
    this.darkExitLuma = 0.36,
    this.maxGain = 1.30,
    this.tileGrid = 4,
  });

  final LowLightInferenceMode mode;
  final double gamma;
  final double brightnessOffset;
  final double contrast;
  final double darkEnterLuma;
  final double darkExitLuma;
  final double maxGain;
  final int tileGrid;

  static const String preferenceKey = 'yoga_blaze_low_light_inference_mode';

  static LowLightInferenceConfig production() =>
      const LowLightInferenceConfig(mode: LowLightInferenceMode.off);

  static LowLightInferenceConfig load() {
    final stored = Globals.sharedPreferences.getString(preferenceKey);
    final mode = _modeFromStorage(stored);
    return LowLightInferenceConfig(mode: mode);
  }

  static Future<void> saveMode(LowLightInferenceMode mode) async {
    await Globals.sharedPreferences.setString(preferenceKey, mode.name);
  }

  Map<String, dynamic> toNativeMap() => {
        'mode': _nativeModeName(mode),
        'gamma': gamma,
        'brightnessOffset': brightnessOffset,
        'contrast': contrast,
        'darkEnterLuma': darkEnterLuma,
        'darkExitLuma': darkExitLuma,
        'maxGain': maxGain,
        'tileGrid': tileGrid,
      };

  static String _nativeModeName(LowLightInferenceMode mode) => switch (mode) {
        LowLightInferenceMode.off => 'OFF',
        LowLightInferenceMode.brightnessContrast => 'BRIGHTNESS_CONTRAST',
        LowLightInferenceMode.gamma => 'GAMMA',
        LowLightInferenceMode.adaptiveContrast => 'ADAPTIVE_CONTRAST',
        LowLightInferenceMode.tileLocal => 'TILE_LOCAL',
        LowLightInferenceMode.adaptiveAuto => 'ADAPTIVE_AUTO',
      };

  static LowLightInferenceMode _modeFromStorage(String? raw) {
    switch (raw) {
      case 'brightnessContrast':
        return LowLightInferenceMode.brightnessContrast;
      case 'gamma':
        return LowLightInferenceMode.gamma;
      case 'adaptiveContrast':
        return LowLightInferenceMode.adaptiveContrast;
      case 'tileLocal':
        return LowLightInferenceMode.tileLocal;
      case 'adaptiveAuto':
        return LowLightInferenceMode.adaptiveAuto;
      default:
        return LowLightInferenceMode.off;
    }
  }
}