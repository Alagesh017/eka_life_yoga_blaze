import '../../performance/models/camera_performance_level.dart';
import '../../yoga_practice/pose/pose_landmark.dart';

/// Low-pass filter + hold + step clamp for overlay only (eval pipeline stays raw).
class PoseLandmarkStabilizer {
  PoseLandmarkStabilizer({
    this.smoothAlpha = 0.38,
    this.holdDuration = const Duration(milliseconds: 480),
    this.visibilityMin = 0.25,
    this.maxNormStep = 0.045,
  });

  factory PoseLandmarkStabilizer.forBlazePerformance(CameraPerformanceLevel level) {
    final lite = level == CameraPerformanceLevel.low;
    return PoseLandmarkStabilizer(
      smoothAlpha: lite ? 0.22 : 0.38,
      holdDuration: lite
          ? const Duration(milliseconds: 620)
          : const Duration(milliseconds: 480),
      visibilityMin: lite ? 0.18 : 0.25,
      maxNormStep: lite ? 0.026 : 0.048,
    );
  }

  final double smoothAlpha;
  final Duration holdDuration;
  final double visibilityMin;
  final double maxNormStep;

  List<PoseLandmark> _smoothed = const [];
  DateTime? _lastGoodAt;

  List<PoseLandmark> process(PoseLandmarkFrame frame) {
    final raw = frame.landmarks;
    if (raw.isEmpty) {
      if (_smoothed.isNotEmpty &&
          _lastGoodAt != null &&
          DateTime.now().difference(_lastGoodAt!) < holdDuration) {
        return _smoothed;
      }
      if (_smoothed.isEmpty) return const [];
      _smoothed = const [];
      return const [];
    }

    if (_smoothed.isEmpty || _smoothed.length != kPoseLandmarkCount) {
      _smoothed = _sparseToFull(raw);
      _lastGoodAt = DateTime.now();
      return _smoothed;
    }

    final byIndex = <int, PoseLandmark>{for (final l in raw) l.index: l};
    final out = List<PoseLandmark>.generate(kPoseLandmarkCount, (i) {
      final prev = _smoothed[i];
      final next = byIndex[i];
      if (next == null) return prev;
      final vis = next.visibility > next.presence ? next.visibility : next.presence;
      if (vis < visibilityMin) return prev;

      final a = smoothAlpha.clamp(0.05, 1.0);
      return PoseLandmark(
        index: i,
        x: _smoothAxis(prev.x, next.x, a),
        y: _smoothAxis(prev.y, next.y, a),
        z: _smoothAxis(prev.z, next.z, a),
        visibility: prev.visibility + (next.visibility - prev.visibility) * a,
        presence: prev.presence + (next.presence - prev.presence) * a,
      );
    }, growable: false);

    _smoothed = out;
    _lastGoodAt = DateTime.now();
    return _smoothed;
  }

  double _smoothAxis(double prev, double next, double a) {
    final delta = next - prev;
    final step = maxNormStep.clamp(0.005, 0.2);
    if (delta.abs() <= step) {
      return prev + delta * a;
    }
    final capped = prev + delta.sign * step;
    return prev + (capped - prev) * a;
  }

  void reset() {
    _smoothed = const [];
    _lastGoodAt = null;
  }

  static List<PoseLandmark> _sparseToFull(List<PoseLandmark> raw) {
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
      growable: false,
    );
    for (var i = 0; i < raw.length; i++) {
      final l = raw[i];
      final idx =
          l.index >= 0 && l.index < kPoseLandmarkCount ? l.index : i;
      if (idx < kPoseLandmarkCount) {
        out[idx] = l.copyWithIndex(idx);
      }
    }
    return out;
  }
}

extension on PoseLandmark {
  PoseLandmark copyWithIndex(int index) => PoseLandmark(
        index: index,
        x: x,
        y: y,
        z: z,
        visibility: visibility,
        presence: presence,
      );
}