import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/overlay_landmark_mode.dart';
import 'package:eka_life_yoga/features/yoga_blaze/yoga/pose_landmark_stabilizer.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_landmark.dart';

void main() {
  group('Overlay responsive mode', () {
    test('fast step uses new coordinates without EMA trailing', () {
      final stabilizer = PoseLandmarkStabilizer(
        mode: OverlayLandmarkMode.responsive,
      );
      final frameA = PoseLandmarkFrame(
        timestampMs: 1,
        landmarks: [
          const PoseLandmark(
            index: 15,
            x: 0.2,
            y: 0.3,
            z: 0,
            visibility: 0.9,
            presence: 0.9,
          ),
        ],
      );
      final frameB = PoseLandmarkFrame(
        timestampMs: 2,
        landmarks: [
          const PoseLandmark(
            index: 15,
            x: 0.7,
            y: 0.8,
            z: 0,
            visibility: 0.9,
            presence: 0.9,
          ),
        ],
      );
      stabilizer.process(frameA);
      final out = stabilizer.process(frameB);
      final wrist = out.firstWhere((l) => l.index == 15);
      expect(wrist.x, closeTo(0.7, 0.001));
      expect(wrist.y, closeTo(0.8, 0.001));
    });

    test('stabilized mode smooths large steps', () {
      final stabilizer = PoseLandmarkStabilizer(
        mode: OverlayLandmarkMode.stabilized,
        smoothAlpha: 0.38,
        maxNormStep: 0.045,
      );
      final frameA = PoseLandmarkFrame(
        timestampMs: 1,
        landmarks: [
          const PoseLandmark(
            index: 15,
            x: 0.2,
            y: 0.3,
            z: 0,
            visibility: 0.9,
            presence: 0.9,
          ),
        ],
      );
      final frameB = PoseLandmarkFrame(
        timestampMs: 2,
        landmarks: [
          const PoseLandmark(
            index: 15,
            x: 0.7,
            y: 0.8,
            z: 0,
            visibility: 0.9,
            presence: 0.9,
          ),
        ],
      );
      stabilizer.process(frameA);
      final out = stabilizer.process(frameB);
      final wrist = out.firstWhere((l) => l.index == 15);
      expect(wrist.x, isNot(closeTo(0.7, 0.001)));
      expect(wrist.x, greaterThan(0.2));
      expect(wrist.x, lessThan(0.7));
    });
  });
}