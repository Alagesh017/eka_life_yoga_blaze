import 'package:flutter_test/flutter_test.dart';
import 'package:eka_life_yoga/features/yoga_practice/pose/pose_landmark.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/eval_landmark_filter_config.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/eval_landmark_stabilizer.dart';
import 'package:eka_life_yoga/features/yoga_blaze/pose/one_euro_filter.dart';

PoseLandmark _lm(int i, double x, double y, {double vis = 0.9}) => PoseLandmark(
      index: i,
      x: x,
      y: y,
      z: 0,
      visibility: vis,
      presence: vis,
    );

PoseLandmarkFrame _frame(int ts, List<PoseLandmark> lms) =>
    PoseLandmarkFrame(timestampMs: ts, landmarks: lms);

void main() {
  group('EvalLandmarkStabilizer raw mode', () {
    test('passes through coordinates unchanged', () {
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(mode: EvalLandmarkFilterMode.raw),
      );
      final input = [
        _lm(11, 0.41, 0.52),
        _lm(12, 0.59, 0.51),
      ];
      final out = stabilizer.process(_frame(1000, input));
      expect(out[11].x, 0.41);
      expect(out[11].y, 0.52);
      expect(out[12].x, 0.59);
    });
  });

  group('EvalLandmarkStabilizer one euro', () {
    test('reduces small jitter', () {
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(
          mode: EvalLandmarkFilterMode.oneEuro,
          minConfidence: 0.2,
          maxOutlierNormStep: 0.5,
        ),
      );
      stabilizer.process(_frame(0, [_lm(15, 0.5, 0.5)]));
      final a = stabilizer.process(_frame(33, [_lm(15, 0.505, 0.498)]));
      final b = stabilizer.process(_frame(66, [_lm(15, 0.495, 0.502)]));
      final spread = (a[15].x - b[15].x).abs() + (a[15].y - b[15].y).abs();
      expect(spread, lessThan(0.02));
    });

    test('rejects sudden outlier jump', () {
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(
          mode: EvalLandmarkFilterMode.oneEuro,
          maxOutlierNormStep: 0.05,
        ),
      );
      stabilizer.process(_frame(0, [_lm(16, 0.2, 0.2)]));
      final stable = stabilizer.process(_frame(40, [_lm(16, 0.21, 0.21)]));
      final afterJump =
          stabilizer.process(_frame(80, [_lm(16, 0.8, 0.8)]));
      expect((afterJump[16].x - stable[16].x).abs(), lessThan(0.15));
    });

    test('ignores out-of-order timestamp', () {
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(mode: EvalLandmarkFilterMode.oneEuro),
      );
      stabilizer.process(_frame(100, [_lm(0, 0.3, 0.3)]));
      final ooo = stabilizer.process(_frame(50, [_lm(0, 0.9, 0.9)]));
      expect(ooo[0].x, closeTo(0.3, 0.05));
      final stillOoo = stabilizer.process(_frame(90, [_lm(0, 0.31, 0.31)]));
      expect(stillOoo[0].x, closeTo(0.3, 0.05));
    });

    test('resets on long frame gap', () {
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(
          mode: EvalLandmarkFilterMode.oneEuro,
          maxTimeGapMs: 100,
        ),
      );
      stabilizer.process(_frame(0, [_lm(0, 0.1, 0.1)]));
      final out = stabilizer.process(_frame(500, [_lm(0, 0.9, 0.9)]));
      expect(out[0].x, closeTo(0.9, 0.01));
    });

    test('reset clears filter state', () {
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(mode: EvalLandmarkFilterMode.oneEuro),
      );
      stabilizer.process(_frame(0, [_lm(0, 0.2, 0.2)]));
      stabilizer.process(_frame(33, [_lm(0, 0.25, 0.25)]));
      stabilizer.reset();
      final out = stabilizer.process(_frame(100, [_lm(0, 0.7, 0.7)]));
      expect(out[0].x, 0.7);
    });
  });

  group('EvalLandmarkStabilizer adaptive low-pass', () {
    test('holds previous on low confidence', () {
      final stabilizer = EvalLandmarkStabilizer(
        const EvalLandmarkFilterConfig(
          mode: EvalLandmarkFilterMode.adaptiveLowPass,
          minConfidence: 0.5,
        ),
      );
      stabilizer.process(_frame(0, [_lm(25, 0.4, 0.4, vis: 0.9)]));
      final out =
          stabilizer.process(_frame(40, [_lm(25, 0.9, 0.9, vis: 0.1)]));
      expect(out[25].x, closeTo(0.4, 0.15));
    });
  });

  group('OneEuroFilter1D', () {
    test('first sample passes through', () {
      final f = OneEuroFilter1D(
        minCutoff: 1.0,
        beta: 0.007,
        derivativeCutoff: 1.0,
      );
      expect(f.filter(0.42, 1.0, null), 0.42);
    });
  });
}