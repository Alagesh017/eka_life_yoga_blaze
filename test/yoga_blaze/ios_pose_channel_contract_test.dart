import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/low_light/low_light_inference_config.dart';

/// Documents Dart ↔ iOS native string contract (mirrors Android Kotlin enums).
void main() {
  test('low-light native mode names match iOS Swift raw values', () {
    for (final mode in LowLightInferenceMode.values) {
      final cfg = LowLightInferenceConfig(mode: mode);
      final map = cfg.toNativeMap();
      expect(map['mode'], isA<String>());
      expect((map['mode'] as String).toUpperCase(), map['mode']);
    }
    expect(
      const LowLightInferenceConfig(mode: LowLightInferenceMode.off).toNativeMap()['mode'],
      'OFF',
    );
    expect(
      const LowLightInferenceConfig(mode: LowLightInferenceMode.adaptiveAuto)
          .toNativeMap()['mode'],
      'ADAPTIVE_AUTO',
    );
  });
}