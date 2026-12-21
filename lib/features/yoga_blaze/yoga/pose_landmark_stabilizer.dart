import '../../yoga_practice/pose/pose_landmark.dart';

/// Low-pass filter + short hold when MediaPipe drops or skips frames (reduces flicker).
class PoseLandmarkStabilizer {
  PoseLandmarkStabilizer({
    this.smoothAlpha = 0.42,
    this.holdDuration = const Duration(milliseconds: 500),
    this.visibilityMin = 0.25,
  });

  final double smoothAlpha;
  final Duration holdDuration;
  final double visibilityMin;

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
        x: prev.x + (next.x - prev.x) * a,
        y: prev.y + (next.y - prev.y) * a,
        z: prev.z + (next.z - prev.z) * a,
        visibility: prev.visibility + (next.visibility - prev.visibility) * a,
        presence: prev.presence + (next.presence - prev.presence) * a,
      );
    }, growable: false);

    _smoothed = out;
    _lastGoodAt = DateTime.now();
    return _smoothed;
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