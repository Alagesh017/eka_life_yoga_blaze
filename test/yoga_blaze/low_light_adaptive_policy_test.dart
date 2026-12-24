import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/low_light/low_light_adaptive_policy.dart';
import 'package:eka_life_yoga/features/yoga_blaze/low_light/low_light_brightness.dart';

void main() {
  group('LowLightAdaptivePolicy', () {
    test('bypass bright frames', () {
      expect(
        shouldBypassLowLightEnhancement(meanLuma: 0.72, bypassAboveLuma: 0.5),
        isTrue,
      );
    });

    test('hysteresis prevents flicker', () {
      final gate = LowLightAdaptivePolicy();
      for (var i = 0; i < 10; i++) {
        gate.update(0.5);
      }
      expect(gate.enhancing, isFalse);
      for (var i = 0; i < 20; i++) {
        gate.update(0.15);
      }
      expect(gate.enhancing, isTrue);
      gate.update(0.32);
      expect(gate.enhancing, isTrue);
      for (var i = 0; i < 20; i++) {
        gate.update(0.5);
      }
      expect(gate.enhancing, isFalse);
    });

    test('reset clears state on camera switch', () {
      final gate = LowLightAdaptivePolicy();
      for (var i = 0; i < 30; i++) {
        gate.update(0.1);
      }
      expect(gate.enhancing, isTrue);
      gate.reset();
      expect(gate.enhancing, isFalse);
      expect(gate.smoothedLuma, 0.5);
    });

    test('sudden lighting spike does not instantly disable smoothing', () {
      final gate = LowLightAdaptivePolicy();
      for (var i = 0; i < 25; i++) {
        gate.update(0.12);
      }
      expect(gate.enhancing, isTrue);
      gate.update(0.95);
      expect(gate.enhancing, isTrue);
    });
  });
}