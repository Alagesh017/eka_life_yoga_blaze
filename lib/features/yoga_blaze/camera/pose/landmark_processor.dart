import '../../../yoga_practice/pose/pose_landmark.dart';
import '../../pose/eval_landmark_filter_config.dart';
import '../../pose/eval_landmark_stabilizer.dart';
import '../../pose/overlay_landmark_mode.dart';
import '../../pose/overlay_micro_stabilizer.dart';
import '../../yoga/pose_landmark_stabilizer.dart';

/// Overlay path (stabilizer + micro deadband) + eval filtering (raw by default).
class LandmarkProcessor {
  LandmarkProcessor(
    this._overlayStabilizer, [
    EvalLandmarkStabilizer? evalStabilizer,
    OverlayMicroStabilizer? microStabilizer,
  ])  : _evalStabilizer = evalStabilizer ?? EvalLandmarkStabilizer(),
        _microStabilizer = microStabilizer ?? OverlayMicroStabilizer();

  final PoseLandmarkStabilizer _overlayStabilizer;
  final OverlayMicroStabilizer _microStabilizer;
  final EvalLandmarkStabilizer _evalStabilizer;

  EvalLandmarkFilterMode get evalFilterMode => _evalStabilizer.config.mode;

  LandmarkProcessorResult process(PoseLandmarkFrame frame) {
    final overlayBase = _overlayStabilizer.process(frame);
    final overlay =
        overlayBase.length == kPoseLandmarkCount
            ? _microStabilizer.apply(overlayBase)
            : overlayBase;
    final eval = _evalStabilizer.process(frame);
    return LandmarkProcessorResult(
      overlayLandmarks: overlay,
      evalLandmarks: eval,
      rawLandmarks: frame.landmarks,
      timestampMs: frame.timestampMs,
    );
  }

  void reset() {
    _overlayStabilizer.reset();
    _microStabilizer.reset();
    _evalStabilizer.reset();
  }

  void reloadEvalConfig() => _evalStabilizer.reloadConfig();

  void reloadOverlayConfig() {
    _overlayStabilizer.mode = OverlayLandmarkConfig.load();
    _overlayStabilizer.reset();
  }

  OverlayLandmarkMode get overlayMode => _overlayStabilizer.mode;
}

class LandmarkProcessorResult {
  const LandmarkProcessorResult({
    required this.overlayLandmarks,
    required this.evalLandmarks,
    required this.rawLandmarks,
    required this.timestampMs,
  });

  final List<PoseLandmark> overlayLandmarks;
  final List<PoseLandmark> evalLandmarks;
  final List<PoseLandmark> rawLandmarks;
  final int timestampMs;

  /// Frame for yoga evaluation — filtered or raw per [EvalLandmarkFilterConfig].
  PoseLandmarkFrame evalFrame() => PoseLandmarkFrame(
        timestampMs: timestampMs,
        landmarks: evalLandmarks,
      );

  /// Unmodified native landmarks (debug / A-B).
  PoseLandmarkFrame rawFrame() => PoseLandmarkFrame(
        timestampMs: timestampMs,
        landmarks: rawLandmarks,
      );
}