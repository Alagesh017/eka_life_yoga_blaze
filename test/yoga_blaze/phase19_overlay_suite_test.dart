import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_blaze/camera/pose/landmark_processor.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/full_body_visibility_evaluator.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/full_body_visibility_state.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/overlay_landmark_selection.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/overlay_micro_stabilizer.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/eval_landmark_filter_config.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/eval_landmark_stabilizer.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/overlay_landmark_mode.dart';
import 'package:eka_life_yoga/features/yoga_blaze/yoga/pose_landmark_stabilizer.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_landmark.dart';

List<PoseLandmark> _fullBodyFrame({
  double centerX = 0.5,
  double yTop = 0.25,
  double yAnkle = 0.85,
}) {
  final out = List<PoseLandmark>.generate(
    kPoseLandmarkCount,
    (i) => PoseLandmark(
      index: i,
      x: 0,
      y: 0,
      z: 0,
      visibility: 0,
      presence: 0,
    ),
  );
  void major(int i, double x, double y) {
    out[i] = PoseLandmark(
      index: i,
      x: x,
      y: y,
      z: 0,
      visibility: 0.95,
      presence: 0.95,
    );
  }

  major(11, centerX - 0.12, yTop);
  major(12, centerX + 0.12, yTop);
  major(13, centerX - 0.18, yTop + 0.12);
  major(14, centerX + 0.18, yTop + 0.12);
  major(15, centerX - 0.22, yTop + 0.28);
  major(16, centerX + 0.22, yTop + 0.28);
  major(23, centerX - 0.1, yTop + 0.38);
  major(24, centerX + 0.1, yTop + 0.38);
  major(25, centerX - 0.1, yTop + 0.58);
  major(26, centerX + 0.1, yTop + 0.58);
  major(27, centerX - 0.1, yAnkle);
  major(28, centerX + 0.1, yAnkle);
  out[0] = PoseLandmark(
    index: 0,
    x: centerX,
    y: yTop - 0.08,
    z: 0,
    visibility: 0.9,
    presence: 0.9,
  );
  return out;
}

void main() {
  group('Overlay landmark selection', () {
    test('exactly 12 major joints', () {
      expect(OverlayLandmarkSelection.majorIndices.length, 12);
    });

    test('hidden landmarks do not overlap majors', () {
      for (final m in OverlayLandmarkSelection.majorIndices) {
        expect(OverlayLandmarkSelection.hiddenOverlayIndices.contains(m), isFalse);
      }
    });

    test('skeleton edges only connect major indices', () {
      for (final (a, b) in OverlayLandmarkSelection.majorConnections) {
        expect(OverlayLandmarkSelection.majorIndexSet.contains(a), isTrue);
        expect(OverlayLandmarkSelection.majorIndexSet.contains(b), isTrue);
      }
    });

    test('face and foot-end indices are hidden set', () {
      expect(OverlayLandmarkSelection.hiddenOverlayIndices, contains(0));
      expect(OverlayLandmarkSelection.hiddenOverlayIndices, contains(29));
      expect(OverlayLandmarkSelection.hiddenOverlayIndices, contains(32));
    });
  });

  group('Overlay micro-stabilizer', () {
    test('suppresses minor jitter', () {
      final micro = OverlayMicroStabilizer(deadband: 0.0045);
      final base = _fullBodyFrame();
      micro.apply(base);
      final jitter = List<PoseLandmark>.from(base);
      jitter[15] = jitter[15].copyWith(x: jitter[15].x + 0.002);
      final out = micro.apply(jitter);
      expect(out[15].x, closeTo(base[15].x, 0.0001));
    });

    test('accepts genuine movement immediately', () {
      final micro = OverlayMicroStabilizer(deadband: 0.0045);
      final base = _fullBodyFrame();
      micro.apply(base);
      final moved = List<PoseLandmark>.from(base);
      moved[15] = moved[15].copyWith(x: moved[15].x + 0.05);
      final out = micro.apply(moved);
      expect(out[15].x, closeTo(moved[15].x, 0.0001));
    });

    test('reset clears held state', () {
      final micro = OverlayMicroStabilizer(deadband: 0.0045);
      micro.apply(_fullBodyFrame());
      micro.reset();
      final fresh = _fullBodyFrame();
      fresh[15] = fresh[15].copyWith(x: fresh[15].x + 0.002);
      final out = micro.apply(fresh);
      expect(out[15].x, closeTo(fresh[15].x, 0.0001));
    });
  });

  group('Full-body visibility', () {
    test('all majors visible → show overlay', () {
      final ev = FullBodyVisibilityEvaluator(confidenceThreshold: 0.5);
      final r = ev.evaluate(_fullBodyFrame(), 100);
      expect(r.instant, FullBodyVisibilityState.fullBodyVisible);
      expect(r.showOverlay, isTrue);
    });

    test('ankles below frame → hide overlay', () {
      final ev = FullBodyVisibilityEvaluator(confidenceThreshold: 0.5);
      final frame = _fullBodyFrame(yAnkle: 0.99);
      final r = ev.evaluate(frame, 100);
      expect(r.showOverlay, isFalse);
      expect(r.voiceHintKey, isNotNull);
    });

    test('no person → not detected', () {
      final ev = FullBodyVisibilityEvaluator();
      final r = ev.evaluate(const [], 100);
      expect(r.instant, FullBodyVisibilityState.bodyNotDetected);
    });

    test('partial framing still exposes voice hint key', () {
      final ev = FullBodyVisibilityEvaluator();
      ev.setActivePractice(true);
      ev.establishedFullBody = true;
      final r = ev.evaluate(_fullBodyFrame(yAnkle: 0.99), 200);
      expect(r.voiceHintKey, isNotNull);
    });
  });

  group('Eval landmarks unchanged by overlay path', () {
    test('raw eval list matches native frame', () {
      final proc = LandmarkProcessor(
        PoseLandmarkStabilizer(mode: OverlayLandmarkMode.responsive),
        EvalLandmarkStabilizer(
          const EvalLandmarkFilterConfig(
            mode: EvalLandmarkFilterMode.raw,
          ),
        ),
      );
      final native = [
        const PoseLandmark(
          index: 15,
          x: 0.4,
          y: 0.6,
          z: 0,
          visibility: 0.9,
          presence: 0.9,
        ),
      ];
      final frame = PoseLandmarkFrame(timestampMs: 1, landmarks: native);
      final out = proc.process(frame);
      expect(out.rawLandmarks, native);
      expect(out.evalLandmarks.length, greaterThan(0));
    });
  });
}

extension on PoseLandmark {
  PoseLandmark copyWith({double? x}) => PoseLandmark(
        index: index,
        x: x ?? this.x,
        y: y,
        z: z,
        visibility: visibility,
        presence: presence,
      );
}