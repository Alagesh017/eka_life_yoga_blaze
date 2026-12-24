import 'package:camera/camera.dart';

import '../../../yoga_practice/pose/pose_landmark.dart';
import 'landmark_recording_models.dart';

/// Synthetic landmark sequences for unit tests only — not device performance data.
abstract final class SyntheticLandmarkSequences {
  static const _bufW = 1280;
  static const _bufH = 720;
  static const _rot = 90;
  static const _lens = CameraLensDirection.front;
  static const _canvasW = 360.0;
  static const _canvasH = 640.0;

  static LandmarkRecording staticPose() => _build(
        name: 'synthetic_static_pose',
        frames: _staticHold(baseX: 0.5, baseY: 0.5, count: 60),
      );

  static LandmarkRecording slowMovement() => _build(
        name: 'synthetic_slow_movement',
        frames: _ramp(
          fromX: 0.4,
          toX: 0.55,
          count: 90,
          wristIndex: 15,
        ),
      );

  static LandmarkRecording fastArmMovement() => _build(
        name: 'synthetic_fast_arm',
        frames: _steps(
          index: 15,
          positions: const [
            (0.35, 0.45),
            (0.62, 0.42),
            (0.38, 0.48),
          ],
          framesPerStep: 4,
        ),
      );

  static LandmarkRecording fastLegMovement() => _build(
        name: 'synthetic_fast_leg',
        frames: _steps(
          index: 27,
          positions: const [
            (0.42, 0.78),
            (0.52, 0.74),
            (0.46, 0.8),
          ],
          framesPerStep: 4,
        ),
      );

  static LandmarkRecording poseTransition() => _build(
        name: 'synthetic_pose_transition',
        frames: [
          ..._staticHold(baseX: 0.45, baseY: 0.5, count: 30),
          ..._ramp(fromX: 0.45, toX: 0.6, count: 40, wristIndex: 15),
        ],
      );

  static LandmarkRecording occlusion() => _build(
        name: 'synthetic_occlusion',
        frames: _occlusionHold(),
      );

  static LandmarkRecording lowConfidence() => _build(
        name: 'synthetic_low_confidence',
        frames: _lowConfidence(),
      );

  static LandmarkRecording suddenJumps() => _build(
        name: 'synthetic_sudden_jumps',
        frames: _suddenJumps(),
      );

  static LandmarkRecording longTimestampGaps() => _build(
        name: 'synthetic_long_gaps',
        frames: _longGaps(),
      );

  static LandmarkRecording outOfOrderTimestamps() => _build(
        name: 'synthetic_out_of_order',
        frames: _outOfOrder(),
      );

  static List<LandmarkRecording> catalog() => [
        staticPose(),
        slowMovement(),
        fastArmMovement(),
        fastLegMovement(),
        poseTransition(),
        occlusion(),
        lowConfidence(),
        suddenJumps(),
        longTimestampGaps(),
        outOfOrderTimestamps(),
      ];

  static LandmarkRecording _build({
    required String name,
    required List<RecordedLandmarkFrame> frames,
  }) =>
      LandmarkRecording.fromFrames(
        name: name,
        frames: frames,
        isSynthetic: true,
      );

  static List<RecordedLandmarkFrame> _staticHold({
    required double baseX,
    required double baseY,
    required int count,
  }) {
    return List.generate(count, (seq) {
      return _frame(
        seq: seq,
        ts: seq * 33,
        landmarks: _skeleton(baseX, baseY),
      );
    });
  }

  static List<RecordedLandmarkFrame> _ramp({
    required double fromX,
    required double toX,
    required int count,
    required int wristIndex,
  }) {
    return List.generate(count, (seq) {
      final t = seq / (count - 1);
      final x = fromX + (toX - fromX) * t;
      final lms = _replaceIndex(
        _skeleton(0.5, 0.5),
        wristIndex,
        _lm(wristIndex, x, 0.42 + 0.02 * t),
      );
      return _frame(seq: seq, ts: seq * 33, landmarks: lms);
    });
  }

  static List<RecordedLandmarkFrame> _steps({
    required int index,
    required List<(double, double)> positions,
    required int framesPerStep,
  }) {
    final out = <RecordedLandmarkFrame>[];
    var seq = 0;
    var ts = 0;
    for (final (x, y) in positions) {
      for (var i = 0; i < framesPerStep; i++) {
        final lms = _replaceIndex(_skeleton(0.5, 0.5), index, _lm(index, x, y));
        out.add(_frame(seq: seq++, ts: ts, landmarks: lms));
        ts += 16;
      }
    }
    return out;
  }

  static List<RecordedLandmarkFrame> _occlusionHold() {
    final out = <RecordedLandmarkFrame>[];
    for (var seq = 0; seq < 50; seq++) {
      final lms = seq < 20 || seq > 35
          ? _skeleton(0.5, 0.5)
          : <PoseLandmark>[_lm(11, 0.4, 0.35), _lm(12, 0.6, 0.35)];
      out.add(_frame(seq: seq, ts: seq * 33, landmarks: lms));
    }
    return out;
  }

  static List<RecordedLandmarkFrame> _lowConfidence() {
    return List.generate(40, (seq) {
      final lms = _replaceIndex(
        _skeleton(0.5, 0.5),
        15,
        _lm(15, 0.55, 0.45, vis: seq.isEven ? 0.9 : 0.05),
      );
      return _frame(seq: seq, ts: seq * 33, landmarks: lms);
    });
  }

  static List<RecordedLandmarkFrame> _suddenJumps() {
    final out = <RecordedLandmarkFrame>[];
    for (var seq = 0; seq < 30; seq++) {
      var lms = _skeleton(0.5, 0.5);
      if (seq == 15) {
        lms = _replaceIndex(lms, 16, _lm(16, 0.85, 0.2));
      }
      out.add(_frame(seq: seq, ts: seq * 33, landmarks: lms));
    }
    return out;
  }

  static List<RecordedLandmarkFrame> _longGaps() {
    return [
      _frame(seq: 0, ts: 0, landmarks: _skeleton(0.48, 0.5)),
      _frame(seq: 1, ts: 600, landmarks: _skeleton(0.52, 0.5)),
    ];
  }

  static List<RecordedLandmarkFrame> _outOfOrder() {
    return [
      _frame(seq: 0, ts: 100, landmarks: _skeleton(0.3, 0.3)),
      _frame(seq: 1, ts: 50, landmarks: _skeleton(0.9, 0.9)),
      _frame(seq: 2, ts: 130, landmarks: _skeleton(0.31, 0.31)),
    ];
  }

  static RecordedLandmarkFrame _frame({
    required int seq,
    required int ts,
    required List<PoseLandmark> landmarks,
  }) =>
      RecordedLandmarkFrame(
        sequence: seq,
        timestampMs: ts,
        landmarks: landmarks,
        bufferWidth: _bufW,
        bufferHeight: _bufH,
        rotationDegrees: _rot,
        lensDirection: _lens,
        modelLabel: 'synthetic',
        canvasWidth: _canvasW,
        canvasHeight: _canvasH,
      );

  static List<PoseLandmark> _skeleton(double cx, double cy) => [
        _lm(11, cx - 0.08, cy - 0.15),
        _lm(12, cx + 0.08, cy - 0.15),
        _lm(23, cx - 0.06, cy + 0.05),
        _lm(24, cx + 0.06, cy + 0.05),
        _lm(13, cx - 0.1, cy - 0.05),
        _lm(14, cx + 0.1, cy - 0.05),
        _lm(15, cx - 0.12, cy + 0.02),
        _lm(16, cx + 0.12, cy + 0.02),
        _lm(25, cx - 0.07, cy + 0.18),
        _lm(26, cx + 0.07, cy + 0.18),
        _lm(27, cx - 0.08, cy + 0.32),
        _lm(28, cx + 0.08, cy + 0.32),
      ];

  static List<PoseLandmark> _replaceIndex(
    List<PoseLandmark> src,
    int index,
    PoseLandmark replacement,
  ) {
    final out = <PoseLandmark>[];
    var replaced = false;
    for (final l in src) {
      if (l.index == index) {
        out.add(replacement);
        replaced = true;
      } else {
        out.add(l);
      }
    }
    if (!replaced) out.add(replacement);
    return out;
  }

  static PoseLandmark _lm(
    int i,
    double x,
    double y, {
    double vis = 0.92,
  }) =>
      PoseLandmark(
        index: i,
        x: x,
        y: y,
        z: 0,
        visibility: vis,
        presence: vis,
      );
}